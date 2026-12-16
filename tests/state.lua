local M = {}

function M.register(test, equal, truthy)
    test("shared state survives checkout replacement and legacy includes follow", function()
        local extras = require("flume.extras")
        local original_dir = extras.get_plugin_dir
        local original_data = vim.env.FLUME_DATA_DIR
        local root = vim.fn.tempname()
        local checkout = root .. "/plugin"
        local data = root .. "/data"
        local uv = vim.uv or vim.loop

        local ok, err = xpcall(function()
            vim.fn.mkdir(checkout .. "/extras/old", "p")
            vim.fn.writefile({ "opal" }, checkout .. "/extras/old/schema")
            assert(uv.fs_symlink(".current-set-opal-0123456789abcdef", checkout .. "/extras/current"))
            assert(uv.fs_rename(checkout .. "/extras/old", checkout .. "/extras/.current-set-opal-0123456789abcdef"))

            for _, integration in ipairs(extras.integrations) do
                for _, schema in ipairs(require("flume.palette").schema_order) do
                    local source = integration.source:format("-" .. schema)
                    vim.fn.mkdir(vim.fn.fnamemodify(checkout .. "/" .. source, ":h"), "p")
                    vim.fn.writefile(
                        vim.fn.readfile(original_dir() .. "/" .. source, "b"),
                        checkout .. "/" .. source,
                        "b"
                    )
                end
            end
            extras.get_plugin_dir = function()
                return checkout
            end
            vim.env.FLUME_DATA_DIR = data
            local state = require("flume.state")
            equal(state.get_schema(), "opal", "legacy startup migration")

            require("flume.compiler").activate("mira")
            equal(state.get_schema(), "mira", "shared marker")
            equal(uv.fs_readlink(checkout .. "/extras/current"), data .. "/current", "legacy forwarding")
            equal(vim.fn.readfile(checkout .. "/extras/current/schema")[1], "mira", "legacy consumer")
            equal(
                vim.fn.readfile(checkout .. "/extras/.current-set-opal-0123456789abcdef/schema")[1],
                "opal",
                "old data retained"
            )
            local exported = vim.json.decode(table.concat(vim.fn.readfile(data .. "/current/palette.json"), "\n"))
            equal(exported.schema, "mira", "semantic export in active set")
            equal(exported.colors.bg, require("flume.palette").mira.bg, "semantic active colors")

            local app = extras.get_apps().ghostty
            local destination = app.dest
            app.dest = root .. "/ghostty"
            extras.install("ghostty")
            app.dest = destination
            equal(uv.fs_readlink(root .. "/ghostty"), data .. "/current/ghostty", "installer checkout independence")

            vim.fn.delete(checkout, "rf")
            equal(state.get_schema(), "mira", "plugin uninstall removed shared choice")
            truthy(vim.fn.filereadable(root .. "/ghostty") == 1, "plugin uninstall broke installed theme")

            -- An invalid marker in the new owner must not revive legacy state.
            vim.fn.writefile({ "unknown" }, data .. "/current/schema")
            equal(state.get_schema(), nil, "invalid new state fallback")
        end, debug.traceback)
        extras.get_plugin_dir = original_dir
        vim.env.FLUME_DATA_DIR = original_data
        vim.fn.delete(root, "rf")
        if not ok then
            error(err)
        end
    end)

    test("state publishes recovery sets and forwards their legacy links without the compiler", function()
        local state = require("flume.state")
        local uv = vim.uv or vim.loop
        local original_legacy = state.get_legacy_current
        local original_data = vim.env.FLUME_DATA_DIR
        local original_compiler = package.loaded["flume.compiler"]
        local original_compiler_preload = package.preload["flume.compiler"]
        local root = vim.fn.tempname()

        state.get_legacy_current = function()
            return root .. "/legacy"
        end
        vim.env.FLUME_DATA_DIR = root
        package.loaded["flume.compiler"] = nil
        package.preload["flume.compiler"] = function()
            error("publication must not load the compiler")
        end

        local ok, err = xpcall(function()
            state.activate("mira")
            local original_set = uv.fs_readlink(state.get_current())
            local backup = original_set .. "-backup"
            vim.fn.system({ "cp", "-R", root .. "/" .. original_set, root .. "/" .. backup })
            equal(vim.v.shell_error, 0, "copy identical but unrelated backup")
            vim.fn.writefile({ "corrupt" }, state.get_current() .. "/pi.json")
            state.activate("mira")
            local recovered_set = uv.fs_readlink(state.get_current())
            truthy(recovered_set ~= original_set, "corrupt set was reused")
            truthy(recovered_set ~= backup, "unrecognized backup became active")
            state.activate("mira")
            equal(uv.fs_readlink(state.get_current()), recovered_set, "recovery set was not reusable")

            assert(uv.fs_unlink(root .. "/legacy"))
            assert(uv.fs_symlink(recovered_set, root .. "/legacy"))
            vim.env.FLUME_DATA_DIR = root .. "/new-owner"
            state.activate("opal")
            equal(uv.fs_readlink(root .. "/legacy"), state.get_current(), "recovery name was not recognized")
            equal(vim.fn.readfile(root .. "/legacy/schema")[1], "opal", "legacy reader did not follow")
            equal(vim.fn.readfile(root .. "/" .. recovered_set .. "/schema")[1], "mira", "recovery set was deleted")
            equal(vim.fn.readfile(root .. "/" .. original_set .. "/pi.json")[1], "corrupt", "old set was replaced")
        end, debug.traceback)

        package.loaded["flume.compiler"] = original_compiler
        package.preload["flume.compiler"] = original_compiler_preload
        state.get_legacy_current = original_legacy
        vim.env.FLUME_DATA_DIR = original_data
        vim.fn.delete(root, "rf")
        if not ok then
            error(err)
        end
    end)

    test("legacy forwarding preserves current through a data directory alias", function()
        local state = require("flume.state")
        local uv = vim.uv or vim.loop
        local root = vim.fn.tempname()
        local original_data, original_legacy = vim.env.FLUME_DATA_DIR, state.get_legacy_current
        state.get_legacy_current = function()
            return root .. "/extras/current"
        end
        vim.env.FLUME_DATA_DIR = root .. "/alias"
        local ok, err = xpcall(function()
            vim.fn.mkdir(root .. "/extras", "p")
            assert(uv.fs_symlink("extras", root .. "/alias", { dir = true }))
            for _, schema in ipairs({ "dusk", "opal" }) do
                state.activate(schema)
                equal(state.get_schema(), schema, "shared choice unreadable through alias")
                equal(vim.fn.readfile(root .. "/extras/current/schema")[1], schema, "legacy reader lost active set")
            end
        end, debug.traceback)
        vim.env.FLUME_DATA_DIR, state.get_legacy_current = original_data, original_legacy
        vim.fn.delete(root, "rf")
        assert(ok, err)
    end)

    test("publication refuses unrelated current paths before and during staging", function()
        local state = require("flume.state")
        local uv = vim.uv or vim.loop
        local root = vim.fn.tempname()
        local original_data, original_legacy = vim.env.FLUME_DATA_DIR, state.get_legacy_current
        local symlink = uv.fs_symlink
        vim.env.FLUME_DATA_DIR = root
        state.get_legacy_current = function()
            return root .. "/legacy"
        end
        local current = state.get_current()
        local function refused()
            local activated, reason = pcall(state.activate, "opal")
            truthy(
                not activated and tostring(reason):find("Refusing to replace " .. current, 1, true),
                tostring(reason)
            )
            equal(uv.fs_lstat(root .. "/legacy"), nil, "refusal forwarded legacy state")
            equal(#vim.fn.glob(root .. "/.current-link-*", false, true), 0, "staged link survived")
            equal(#vim.fn.glob(root .. "/.current-stage-*", false, true), 0, "staged directory survived")
        end
        local ok, err = xpcall(function()
            vim.fn.mkdir(current, "p")
            vim.fn.writefile({ "notes" }, current .. "/notes.txt")
            refused()
            equal(vim.fn.readfile(current .. "/notes.txt")[1], "notes", "directory contents lost")
            assert(uv.fs_rename(current, root .. "/personal"))
            assert(symlink("personal", current))
            refused()
            local readlink = uv.fs_readlink
            uv.fs_readlink = function()
                return nil, "injected readlink failure"
            end
            local activated, reason = pcall(state.activate, "opal")
            uv.fs_readlink = readlink
            truthy(not activated and tostring(reason):find("injected readlink failure", 1, true), tostring(reason))
            equal(uv.fs_readlink(current), "personal", "unrelated link replaced")
            assert(uv.fs_unlink(current))
            vim.fn.writefile({ "original" }, current)
            refused()
            equal(vim.fn.readfile(current)[1], "original", "regular file replaced")
            assert(uv.fs_unlink(current))

            uv.fs_symlink = function(target, path, ...)
                if path:find("/.current-link-", 1, true) then
                    vim.fn.writefile({ "new file" }, current)
                end
                return symlink(target, path, ...)
            end
            refused()
            equal(vim.fn.readfile(current)[1], "new file", "file created during staging replaced")
        end, debug.traceback)
        uv.fs_symlink = symlink
        vim.env.FLUME_DATA_DIR, state.get_legacy_current = original_data, original_legacy
        vim.fn.delete(root, "rf")
        assert(ok, err)
    end)

    test("compatibility failures preserve shared activation and user paths", function()
        local state = require("flume.state")
        local original_legacy = state.get_legacy_current
        local original_data = vim.env.FLUME_DATA_DIR
        local original_notify = vim.notify
        local root = vim.fn.tempname()
        vim.fn.mkdir(root, "p")
        state.get_legacy_current = function()
            return root .. "/legacy"
        end
        vim.env.FLUME_DATA_DIR = root .. "/data"
        local warnings = 0
        vim.notify = function(_, level)
            if level == vim.log.levels.WARN then
                warnings = warnings + 1
            end
        end
        local ok, err = xpcall(function()
            vim.fn.writefile({ "user data" }, root .. "/legacy")
            require("flume.compiler").activate("opal")
            equal(state.get_schema(), "opal", "compatibility failure prevented sync")
            equal(vim.fn.readfile(root .. "/legacy")[1], "user data", "user path replaced")
            equal(warnings, 1, "missing compatibility warning")

            local uv = vim.uv or vim.loop
            local rename = uv.fs_rename
            uv.fs_rename = function(source, destination, ...)
                if destination == state.get_current() then
                    return nil, "injected swap failure"
                end
                return rename(source, destination, ...)
            end
            local activated = pcall(require("flume.compiler").activate, "mesa")
            uv.fs_rename = rename
            equal(activated, false, "failed publication reported success")
            equal(state.get_schema(), "opal", "failed publication changed active choice")
        end, debug.traceback)
        state.get_legacy_current = original_legacy
        vim.env.FLUME_DATA_DIR = original_data
        vim.notify = original_notify
        vim.fn.delete(root, "rf")
        if not ok then
            error(err)
        end
    end)

    test("failed staged writes preserve the active set and remove private staging", function()
        local state = require("flume.state")
        local original_data = vim.env.FLUME_DATA_DIR
        local original_legacy = state.get_legacy_current
        local original_open = io.open
        local root = vim.fn.tempname()
        vim.env.FLUME_DATA_DIR = root
        state.get_legacy_current = function()
            return root .. "/legacy"
        end
        local ok, err = xpcall(function()
            state.activate("dusk")
            local current_set = (vim.uv or vim.loop).fs_readlink(state.get_current())

            io.open = function(path, mode)
                if mode == "wb" and path:find("/.current-stage-", 1, true) then
                    return {
                        write = function()
                            return nil, "injected staged write failure"
                        end,
                        close = function()
                            return true
                        end,
                    }
                end
                return original_open(path, mode)
            end

            local activated = pcall(state.activate, "opal")
            io.open = original_open
            equal(activated, false, "failed staged write reported success")
            equal(state.get_schema(), "dusk", "failed staged write changed shared choice")
            equal((vim.uv or vim.loop).fs_readlink(state.get_current()), current_set, "active link changed")
            equal(#vim.fn.glob(root .. "/.current-stage-*", false, true), 0, "private staging survived")
        end, debug.traceback)

        io.open = original_open
        state.get_legacy_current = original_legacy
        vim.env.FLUME_DATA_DIR = original_data
        vim.fn.delete(root, "rf")
        if not ok then
            error(err)
        end
    end)

    test("legacy forwarding serializes ownership checks and rejects path-like targets", function()
        local state = require("flume.state")
        local uv = vim.uv or vim.loop
        local original_legacy = state.get_legacy_current
        local original_data = vim.env.FLUME_DATA_DIR
        local symlink = uv.fs_symlink
        local root = vim.fn.tempname()
        vim.fn.mkdir(root, "p")
        state.get_legacy_current = function()
            return root .. "/legacy"
        end
        vim.env.FLUME_DATA_DIR = root .. "/first"
        local ok, err = xpcall(function()
            assert(symlink(".current-set-opal-0123456789abcdef/../../user", root .. "/legacy"))
            equal(state.forward_legacy(), false, "path-like target was recognized")
            equal(
                uv.fs_readlink(root .. "/legacy"),
                ".current-set-opal-0123456789abcdef/../../user",
                "unknown link changed"
            )

            uv.fs_unlink(root .. "/legacy")
            assert(symlink(".current-set-opal-0123456789abcdef", root .. "/legacy"))
            local second_result
            uv.fs_symlink = function(target, destination, ...)
                if destination:find("legacy.flume-", 1, true) then
                    vim.env.FLUME_DATA_DIR = root .. "/second"
                    second_result = state.forward_legacy()
                    vim.env.FLUME_DATA_DIR = root .. "/first"
                end
                return symlink(target, destination, ...)
            end
            truthy(state.forward_legacy(), "first forwarding failed")
            equal(second_result, false, "second activation bypassed forwarding lock")
            equal(uv.fs_readlink(root .. "/legacy"), root .. "/first/current", "wrong owner forwarded")
            uv.fs_symlink = symlink
            equal(state.forward_legacy(), true, "released lock was not reusable")

            uv.fs_unlink(root .. "/legacy")
            assert(symlink(".current-set-opal-0123456789abcdef", root .. "/legacy"))
            uv.fs_symlink = function(target, destination, ...)
                local result, error_message = symlink(target, destination, ...)
                if destination:find("legacy.flume-", 1, true) then
                    uv.fs_unlink(root .. "/legacy")
                    vim.fn.writefile({ "new user file" }, root .. "/legacy")
                end
                return result, error_message
            end
            equal(state.forward_legacy(), false, "changed path was overwritten")
            equal(vim.fn.readfile(root .. "/legacy")[1], "new user file", "racing user file changed")
        end, debug.traceback)

        uv.fs_symlink = symlink
        state.get_legacy_current = original_legacy
        vim.env.FLUME_DATA_DIR = original_data
        vim.fn.delete(root, "rf")
        if not ok then
            error(err)
        end
    end)
end

return M
