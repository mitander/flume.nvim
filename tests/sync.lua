local M = {}

function M.register(test, equal, truthy)
    test("sync applies schemas and preserves a no-argument entry point", function()
        local synchronized_schema = nil
        package.loaded["flume.sync"] = {
            run = function(opts)
                synchronized_schema = opts.schema
                return { any = false, count = 0 }
            end,
        }

        vim.cmd.colorscheme("flume-dusk")
        vim.cmd("FlumeSync")
        equal(synchronized_schema, "dusk", "implicit synchronized schema")
        equal(vim.g.colors_name, "flume-dusk", "implicit sync entry point")

        vim.cmd("FlumeSync opal")
        package.loaded["flume.sync"] = nil
        equal(synchronized_schema, "opal", "explicit synchronized schema")
        equal(require("flume").config.schema, "opal", "editor schema after sync")
        equal(vim.g.colors_name, "flume-opal", "editor colorscheme after sync")
    end)

    test("Linux sync reloads Ghostty with SIGUSR2 and reports adapter failures", function()
        local state = require("flume.state")
        local original_activate = state.activate
        local original_system = vim.fn.system
        local original_executable = vim.fn.executable
        local original_has = vim.fn.has
        local original_home = vim.env.HOME
        local original_tmux = vim.env.TMUX
        local calls, exit_code, pkill_available = {}, 0, true

        state.activate = function()
            return {}
        end
        vim.env.HOME = ""
        vim.env.TMUX = nil
        vim.fn.has = function(name)
            if name == "linux" then
                return 1
            end
            if name == "mac" then
                return 0
            end
            return original_has(name)
        end
        vim.fn.executable = function(name)
            return name == "pkill" and pkill_available and 1 or 0
        end
        vim.fn.system = function(command)
            calls[#calls + 1] = command
            -- Set the real shell status without signalling any host processes.
            return original_system({ "sh", "-c", "exit " .. exit_code })
        end

        local ok, err = xpcall(function()
            local sync = require("flume.sync")
            for code = 0, 3 do
                calls = {}
                exit_code = code
                local result = sync.run({ schema = "mira", quiet = true })
                equal(result.ghostty_reloaded, code == 0, "Linux reload status for exit " .. code)
                equal(#calls, 1, "Linux adapter call count")
                equal(
                    table.concat(calls[1], ","),
                    "pkill,-USR2,-x,(ghostty|\\.ghostty-wrappe)",
                    "exact plain and Nix Linux reload command"
                )
            end

            calls = {}
            pkill_available = false
            local result = sync.run({ schema = "mira", quiet = true })
            equal(result.ghostty_reloaded, false, "missing pkill reported success")
            equal(#calls, 0, "missing pkill invoked adapter")
        end, debug.traceback)

        state.activate = original_activate
        vim.fn.system = original_system
        vim.fn.executable = original_executable
        vim.fn.has = original_has
        vim.env.HOME = original_home
        vim.env.TMUX = original_tmux
        if not ok then
            error(err)
        end
    end)

    test("Pi notifications refresh only links that follow shared state", function()
        local uv = vim.uv or vim.loop
        local state = require("flume.state")
        local activate, legacy = state.activate, state.get_legacy_current
        local home, data = vim.env.HOME, vim.env.FLUME_DATA_DIR
        local executable, symlink = vim.fn.executable, uv.fs_symlink
        local root = vim.fn.tempname()
        local path = root .. "/.pi/agent/themes/flume.json"
        local current = root .. "/current/pi.json"
        local personal = root .. "/personal.json"
        local function notify()
            return require("flume.sync").run({ schema = "opal", quiet = true }).pi_notified
        end

        local ok, err = xpcall(function()
            vim.env.HOME, vim.env.FLUME_DATA_DIR = root, root
            vim.fn.executable = function()
                return 0
            end
            state.activate = function()
                return {}
            end
            state.get_legacy_current = function()
                return root .. "/legacy"
            end
            vim.fn.mkdir(vim.fs.dirname(path), "p")
            vim.fn.mkdir(root .. "/set", "p")
            vim.fn.writefile({ "theme" }, root .. "/set/pi.json")
            vim.fn.writefile({ "personal" }, personal)
            assert(symlink("set", root .. "/current"))
            assert(symlink(root .. "/current", root .. "/legacy"))

            local function check(target, expected)
                assert(symlink(target, path))
                local before = assert(uv.fs_lstat(path)).ino
                equal(notify(), expected, target .. " notification")
                equal(uv.fs_lstat(path).ino ~= before, expected, target .. " replacement")
                equal(uv.fs_readlink(path), target, "Pi link retargeted")
                assert(uv.fs_unlink(path))
            end
            check(personal, false)
            check(root .. "/set/pi.json", false)
            check(current, true)
            check(root .. "/legacy/pi.json", true)
            check("../../../current/pi.json", true)
            check("../../../legacy/pi.json", true)
            check("../../../set/pi.json", false)
            check("../../../personal.json", false)
            check("../../../missing/../current/pi.json", false)
            vim.fn.mkdir(root .. "/other", "p")
            assert(symlink("../set", root .. "/other/current"))
            check("../../../other/current/pi.json", false)
            assert(symlink(root .. "/other", vim.fs.dirname(path) .. "/alias"))
            check("alias/../current/pi.json", true)
            assert(uv.fs_unlink(vim.fs.dirname(path) .. "/alias"))
            assert(uv.fs_unlink(root .. "/legacy"))
            check(root .. "/legacy/pi.json", false)
            check("../../../legacy/pi.json", false)

            assert(symlink("../../../current/pi.json", path))
            uv.fs_symlink = function(target, staged, opts)
                local linked = assert(symlink(target, staged, opts))
                assert(uv.fs_unlink(path))
                assert(symlink(personal, path))
                return linked
            end
            equal(notify(), false, "Pi link changed during staging")
            equal(uv.fs_readlink(path), personal, "replacement link overwritten")
            equal(#vim.fn.readdir(vim.fs.dirname(path)), 1, "staged link left behind")
        end, debug.traceback)
        uv.fs_symlink, vim.fn.executable = symlink, executable
        state.activate, state.get_legacy_current = activate, legacy
        vim.env.HOME, vim.env.FLUME_DATA_DIR = home, data
        vim.fn.delete(root, "rf")
        if not ok then
            error(err)
        end
    end)

    test("sync feedback names only installed integrations needing a reload", function()
        local state = require("flume.state")
        local apps = require("flume.integrations").apps
        local original_activate, original_current = state.activate, state.get_current
        local original_system, original_has = vim.fn.system, vim.fn.has
        local original_executable, original_notify = vim.fn.executable, vim.notify
        local original_home, original_tmux = vim.env.HOME, vim.env.TMUX
        local root = vim.fn.tempname()
        local destinations = {}
        local message
        vim.fn.mkdir(root .. "/current", "p")
        state.activate = function()
            return {}
        end
        state.get_current = function()
            return root .. "/current"
        end
        vim.fn.executable = function()
            return 0
        end
        vim.notify = function(value)
            message = value
        end
        vim.env.HOME, vim.env.TMUX = root, nil
        for _, name in ipairs({ "ghostty", "tmux", "pi" }) do
            destinations[name] = apps[name].dest
            apps[name].dest = root .. "/" .. name
        end

        local ok, err = xpcall(function()
            local sync = require("flume.sync")
            sync.run({ schema = "opal" })
            equal(message, "Flume schema opal synchronized", "unconfigured apps produce no reload noise")

            local uv = vim.uv or vim.loop
            vim.fn.writefile({ "unrelated theme" }, root .. "/personal")
            assert(uv.fs_symlink(root .. "/personal", apps.ghostty.dest))
            sync.run({ schema = "opal" })
            equal(message, "Flume schema opal synchronized", "foreign theme links produce no reload noise")
            assert(uv.fs_unlink(apps.ghostty.dest))

            vim.fn.writefile({ "theme" }, root .. "/current/ghostty")
            assert(uv.fs_symlink(root .. "/current/ghostty", apps.ghostty.dest))
            sync.run({ schema = "opal" })
            equal(
                message,
                "Flume schema opal synchronized\nGhostty: reload configuration manually.",
                "installed adapter failure retains an actionable hint"
            )
            vim.fn.has = function(name)
                if name == "mac" then
                    return 1
                elseif name == "linux" then
                    return 0
                end
                return original_has(name)
            end
            vim.fn.executable = function(name)
                return name == "osascript" and 1 or 0
            end
            for _, case in ipairs({
                { output = "0\n", status = 0, reloaded = false },
                { output = "2\n", status = 0, reloaded = true },
                { output = "invalid", status = 0, reloaded = false },
                { output = "2", status = 1, reloaded = false },
                { output = "-1", status = 0, reloaded = false },
            }) do
                local calls = 0
                vim.fn.system = function(command)
                    equal(command[1], "osascript", "unexpected native adapter")
                    calls = calls + 1
                    original_system({ "sh", "-c", "exit " .. case.status })
                    return case.output
                end
                local result = sync.run({ schema = "opal" })
                equal(calls, 1, "Ghostty count observation must invoke the stub")
                equal(result.ghostty_reloaded, case.reloaded, "Ghostty reload count " .. case.output)
                equal(
                    message,
                    "Flume schema opal synchronized"
                        .. (case.reloaded and "" or "\nGhostty: reload configuration manually."),
                    "Ghostty reload-count feedback"
                )
            end
            message = nil
            sync.run({ schema = "opal", quiet = true })
            equal(message, nil, "quiet sync stays silent")
        end, debug.traceback)

        for name, destination in pairs(destinations) do
            apps[name].dest = destination
        end
        state.activate, state.get_current = original_activate, original_current
        vim.fn.system, vim.fn.has = original_system, original_has
        vim.fn.executable, vim.notify = original_executable, original_notify
        vim.env.HOME, vim.env.TMUX = original_home, original_tmux
        vim.fn.delete(root, "rf")
        if not ok then
            error(err)
        end
    end)

    test("real sync command publishes before reload adapters and editor notification", function()
        local flume = require("flume")
        local state = require("flume.state")
        local original_legacy = state.get_legacy_current
        local original_data = vim.env.FLUME_DATA_DIR
        local original_home = vim.env.HOME
        local original_tmux = vim.env.TMUX
        local original_system = vim.fn.system
        local original_executable = vim.fn.executable
        local original_has = vim.fn.has
        local original_notify = vim.notify
        local root = vim.fn.tempname()
        state.get_legacy_current = function()
            return root .. "/legacy"
        end
        vim.env.FLUME_DATA_DIR = root .. "/data"
        vim.env.HOME = root
        vim.env.TMUX = "test-session"
        flume.setup({ schema = "dusk", watch_sync = false, overrides = { accent = "#abcdef" } })

        local requested, previous
        local calls, events, notices = {}, 0, 0
        local group = vim.api.nvim_create_augroup("FlumeRealSyncTest", { clear = true })
        vim.api.nvim_create_autocmd("ColorScheme", {
            group = group,
            callback = function()
                events = events + 1
                equal(state.get_schema(), requested, "notification preceded publication")
                equal(flume.config.schema, requested, "notification preceded editor application")
                equal(flume.colors.accent, "#abcdef", "transition lost overrides")
                truthy(flume.is_active(), "notification has wrong editor identity")
                equal(table.concat(calls, ","), "osascript,tmux", "notification preceded reload adapters")
            end,
        })

        vim.fn.executable = function(name)
            return (name == "osascript" or name == "tmux") and 1 or 0
        end
        vim.fn.has = function(name)
            if name == "mac" then
                return 1
            end
            if name == "linux" then
                return 0
            end
            return original_has(name)
        end
        vim.fn.system = function(command)
            equal(state.get_schema(), requested, "reload adapter preceded publication")
            equal(flume.config.schema, previous, "reload adapter ran after editor application")
            calls[#calls + 1] = command[1]
            -- A failed Ghostty reload must not prevent the next adapter or editor application.
            return command[1] == "osascript" and "not a reload count" or ""
        end
        vim.notify = function(message, level)
            if level == vim.log.levels.INFO then
                notices = notices + 1
                truthy(message:find("synchronized", 1, true), "unexpected success notice")
            end
        end

        local ok, err = xpcall(function()
            for _, schema in ipairs({ "opal", "mira", "mesa", "dusk" }) do
                requested, previous = schema, flume.config.schema
                calls = {}
                vim.cmd("FlumeSync " .. schema)
                equal(flume.config.schema, schema, "real command did not apply palette")
                local export =
                    vim.json.decode(table.concat(vim.fn.readfile(state.get_current() .. "/palette.json"), "\n"))
                equal(export.schema, schema, "export did not switch")
                equal(
                    export.colors.accent,
                    require("flume.palette")[schema].accent,
                    "editor override leaked into export"
                )
            end
            equal(events, 4, "command notification count")
            equal(notices, 4, "synchronization success count")

            requested, previous = "opal", flume.config.schema
            calls = {}
            local result = require("flume.sync").run({ schema = requested, quiet = true })
            equal(result.ghostty_reloaded, false, "failed reload reported success")
            equal(result.pi_notified, false, "missing Pi link reported success")
            equal(flume.config.schema, previous, "sync implementation applied editor itself")
            equal(events, 4, "sync implementation emitted editor notification")

            -- Publication failure must leave both choices intact and skip reload adapters.
            requested, previous = "mesa", flume.config.schema
            calls = {}
            local uv = vim.uv or vim.loop
            local rename = uv.fs_rename
            uv.fs_rename = function(source, destination, ...)
                if destination == state.get_current() then
                    return nil, "injected publication failure"
                end
                return rename(source, destination, ...)
            end
            local synchronized = pcall(vim.cmd, "FlumeSync " .. requested)
            uv.fs_rename = rename
            equal(synchronized, false, "failed publication reported success")
            equal(state.get_schema(), "opal", "failed publication changed shared choice")
            equal(flume.config.schema, previous, "failed publication changed editor choice")
            equal(#calls, 0, "failed publication invoked reload adapters")
            equal(events, 4, "failed publication notified editor")
            equal(notices, 4, "failed publication reported synchronization")
        end, debug.traceback)

        vim.api.nvim_del_augroup_by_id(group)
        vim.fn.system = original_system
        vim.fn.executable = original_executable
        vim.fn.has = original_has
        vim.notify = original_notify
        state.get_legacy_current = original_legacy
        vim.env.FLUME_DATA_DIR = original_data
        vim.env.HOME = original_home
        vim.env.TMUX = original_tmux
        vim.fn.delete(root, "rf")
        flume.setup({ watch_sync = false })
        if not ok then
            error(err)
        end
    end)
end

return M
