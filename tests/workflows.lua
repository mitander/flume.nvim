local M = {}

function M.register(test, equal, truthy)
    test("standalone compilation reads fresh integration paths without replacing editor modules", function()
        local inventory = require("flume.integrations")
        local extras = require("flume.extras")
        local compiler = require("flume.compiler")
        local preload = package.preload["flume.integrations"]
        local output = "extras/ghostty/renamed-dusk"
        local ok, err = xpcall(function()
            package.preload["flume.integrations"] = function()
                local updated = vim.deepcopy(inventory)
                updated.apps.ghostty.source = "extras/ghostty/renamed%s"
                return updated
            end
            vim.cmd("FlumeCompile")
            truthy(vim.deep_equal(vim.fn.readfile(output), vim.fn.readfile("extras/ghostty/flume-dusk")), "new path")
            package.preload["flume.integrations"] = function()
                error("broken inventory")
            end
            local compiled, failure = pcall(vim.cmd, "FlumeCompile")
            equal(compiled, false, "broken inventory accepted")
            truthy(tostring(failure):find("broken inventory", 1, true), "inventory failure lost cause")
        end, debug.traceback)
        package.preload["flume.integrations"] = preload
        for _, schema in ipairs(require("flume.palette").schema_order) do
            vim.fn.delete("extras/ghostty/renamed-" .. schema)
        end
        if not ok then
            error(err)
        end
        equal(require("flume.integrations"), inventory, "editor inventory replaced")
        equal(require("flume.extras"), extras, "installer replaced")
        equal(require("flume.compiler"), compiler, "compiler replaced")
    end)

    test("sync refreshes source and exports only in development mode", function()
        local root = require("flume.extras").get_plugin_dir()
        local palette_path = root .. "/lua/flume/palette.lua"
        local compiler_path = root .. "/lua/flume/compiler.lua"
        local palette_source = vim.fn.readfile(palette_path)
        local compiler_source = vim.fn.readfile(compiler_path)
        local original_data, original_home = vim.env.FLUME_DATA_DIR, vim.env.HOME
        local original_executable, original_notify = vim.fn.executable, vim.notify
        local data = vim.fn.tempname()
        vim.env.FLUME_DATA_DIR, vim.env.HOME = data, data
        vim.fn.executable = function()
            return 0
        end
        local notices = {}
        vim.notify = function(message)
            notices[#notices + 1] = message
        end
        local function read(path)
            return table.concat(vim.fn.readfile(path), "\n")
        end

        local ok, err = xpcall(function()
            local flume = require("flume")
            flume.setup({ schema = "dusk", watch_sync = false })
            require("flume.compiler") -- Cache both modules before the source edits.
            local changed_palette, replacements =
                table.concat(palette_source, "\n"):gsub('(\n    accent = )"#%x%x%x%x%x%x"', '%1"#abcdef"', 1)
            equal(replacements, 1, "source-edit fixture must replace the canonical accent")
            vim.fn.writefile(vim.split(changed_palette, "\n", { plain = true }), palette_path)
            local changed_compiler =
                table.concat(compiler_source, "\n"):gsub("# Flume Theme for Ghostty", "# Edited Ghostty exporter", 1)
            vim.fn.writefile(vim.split(changed_compiler, "\n", { plain = true }), compiler_path)
            local artifact = read(root .. "/extras/ghostty/flume-dusk")

            vim.cmd("FlumeSync")
            equal(require("flume"), flume, "normal sync reloaded source")
            equal(read(root .. "/extras/ghostty/flume-dusk"), artifact, "normal sync compiled artifacts")
            truthy(flume.colors.accent ~= "#abcdef", "normal sync adopted source edit")

            flume.setup({ schema = "dusk", dev = true, watch_sync = false, overrides = { text = "#123456" } })
            vim.cmd("FlumeSync")
            flume = require("flume")
            equal(flume.colors.accent, "#abcdef", "dev sync missed fresh palette")
            equal(flume.colors.text, "#123456", "dev sync lost editor options")
            local export = vim.json.decode(read(data .. "/current/palette.json"))
            equal(export.colors.accent, "#abcdef", "dev sync published stale palette")
            truthy(export.colors.text ~= "#123456", "editor override leaked into export")
            truthy(
                read(data .. "/current/ghostty"):find("# Edited Ghostty exporter", 1, true),
                "dev sync used cached exporter"
            )
            equal(flume.config.dev, true, "dev sync lost development mode")
            truthy(notices[#notices]:find("synchronized", 1, true), "missing sync confirmation")
            truthy(not notices[#notices]:find("Ghostty", 1, true), "uninstalled app produced reload noise")

            vim.cmd("FlumeSync mira")
            equal(require("flume").config.schema, "mira", "explicit dev switch ignored")
            equal(require("flume.state").get_schema(), "mira", "explicit dev switch not published")

            -- Model a schema added in source but absent from the old module cache.
            require("flume.palette").schemas.mesa = nil
            vim.cmd("FlumeSync mesa")
            equal(require("flume.state").get_schema(), "mesa", "dev sync validated against stale schemas")

            -- Reload failure must not compile, publish, or request app reloads.
            local active = (vim.uv or vim.loop).fs_readlink(data .. "/current")
            vim.fn.writefile({ "local = syntax error" }, palette_path)
            vim.cmd("FlumeSync")
            equal((vim.uv or vim.loop).fs_readlink(data .. "/current"), active, "failed reload published state")
            truthy(notices[#notices]:find("reload failed", 1, true), "reload failure not reported")
            equal(require("flume").config.schema, "mesa", "failed reload changed choice")

            vim.fn.writefile(palette_source, palette_path)
            package.preload["flume.compiler"] = function()
                return {
                    compile_all = function()
                        error("injected compile failure")
                    end,
                }
            end
            equal(pcall(vim.cmd, "FlumeSync dusk"), false, "failed compilation reported success")
            equal((vim.uv or vim.loop).fs_readlink(data .. "/current"), active, "failed compilation published state")
            package.preload["flume.compiler"] = nil
            vim.cmd("FlumeSync dusk")
            equal(require("flume.state").get_schema(), "dusk", "sync did not recover")
        end, debug.traceback)

        package.preload["flume.compiler"] = nil
        vim.fn.writefile(palette_source, palette_path)
        vim.fn.writefile(compiler_source, compiler_path)
        require("flume").reload({ quiet = true })
        require("flume.compiler").compile_all({ activate = false })
        vim.fn.executable, vim.notify = original_executable, original_notify
        vim.env.FLUME_DATA_DIR, vim.env.HOME = original_data, original_home
        vim.fn.delete(data, "rf")
        require("flume").setup({ watch_sync = false })
        if not ok then
            error(err)
        end
    end)

    test("cross-process sync refreshes rendered palette colors without losing local options", function()
        local uv = vim.uv or vim.loop
        local flume = require("flume")
        local root = require("flume.extras").get_plugin_dir()
        local palette_path = root .. "/lua/flume/palette.lua"
        local tools_path = root .. "/extras/fish/flume-tools.fish"
        local original_palette, original_tools = vim.fn.readfile(palette_path), vim.fn.readfile(tools_path)
        local original_data, original_notify = vim.env.FLUME_DATA_DIR, vim.notify
        local original_loader = package.preload["flume.palette"]
        local original_highlights = flume.set_highlights
        local errors = {}
        vim.notify = function(message, level)
            if level == vim.log.levels.ERROR then
                errors[#errors + 1] = message
            end
        end
        local legacy = root .. "/extras/current"
        local original_legacy = uv.fs_readlink(legacy)
        local data = vim.fn.tempname()
        vim.fn.mkdir(data .. "/home", "p")
        vim.env.FLUME_DATA_DIR = data .. "/state"
        local source = table.concat(original_palette, "\n")
        local events = 0
        local group = vim.api.nvim_create_augroup("FlumeCrossProcessProbe", { clear = true })
        vim.api.nvim_create_autocmd("ColorScheme", {
            group = group,
            callback = function()
                events = events + 1
            end,
        })

        -- The publisher has its own Lua cache. Disable host reload adapters even
        -- after development sync reloads its modules, and keep Pi's home private.
        local publisher = data .. "/publish.lua"
        vim.fn.writefile({
            "vim.opt.runtimepath:prepend(vim.fn.getcwd())",
            "vim.fn.executable = function() return 0 end",
            "local ok, err = xpcall(function()",
            "  local schema = vim.env.FLUME_TEST_SCHEMA",
            '  require("flume").setup({ schema = schema, dev = true, watch_sync = false })',
            '  vim.cmd("FlumeSync " .. schema)',
            "end, debug.traceback)",
            'if not ok then vim.api.nvim_err_writeln(err); vim.cmd("cquit 1") end',
        }, publisher)
        local function publish(schema)
            local output = vim.fn.system({
                "env",
                "HOME=" .. data .. "/home",
                "FLUME_DATA_DIR=" .. data .. "/state",
                "FLUME_TEST_SCHEMA=" .. schema,
                vim.v.progpath,
                "--headless",
                "--clean",
                "-c",
                "lua dofile(" .. vim.fn.string(publisher) .. ")",
                "-c",
                "qa!",
            })
            equal(vim.v.shell_error, 0, "publisher failed: " .. output)
        end
        local function change_color(schema, role, color)
            local start = assert(source:find("M." .. schema .. " = ", 1, true))
            local changed, replacements =
                source:sub(start):gsub("(\n    " .. role .. ' = )"#%x%x%x%x%x%x"', '%1"' .. color .. '"', 1)
            equal(replacements, 1, "fixture must edit the selected canonical role")
            source = source:sub(1, start - 1) .. changed
            vim.fn.writefile(vim.split(source, "\n", { plain = true }), palette_path)
        end
        local function await_background(background)
            truthy(
                vim.wait(2000, function()
                    return vim.api.nvim_get_hl(0, { name = "Normal" }).bg == background
                end, 10),
                "receiver did not repaint from the publisher's changed palette"
            )
        end

        local ok, err = xpcall(function()
            if original_legacy then
                assert(uv.fs_unlink(legacy))
            end
            require("flume.state").activate("mira")
            flume.setup({
                schema = "mira",
                follow_sync = false,
                overrides = { syntax_property = "#123456" },
                schema_overrides = { mira = { syntax_function = "#aabbcc" } },
                styles = { keywords = { italic = true } },
                highlights = { FlumeSyncProbe = { fg = "#fedcba" } },
            })
            vim.cmd.colorscheme("flume")
            local editor_name = vim.g.colors_name
            local old_set = uv.fs_readlink(data .. "/state/current")

            change_color("mira", "bg", "#202b35")
            change_color("mira", "syntax_string", "#b9c5e2")
            change_color("mira", "red", "#d6a7bf")
            local displayed_palette = require("flume.palette")
            local displayed_background = vim.api.nvim_get_hl(0, { name = "Normal" }).bg
            local compile_events = events
            vim.cmd("FlumeCompile")
            equal(require("flume.palette"), displayed_palette, "compile replaced the displayed-palette baseline")
            equal(vim.api.nvim_get_hl(0, { name = "Normal" }).bg, displayed_background, "compile repainted")
            equal(events, compile_events, "compile emitted ColorScheme")
            equal(uv.fs_readlink(data .. "/state/current"), old_set, "compile published state")
            local compiled =
                vim.json.decode(table.concat(vim.fn.readfile(root .. "/extras/palette/flume-mira.json"), "\n"))
            equal(compiled.colors.bg, "#202b35", "compile did not read fresh palette source")

            package.preload["flume.compiler"] = function()
                require("flume.palette")
                error("injected standalone compilation failure")
            end
            local compiled_ok, compile_error = pcall(vim.cmd, "FlumeCompile")
            package.preload["flume.compiler"] = nil
            equal(compiled_ok, false, "compile failure reported success")
            truthy(
                tostring(compile_error):find("injected standalone compilation failure", 1, true),
                "compile lost cause"
            )
            equal(require("flume.palette"), displayed_palette, "failed compile replaced the displayed baseline")
            equal(vim.api.nvim_get_hl(0, { name = "Normal" }).bg, displayed_background, "failed compile repainted")
            equal(events, compile_events, "failed compile emitted ColorScheme")
            equal(uv.fs_readlink(data .. "/state/current"), old_set, "failed compile published state")
            publish("mira")
            truthy(uv.fs_readlink(data .. "/state/current") ~= old_set, "publisher did not create a new activation")
            local exported = vim.json.decode(table.concat(vim.fn.readfile(data .. "/state/current/palette.json"), "\n"))
            equal(exported.colors.bg, "#202b35", "publisher exported stale colors")
            await_background(0x202b35)
            equal(vim.api.nvim_get_hl(0, { name = "String" }).fg, 0xb9c5e2, "receiver kept stale syntax ink")
            equal(vim.g.terminal_color_1, "#d6a7bf", "receiver kept stale terminal ink")
            equal(require("flume"), flume, "following sync unnecessarily reloaded the whole plugin")
            equal(vim.g.colors_name, editor_name, "same-schema refresh replaced the editor entry point")
            equal(vim.api.nvim_get_hl(0, { name = "@variable.member" }).fg, 0x123456, "global override was lost")
            equal(vim.api.nvim_get_hl(0, { name = "Function" }).fg, 0xaabbcc, "schema override was lost")
            equal(vim.api.nvim_get_hl(0, { name = "Keyword" }).italic, true, "syntax style was lost")
            equal(vim.api.nvim_get_hl(0, { name = "FlumeSyncProbe" }).fg, 0xfedcba, "exact highlight was lost")
            equal(flume.config.follow_sync, false, "following sync changed the startup preference")
            equal(flume.config.dev, false, "receiving fresh colors must not require development mode")

            -- A different schema must also come from fresh source, not the
            -- palette table loaded by the receiver's preceding activation.
            change_color("opal", "bg", "#eee7f4")
            publish("opal")
            await_background(0xeee7f4)
            equal(flume.config.schema, "opal", "receiver did not follow the schema switch")
            equal(vim.g.colors_name, "flume-opal", "schema switch kept the old entry point")
            equal(vim.api.nvim_get_hl(0, { name = "@variable.member" }).fg, 0x123456, "switch lost local options")

            local previous_events = events
            publish("opal")
            vim.wait(200, function()
                return false
            end, 10)
            equal(events, previous_events, "identical publication repainted the receiver")

            local previous_set = uv.fs_readlink(data .. "/state/current")
            vim.fn.writefile({ "# Cross-process static-artifact change" }, tools_path, "a")
            publish("opal")
            truthy(
                uv.fs_readlink(data .. "/state/current") ~= previous_set,
                "static artifact did not change activation"
            )
            vim.wait(200, function()
                return false
            end, 10)
            equal(events, previous_events, "unchanged palette colors repainted after a static-artifact update")

            local working_palette = require("flume.palette")
            package.preload["flume.palette"] = function()
                error("injected palette read failure")
            end
            change_color("opal", "bg", "#e9e3ef")
            publish("opal")
            local failed_set = uv.fs_readlink(data .. "/state/current")
            truthy(
                vim.wait(2000, function()
                    return #errors == 1
                end, 10),
                "source failure was not reported"
            )
            truthy(errors[1]:find("injected palette read failure", 1, true), "source failure lost its cause")
            equal(require("flume.palette"), working_palette, "source failure discarded the working palette cache")
            equal(vim.api.nvim_get_hl(0, { name = "Normal" }).bg, 0xeee7f4, "source failure repainted the editor")
            equal(events, previous_events, "source failure emitted a colorscheme change")

            package.preload["flume.palette"] = original_loader
            publish("opal")
            equal(uv.fs_readlink(data .. "/state/current"), failed_set, "retry unexpectedly needed a different set")
            await_background(0xe9e3ef)

            working_palette = require("flume.palette")
            flume.set_highlights = function(namespace, colors, config)
                original_highlights(namespace, colors, config)
                if colors.bg == "#e5dfeb" then
                    error("injected palette application failure")
                end
            end
            change_color("opal", "bg", "#e5dfeb")
            publish("opal")
            failed_set = uv.fs_readlink(data .. "/state/current")
            truthy(
                vim.wait(2000, function()
                    return #errors == 2
                end, 10),
                "application failure was not reported"
            )
            truthy(
                errors[2]:find("injected palette application failure", 1, true),
                "application failure lost its cause"
            )
            equal(require("flume.palette"), working_palette, "application failure discarded the working palette cache")
            equal(flume.colors.bg, "#e9e3ef", "application failure retained failed color data")
            equal(
                vim.api.nvim_get_hl(0, { name = "Normal" }).bg,
                0xe9e3ef,
                "application failure left partial highlights"
            )
            equal(vim.api.nvim_get_hl(0, { name = "@variable.member" }).fg, 0x123456, "rollback lost local options")

            flume.set_highlights = original_highlights
            publish("opal")
            equal(uv.fs_readlink(data .. "/state/current"), failed_set, "application retry changed the published set")
            await_background(0xe5dfeb)

            flume.setup({ schema = "opal", watch_sync = false })
            publish("mira")
            vim.wait(200, function()
                return false
            end, 10)
            equal(flume.config.schema, "opal", "disabled receiver followed publication")
            equal(vim.api.nvim_get_hl(0, { name = "Normal" }).bg, 0xe5dfeb, "disabled receiver repainted")

            flume.setup({ schema = "opal" })
            vim.cmd.colorscheme("habamax")
            local foreign_background = vim.api.nvim_get_hl(0, { name = "Normal" }).bg
            publish("opal")
            vim.wait(200, function()
                return false
            end, 10)
            equal(vim.g.colors_name, "habamax", "publication replaced a foreign colorscheme")
            equal(vim.api.nvim_get_hl(0, { name = "Normal" }).bg, foreign_background, "foreign theme repainted")
        end, debug.traceback)

        require("flume.watch").stop()
        vim.api.nvim_del_augroup_by_id(group)
        package.preload["flume.palette"] = original_loader
        package.preload["flume.compiler"] = nil
        flume.set_highlights = original_highlights
        vim.notify = original_notify
        vim.fn.writefile(original_palette, palette_path)
        vim.fn.writefile(original_tools, tools_path)
        require("flume").reload({ quiet = true })
        require("flume.compiler").compile_all({ activate = false })
        uv.fs_unlink(legacy)
        if original_legacy then
            assert(uv.fs_symlink(original_legacy, legacy, { dir = true, junction = false }))
        end
        vim.env.FLUME_DATA_DIR = original_data
        vim.fn.delete(data, "rf")
        require("flume").setup({ watch_sync = false })
        if not ok then
            error(err)
        end
    end)
end

return M
