local M = {}

function M.register(test, equal, truthy)
    test("reload preserves colorscheme entry identity", function()
        for _, entry in ipairs({ "flume-dusk", "flume-opal", "flume-mira", "flume-mesa" }) do
            vim.cmd.colorscheme(entry)
            require("flume").reload()
            equal(vim.g.colors_name, entry, entry .. " identity after reload")
        end
    end)

    test("reload stays editor-local and notifies plugins", function()
        require("flume").setup({})
        local count = 0
        package.loaded["flume.sync"] = nil
        package.preload["flume.sync"] = function()
            error("reload must not synchronize global extras")
        end
        local group = vim.api.nvim_create_augroup("FlumeReloadContract", { clear = true })
        vim.api.nvim_create_autocmd("ColorScheme", {
            group = group,
            pattern = "flume-dusk",
            callback = function()
                count = count + 1
            end,
        })
        require("flume").reload()
        package.preload["flume.sync"] = nil
        equal(count, 1, "ColorScheme event count")
        vim.api.nvim_del_augroup_by_id(group)
    end)

    test("development reload clears source caches and preserves the editor choice", function()
        local extras = require("flume.extras")
        local original_dir = extras.get_plugin_dir
        local original_data = vim.env.FLUME_DATA_DIR
        local root = vim.fn.tempname()
        vim.env.FLUME_DATA_DIR = root .. "/extras"
        vim.fn.mkdir(root .. "/extras/current", "p")
        vim.fn.writefile({ "opal" }, root .. "/extras/current/schema")
        extras.get_plugin_dir = function()
            return root
        end
        local ok, err = xpcall(function()
            require("flume").setup({ schema = "mesa", follow_sync = true, dev = true, watch_sync = false })
            require("flume").load("mira")
            local old_palette = require("flume.palette")
            old_palette.mira.text = "#abcdef"
            local old_flume = require("flume")

            vim.api.nvim_exec_autocmds(
                "BufWritePost",
                { pattern = root .. "/lua/flume/languages/rust.lua", modeline = false }
            )
            local flume = require("flume")
            truthy(flume ~= old_flume, "source module was not reloaded")
            truthy(require("flume.palette") ~= old_palette, "palette cache survived")
            equal(flume.config.schema, "mira", "reload adopted global startup choice")
            equal(flume.config.follow_sync, true, "reload dropped startup preference")
            equal(flume.config.dev, true, "reload dropped developer preference")
            truthy(flume.colors.text ~= "#abcdef", "stale source color survived")
            equal(#vim.api.nvim_get_autocmds({ group = "FlumeDevReload" }), 1, "duplicate reload hooks")

            vim.api.nvim_exec_autocmds("BufWritePost", { pattern = root .. "/other.lua", modeline = false })
            equal(require("flume"), flume, "unrelated source triggered reload")

            vim.cmd.colorscheme("habamax")
            local live_root = require("flume.extras").get_plugin_dir()
            vim.api.nvim_exec_autocmds(
                "BufWritePost",
                { pattern = live_root .. "/lua/flume/palette.lua", modeline = false }
            )
            equal(vim.g.colors_name, "habamax", "development hook replaced another colorscheme")

            flume.setup({ schema = "mira", watch_sync = false })
            equal(pcall(vim.api.nvim_get_autocmds, { group = "FlumeDevReload" }), false, "disabled hook survived")
        end, debug.traceback)

        -- Reload created a fresh extras module; the captured module may be stale.
        extras.get_plugin_dir = original_dir
        vim.env.FLUME_DATA_DIR = original_data
        package.loaded["flume.extras"] = nil
        vim.fn.delete(root, "rf")
        require("flume").setup({ watch_sync = false })
        if not ok then
            error(err)
        end
    end)

    test("failed development reload restores caches and recovers on the next save", function()
        local original_notify = vim.notify
        local reload_error_count = 0

        vim.notify = function(_, level)
            if level == vim.log.levels.ERROR then
                reload_error_count = reload_error_count + 1
            end
        end

        local ok, err = xpcall(function()
            for _, module in ipairs({ "flume", "flume.palette", "flume.dev", "flume.commands" }) do
                local flume = require("flume")
                flume.setup({ schema = "mira", dev = true, watch_sync = false, overrides = { accent = "#abcdef" } })
                local path = require("flume.extras").get_plugin_dir() .. "/lua/flume/palette.lua"
                package.preload[module] = function()
                    if module == "flume.dev" then
                        local broken = {
                            stop = function()
                                error("broken edited stop")
                            end,
                        }
                        broken.start = function()
                            broken.stop()
                        end
                        return broken
                    end
                    local _, syntax_error = loadstring("local = syntax error")
                    error(syntax_error)
                end
                vim.api.nvim_exec_autocmds("BufWritePost", { pattern = path, modeline = false })
                equal(require("flume"), flume, "failed reload discarded working source")
                equal(flume.config.schema, "mira", "failed reload lost editor choice")
                equal(flume.colors.accent, "#abcdef", "failed reload lost overrides")
                equal(#vim.api.nvim_get_autocmds({ group = "FlumeDevReload" }), 1, "recovery save hook is missing")

                package.preload[module] = nil
                vim.api.nvim_exec_autocmds("BufWritePost", { pattern = path, modeline = false })
                truthy(require("flume") ~= flume, "corrected source did not reload")
                equal(require("flume").config.schema, "mira", "recovered reload lost schema")
            end
            equal(reload_error_count, 4, "reload failures were not reported")
        end, debug.traceback)

        package.preload["flume"] = nil
        package.preload["flume.palette"] = nil
        package.preload["flume.dev"] = nil
        package.preload["flume.commands"] = nil
        vim.notify = original_notify
        require("flume").setup({ watch_sync = false })
        if not ok then
            error(err)
        end
    end)

    test("failed development reload preserves a foreign theme selected during setup", function()
        local original_notify = vim.notify
        local notices = {}
        local flume = require("flume")
        flume.setup({ schema = "dusk", dev = true, watch_sync = true, follow_sync = true })
        local foreign_highlights
        local group = vim.api.nvim_create_augroup("FlumeReloadTakeover", { clear = true })
        vim.api.nvim_create_autocmd("ColorScheme", {
            group = group,
            pattern = vim.g.colors_name,
            once = true,
            callback = function()
                vim.cmd.colorscheme("habamax")
                foreign_highlights = vim.api.nvim_get_hl(0, {})
            end,
        })
        package.preload["flume.dev"] = function()
            error("injected development-module load failure")
        end
        vim.notify = function(message)
            notices[#notices + 1] = message
        end

        local ok, err = xpcall(function()
            equal(flume.reload({ quiet = true }), false, "failed reload reported success")
            truthy(foreign_highlights, "foreign colorscheme was not selected")
            equal(vim.g.colors_name, "habamax", "reload recovery replaced the foreign theme")
            truthy(vim.deep_equal(vim.api.nvim_get_hl(0, {}), foreign_highlights), "recovery repainted highlights")
            equal(require("flume"), flume, "failed reload did not recover source caches")
            equal(flume.config.follow_sync, true, "recovery changed the startup preference")
            for _, name in ipairs({ "FlumeReloadProbe", "FlumeDevReload", "FlumeSyncWatch" }) do
                equal(pcall(vim.api.nvim_get_autocmds, { group = name }), false, name .. " survived takeover")
            end
            equal(#notices, 1, "reload failure was not reported once")
            truthy(notices[1]:find("injected development-module load failure", 1, true), "reload cause was lost")
            truthy(notices[1]:find("active colorscheme preserved", 1, true), "notice did not describe recovery")

            package.preload["flume.dev"] = nil
            vim.cmd("FlumeReload")
            truthy(require("flume") ~= flume, "user command did not retry the corrected source")
            equal(require("flume").config.follow_sync, true, "user command retained the discarded module's config")
        end, debug.traceback)

        package.preload["flume.dev"] = nil
        vim.api.nvim_del_augroup_by_id(group)
        vim.notify = original_notify
        require("flume").setup({ watch_sync = false })
        if not ok then
            error(err)
        end
    end)

    for _, initial_error in ipairs({ "injected initial reload failure", { cause = "injected initial reload failure" } }) do
        test(
            "failed reload recovery reports a " .. type(initial_error) .. " cause and cleans bookkeeping before sync",
            function()
                local flume = require("flume")
                local original_notify, original_system = vim.notify, vim.fn.system
                local original_sync = require("flume.sync").run
                local fail_repaint = false
                local notices, publications, adapter_calls = {}, 0, 0
                flume.setup({
                    dev = true,
                    follow_sync = true,
                    watch_sync = false,
                    highlights = {
                        FlumeRecoveryProbe = function()
                            if fail_repaint then
                                error("injected recovery repaint failure")
                            end
                            return { fg = "#abcdef" }
                        end,
                    },
                })
                vim.notify = function(message)
                    notices[#notices + 1] = message
                end
                vim.fn.system = function()
                    adapter_calls = adapter_calls + 1
                    error("unexpected reload adapter")
                end
                require("flume.sync").run = function()
                    publications = publications + 1
                    error("unexpected sync publication")
                end
                package.preload["flume"] = function()
                    error(initial_error)
                end
                fail_repaint = true

                local ok, err = xpcall(function()
                    equal(flume.reload({ quiet = true }), false, "failed recovery escaped instead of returning failure")
                    equal(flume.sync(), false, "dev sync continued after failed recovery")
                    equal(require("flume"), flume, "failed recovery did not restore modules")
                    equal(flume.config.follow_sync, true, "failed recovery lost startup preference")
                    equal(
                        pcall(vim.api.nvim_get_autocmds, { group = "FlumeReloadProbe" }),
                        false,
                        "reload probe leaked"
                    )
                    equal(#notices, 2, "reload failures must each be reported")
                    for _, message in ipairs(notices) do
                        truthy(message:find(tostring(initial_error), 1, true), "initial cause was lost")
                        truthy(message:find("injected recovery repaint failure", 1, true), "recovery cause was lost")
                        truthy(
                            not message:find("previous theme restored", 1, true),
                            "failed repaint claimed restoration"
                        )
                    end
                    equal(publications, 0, "failed recovery published")
                    equal(adapter_calls, 0, "failed recovery invoked adapters")
                end, debug.traceback)

                fail_repaint = false
                package.preload["flume"] = nil
                require("flume.sync").run = original_sync
                vim.notify, vim.fn.system = original_notify, original_system
                require("flume").setup({ watch_sync = false })
                if not ok then
                    error(err)
                end
            end
        )
    end
end

return M
