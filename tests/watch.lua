local M = {}

function M.register(test, equal, truthy)
    test("active editors follow externally synchronized schemas", function()
        local flume = require("flume")
        local original_schema = "dusk"
        local synchronized_schema = "opal"
        require("flume.compiler").activate(original_schema)
        flume.setup({ schema = original_schema })

        require("flume.compiler").activate(synchronized_schema)
        truthy(
            vim.wait(2000, function()
                return flume.config.schema == synchronized_schema
            end, 10),
            "filesystem watcher did not apply the synchronized schema"
        )
        equal(vim.g.colors_name, "flume-opal", "watched colorscheme")

        require("flume.compiler").activate(original_schema)
        truthy(
            vim.wait(2000, function()
                return flume.config.schema == original_schema
            end, 10),
            "filesystem watcher did not restore the original schema"
        )
    end)

    test("disabled sync watcher ignores queued schema changes", function()
        local flume = require("flume")
        require("flume.compiler").activate("dusk")
        flume.setup({ schema = "dusk" })

        local original_schedule = vim.schedule
        local queued = {}
        local ok, err = xpcall(function()
            vim.schedule = function(callback)
                queued[#queued + 1] = callback
            end
            require("flume.compiler").activate("opal")
            truthy(
                vim.wait(2000, function()
                    return #queued > 0
                end, 10),
                "watcher did not schedule a schema change"
            )

            flume.setup({ schema = "mira", watch_sync = false })
            for _, callback in ipairs(queued) do
                callback()
            end
            equal(flume.config.schema, "mira", "queued change overrode independent palette")

            -- Restarting must not make callbacks from the old watcher valid again.
            flume.setup({ schema = "mira" })
            for _, callback in ipairs(queued) do
                callback()
            end
            equal(flume.config.schema, "mira", "stale callback survived watcher restart")
        end, debug.traceback)

        vim.schedule = original_schedule
        require("flume.compiler").activate("dusk")
        flume.setup({ schema = "dusk" })
        if not ok then
            error(err)
        end
    end)

    test("sync watcher ignores unrelated integration activity", function()
        local flume = require("flume")
        require("flume.compiler").activate("dusk")
        flume.setup({ schema = "mira" })

        local unrelated = "extras/.watch-test-" .. vim.fn.getpid()
        vim.fn.mkdir(unrelated)
        vim.fn.delete(unrelated, "d")
        vim.wait(200, function()
            return false
        end, 10)
        equal(flume.config.schema, "mira", "unrelated filesystem event changed the palette")

        require("flume.compiler").activate("opal")
        truthy(
            vim.wait(2000, function()
                return flume.config.schema == "opal"
            end, 10),
            "watcher did not follow a successful activation"
        )

        require("flume.compiler").activate("dusk")
        flume.setup({ schema = "dusk" })
    end)

    test("sync watcher reconciles activation before its first filesystem event", function()
        local flume = require("flume")
        local compiler = require("flume.compiler")
        local uv = vim.uv or vim.loop
        compiler.activate("dusk")
        flume.setup({ schema = "mira", watch_sync = false })

        local original_event, original_schedule = uv.new_fs_event, vim.schedule
        local queued = {}
        local closed = false
        uv.new_fs_event = function()
            return {
                start = function()
                    return true
                end,
                stop = function() end,
                close = function()
                    closed = true
                end,
                is_closing = function()
                    return closed
                end,
            }
        end
        vim.schedule = function(callback)
            queued[#queued + 1] = callback
        end

        local ok, err = xpcall(function()
            flume.setup({ schema = "mira" })
            equal(flume.config.schema, "mira", "watcher followed the unchanged startup activation")
            equal(#queued, 1, "watcher did not schedule initial reconciliation")
            queued[1]()
            equal(flume.config.schema, "mira", "initial reconciliation ignored follow_sync=false")

            require("flume.watch").start()
            compiler.activate("opal")
            queued[2]()
            equal(flume.config.schema, "opal", "activation before the first event was missed")

            require("flume.watch").start()
            compiler.activate("mesa")
            flume.setup({ schema = "dusk", watch_sync = false })
            queued[3]()
            equal(flume.config.schema, "dusk", "stopped watcher retained initial reconciliation")
        end, debug.traceback)

        require("flume.watch").stop()
        uv.new_fs_event, vim.schedule = original_event, original_schedule
        compiler.activate("dusk")
        flume.setup({ schema = "dusk" })
        if not ok then
            error(err)
        end
    end)

    test("sync watcher stops when another colorscheme takes over", function()
        local flume = require("flume")
        local compiler = require("flume.compiler")
        compiler.activate("dusk")
        flume.setup({ schema = "dusk" })
        local ok, err = xpcall(function()
            -- Switching between Flume entry points must keep watching.
            vim.cmd.colorscheme("flume-mira")
            compiler.activate("opal")
            truthy(
                vim.wait(2000, function()
                    return vim.g.colors_name == "flume-opal"
                end, 10),
                "Flume entry-point switch stopped watching"
            )

            vim.cmd.colorscheme("habamax")
            compiler.activate("mesa")
            vim.wait(200, function()
                return false
            end, 10)
            equal(vim.g.colors_name, "habamax", "sync replaced another colorscheme")
            local watching = pcall(vim.api.nvim_get_autocmds, { group = "FlumeSyncWatch" })
            equal(watching, false, "inactive Flume watcher was not stopped")

            flume.setup({ schema = "dusk" })
            compiler.activate("mira")
            truthy(
                vim.wait(2000, function()
                    return vim.g.colors_name == "flume-mira"
                end, 10),
                "setup did not restart watching"
            )
        end, debug.traceback)
        compiler.activate("dusk")
        flume.setup({ schema = "dusk" })
        if not ok then
            error(err)
        end
    end)

    test("failed watched refresh cannot roll back a reentrant foreign theme", function()
        local flume = require("flume")
        local state = require("flume.state")
        state.activate("dusk")
        flume.setup({ schema = "dusk" })
        local original_notify, original_highlights = vim.notify, flume.set_highlights
        local errors, foreign_highlights = {}, nil
        vim.notify = function(message, level)
            if level == vim.log.levels.ERROR then
                errors[#errors + 1] = message
            end
        end
        flume.set_highlights = function(namespace, colors, config)
            original_highlights(namespace, colors, config)
            if config.schema == "opal" then
                vim.cmd.colorscheme("habamax")
                foreign_highlights = vim.api.nvim_get_hl(0, {})
                error("injected failure after foreign-theme takeover")
            end
        end

        local ok, err = xpcall(function()
            state.activate("opal")
            truthy(
                vim.wait(2000, function()
                    return #errors == 1
                end, 10),
                "reentrant refresh failure was not reported"
            )
            equal(vim.g.colors_name, "habamax", "failed refresh rolled back a foreign theme")
            truthy(
                vim.deep_equal(vim.api.nvim_get_hl(0, {}), foreign_highlights),
                "rollback repainted the foreign theme"
            )
            equal(
                pcall(vim.api.nvim_get_autocmds, { group = "FlumeSyncWatch" }),
                false,
                "foreign theme left watching active"
            )
        end, debug.traceback)

        flume.set_highlights = original_highlights
        vim.notify = original_notify
        state.activate("dusk")
        flume.setup({ schema = "dusk" })
        if not ok then
            error(err)
        end
    end)

    test("watched refresh recovery respects a non-nested foreign-theme takeover", function()
        local flume = require("flume")
        local state = require("flume.state")
        state.activate("dusk")
        flume.setup({ schema = "dusk" })
        local original_notify, original_apply = vim.notify, flume.apply
        local errors, foreign_highlights = {}, nil
        local watching_during_takeover = false
        vim.notify = function(message, level)
            if level == vim.log.levels.ERROR then
                errors[#errors + 1] = message
            end
        end
        local group = vim.api.nvim_create_augroup("FlumeNonNestedWatchProbe", { clear = true })
        vim.api.nvim_create_autocmd("ColorScheme", {
            group = group,
            pattern = "flume-opal",
            once = true,
            callback = function()
                vim.cmd.colorscheme("habamax")
                foreign_highlights = vim.api.nvim_get_hl(0, {})
                watching_during_takeover = pcall(vim.api.nvim_get_autocmds, { group = "FlumeSyncWatch" })
            end,
        })
        flume.apply = function(schema, colorscheme)
            original_apply(schema, colorscheme)
            -- Neovim can report callback errors without throwing from the API.
            -- Inject the transaction failure after dispatch to exercise recovery.
            if schema == "opal" then
                error("injected failure after non-nested event dispatch")
            end
        end

        local ok, err = xpcall(function()
            state.activate("opal")
            truthy(
                vim.wait(2000, function()
                    return #errors == 1
                end, 10),
                "post-dispatch failure was not reported"
            )
            truthy(watching_during_takeover, "foreign event was not suppressed by the non-nested callback")
            equal(vim.g.colors_name, "habamax", "recovery replaced the non-nested foreign theme")
            truthy(
                vim.deep_equal(vim.api.nvim_get_hl(0, {}), foreign_highlights),
                "recovery repainted the foreign theme"
            )
            equal(
                pcall(vim.api.nvim_get_autocmds, { group = "FlumeSyncWatch" }),
                false,
                "foreign theme left watching active"
            )
        end, debug.traceback)

        vim.api.nvim_del_augroup_by_id(group)
        flume.apply = original_apply
        vim.notify = original_notify
        state.activate("dusk")
        flume.setup({ schema = "dusk" })
        if not ok then
            error(err)
        end
    end)

    test("queued sync cannot replace another colorscheme", function()
        local flume = require("flume")
        local compiler = require("flume.compiler")
        compiler.activate("dusk")
        flume.setup({ schema = "dusk" })
        local original_schedule = vim.schedule
        local queued = {}
        local ok, err = xpcall(function()
            vim.schedule = function(callback)
                queued[#queued + 1] = callback
            end
            compiler.activate("opal")
            truthy(
                vim.wait(2000, function()
                    return #queued > 0
                end, 10),
                "no queued sync callback"
            )

            vim.cmd.colorscheme("habamax")
            for _, callback in ipairs(queued) do
                callback()
            end
            equal(vim.g.colors_name, "habamax", "queued sync replaced another colorscheme")
        end, debug.traceback)

        vim.schedule = original_schedule
        compiler.activate("dusk")
        flume.setup({ schema = "dusk" })
        if not ok then
            error(err)
        end
    end)

    test("fresh colorscheme-only entries watch once without resurrecting disabled watchers", function()
        local root = vim.fn.tempname()
        vim.fn.mkdir(root .. "/home", "p")
        local publisher = root .. "/publish.lua"
        vim.fn.writefile({
            "vim.opt.runtimepath:prepend(vim.fn.getcwd())",
            "vim.fn.executable = function() return 0 end",
            -- Keep legacy forwarding inside this publisher's fixture, not the parent suite's extras/current.
            'require("flume.state").get_legacy_current = function() return vim.env.FLUME_DATA_DIR .. "/legacy" end',
            'require("flume").setup({ schema = vim.env.FLUME_TEST_TARGET, watch_sync = false })',
            'vim.cmd("FlumeSync " .. vim.env.FLUME_TEST_TARGET)',
        }, publisher)
        local receiver = root .. "/receive.lua"
        vim.fn.writefile(
            vim.split(
                [[
vim.opt.runtimepath:prepend(vim.fn.getcwd())
local ok, err = xpcall(function()
    assert(package.loaded["flume"] == nil, "entry must be fresh")
    vim.cmd.colorscheme(vim.env.FLUME_TEST_ENTRY)
    local flume = require("flume")
    local before = vim.api.nvim_get_hl(0, { name = "Normal" }).bg
    local output = vim.fn.system({ vim.v.progpath, "--headless", "--clean", "-c",
        "lua dofile(" .. vim.fn.string(vim.env.FLUME_TEST_PUBLISHER) .. ")", "-c", "qa!" })
    assert(vim.v.shell_error == 0, output)
    local target = vim.env.FLUME_TEST_TARGET
    local expected = tonumber(require("flume.palette")[target].bg:sub(2), 16)
    assert(vim.wait(2000, function()
        return flume.config.schema == target and vim.api.nvim_get_hl(0, { name = "Normal" }).bg == expected
    end, 10), "fresh entry did not follow publication")
    assert(before ~= expected, "probe must observe changed RGB")
    vim.cmd.colorscheme("habamax")
    vim.cmd.colorscheme("flume-mira")
    assert(not pcall(vim.api.nvim_get_autocmds, { group = "FlumeSyncWatch" }), "foreign theme watcher resurrected")
    flume.setup({ watch_sync = false })
    vim.cmd.colorscheme("flume-mesa")
    assert(not pcall(vim.api.nvim_get_autocmds, { group = "FlumeSyncWatch" }), "disabled watcher restarted")
end, debug.traceback)
if not ok then io.stderr:write(err .. "\n"); vim.cmd("cquit 1") end
]],
                "\n",
                { plain = true }
            ),
            receiver
        )
        local ok, err = xpcall(function()
            for _, entry in ipairs({ "flume-dusk", "flume-opal", "flume-mira", "flume-mesa", "flume" }) do
                local output = vim.fn.system({
                    "env",
                    "HOME=" .. root .. "/home",
                    "FLUME_DATA_DIR=" .. root .. "/" .. entry,
                    "FLUME_TEST_ENTRY=" .. entry,
                    "FLUME_TEST_TARGET=" .. (entry == "flume-opal" and "dusk" or "opal"),
                    "FLUME_TEST_PUBLISHER=" .. publisher,
                    vim.v.progpath,
                    "--headless",
                    "--clean",
                    "-c",
                    "lua dofile(" .. vim.fn.string(receiver) .. ")",
                    "-c",
                    "qa!",
                })
                equal(vim.v.shell_error, 0, entry .. " fresh-entry regression: " .. output)
            end
        end, debug.traceback)
        vim.fn.delete(root, "rf")
        if not ok then
            error(err)
        end
    end)

    test("startup sync preference reads runtime state without replacing fixed schemas", function()
        local extras = require("flume.extras")
        local original_dir = extras.get_plugin_dir
        local original_data = vim.env.FLUME_DATA_DIR
        local root = vim.fn.tempname()

        vim.env.FLUME_DATA_DIR = root .. "/extras"
        vim.fn.mkdir(root .. "/extras/current", "p")
        extras.get_plugin_dir = function()
            return root
        end

        local ok, err = xpcall(function()
            local flume = require("flume")
            flume.setup({ schema = "mesa", follow_sync = true, watch_sync = false })
            equal(flume.config.schema, "mesa", "missing state fallback")
            equal(flume.get_active_schema(), nil, "missing marker")

            vim.fn.writefile({ "mira" }, root .. "/extras/current/schema")
            flume.setup({ schema = "mesa", follow_sync = true, watch_sync = false })
            equal(flume.config.schema, "mira", "remembered runtime choice")
            equal(vim.g.colors_name, "flume-mira")
            equal(vim.fn.readfile(root .. "/extras/current/schema")[1], "mira", "startup wrote runtime state")

            flume.setup({ schema = "mesa", watch_sync = false })
            equal(flume.config.schema, "mesa", "explicit fixed schema")

            for _, invalid in ipairs({ "unknown", "", "mira trailing-data" }) do
                vim.fn.writefile({ invalid }, root .. "/extras/current/schema")
                equal(flume.get_active_schema(), nil, "invalid marker")
                flume.setup({ schema = "mesa", follow_sync = true, watch_sync = false })
                equal(flume.config.schema, "mesa", "invalid state fallback")
            end
        end, debug.traceback)

        extras.get_plugin_dir = original_dir
        vim.env.FLUME_DATA_DIR = original_data
        vim.fn.delete(root, "rf")
        require("flume").setup({ watch_sync = false })
        if not ok then
            error(err)
        end
    end)
end

return M
