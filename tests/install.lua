local M = {}

local helpers = require("tests.helpers")
local read_all = helpers.read_all
local keyset = helpers.keyset
local sorted_keys = helpers.sorted_keys

function M.register(test, equal, truthy)
    test("extra installation replaces symlinks atomically and preserves files", function()
        local original_notify = vim.notify
        local notifications = {}
        vim.notify = function(message, level)
            notifications[#notifications + 1] = { message = message, level = level }
        end

        local extras = require("flume.extras")
        local apps = extras.get_apps()
        local root = vim.fn.tempname()
        vim.fn.mkdir(root, "p")

        local old_target = root .. "/old"
        vim.fn.writefile({ "old" }, old_target)
        local link_dest = root .. "/theme-link"
        assert((vim.uv or vim.loop).fs_symlink(old_target, link_dest))
        apps.contract_link = { src = "README.md", dest = link_dest }
        extras.install("contract_link")
        equal(vim.fn.resolve(link_dest), extras.get_plugin_dir() .. "/README.md", "replacement symlink target")

        local file_dest = root .. "/theme-file"
        vim.fn.writefile({ "keep" }, file_dest)
        apps.contract_file = { src = "README.md", dest = file_dest }
        extras.install("contract_file")
        equal(vim.fn.readfile(file_dest)[1], "keep", "regular destination file")

        truthy(#notifications >= 2, "installer did not report outcomes")
        apps.contract_link = nil
        apps.contract_file = nil
        vim.fn.delete(root, "rf")
        vim.notify = original_notify
    end)

    test("Fish installation requires consent and never edits config.fish", function()
        local extras = require("flume.extras")
        local app = extras.get_apps().fish
        local original_dest, original_select, original_notify = app.dest, vim.ui.select, vim.notify
        local root = vim.fn.tempname()
        local destination = root .. "/fish/conf.d/flume.fish"
        local config = root .. "/fish/config.fish"
        local uv = vim.uv or vim.loop
        local callback, notification
        vim.fn.mkdir(root .. "/fish", "p")
        vim.fn.writefile({ "# personal config" }, config)
        app.dest = destination
        vim.ui.select = function(items, opts, on_choice)
            equal(table.concat(items, ","), "Yes,No", "Fish consent choices")
            truthy(opts.prompt:find("config.fish can override", 1, true), "startup ordering warning")
            callback = on_choice
        end
        vim.notify = function(message)
            notification = message
        end
        local ok, err = pcall(function()
            extras.install("fish")
            equal(vim.fn.getftype(destination), "", "no writes before consent")
            callback("No")
            equal(vim.fn.getftype(destination), "", "decline leaves destination absent")
            truthy(notification:find("if status is-interactive", 1, true), "manual Fish guard")
            truthy(notification:find(extras.get_source_path(app.src), 1, true), "manual active path")

            notification = nil
            extras.install("fish")
            callback(nil)
            equal(notification, nil, "cancel is silent")
            equal(vim.fn.getftype(destination), "", "cancel leaves destination absent")

            local result
            extras.install("fish", function(completed)
                result = completed
            end)
            equal(result, nil, "completion waits for consent")
            callback("Yes")
            equal(result.status, "linked", "accepted installation result")
            equal(result.destination, destination, "actual installation destination")
            truthy(result.next_step:find("Existing shells", 1, true), "post-install reload instruction")
            equal(uv.fs_readlink(destination), extras.get_source_path(app.src), "accepted active link")
            extras.install("fish", function(completed)
                result = completed
            end)
            callback("Yes")
            equal(result.status, "already_linked", "repeated installation result")
            extras.install("fish")
            callback("No")
            equal(uv.fs_readlink(destination), extras.get_source_path(app.src), "decline preserves existing link")

            assert(uv.fs_unlink(destination))
            vim.fn.writefile({ "# keep fragment" }, destination)
            extras.install("fish")
            callback("Yes")
            equal(vim.fn.readfile(destination)[1], "# keep fragment", "regular fragment preserved")
            truthy(notification:find("Refusing to replace", 1, true), "regular fragment refusal")
            equal(vim.fn.readfile(config)[1], "# personal config", "personal config preserved")
        end)
        app.dest, vim.ui.select, vim.notify = original_dest, original_select, original_notify
        vim.fn.delete(root, "rf")
        if not ok then
            error(err)
        end
    end)

    test("Fish tool installation asks before writing and reports cancellation and refusal", function()
        local extras = require("flume.extras")
        local app = extras.get_apps().fish_tools
        local original_dest, original_data = app.dest, vim.env.FLUME_DATA_DIR
        local original_select, original_notify = vim.ui.select, vim.notify
        local root = vim.fn.tempname()
        local callback, result
        app.dest = root .. "/fish/conf.d/flume-tools.fish"
        vim.env.FLUME_DATA_DIR = root .. "/shared"
        vim.ui.select = function(items, opts, done)
            equal(table.concat(items, ","), "Install,Do not install", "installation choices")
            truthy(opts.prompt:find("Existing symlinks may be replaced", 1, true), "replacement warning")
            callback = done
        end
        vim.notify = function() end
        local function install()
            result = nil
            extras.install("fish_tools", function(completed)
                result = completed
            end)
            equal(result, nil, "completion waits for a choice")
        end
        local ok, err = pcall(function()
            install()
            equal(vim.fn.isdirectory(root), 0, "no directories created before consent")
            callback(nil)
            equal(result.status, "cancelled", "cancel settles installation")
            equal(vim.fn.isdirectory(root), 0, "cancel makes no changes")
            install()
            callback("Do not install")
            equal(result.status, "declined", "decline settles installation")
            equal(result.reload_command, nil, "decline does not suggest application")
            equal(vim.fn.isdirectory(root), 0, "decline makes no changes")
            vim.fn.mkdir(vim.fn.fnamemodify(app.dest, ":h"), "p")
            vim.fn.writefile({ "# personal file" }, app.dest)
            install()
            callback("Install")
            equal(result.status, "refused", "adoption cannot overwrite a personal regular file")
            equal(result.reload_command, nil, "failed installation has no reload command")
            equal(vim.fn.readfile(app.dest)[1], "# personal file", "personal fragment preserved")
        end)
        app.dest, vim.env.FLUME_DATA_DIR = original_dest, original_data
        vim.ui.select, vim.notify = original_select, original_notify
        vim.fn.delete(root, "rf")
        if not ok then
            error(err)
        end
    end)

    for _, destination_type in ipairs({ "file", "dir" }) do
        test("Fish tool installation refuses a " .. destination_type .. " before creating shared state", function()
            local extras = require("flume.extras")
            local app = extras.get_apps().fish_tools
            local original_dest, original_data = app.dest, vim.env.FLUME_DATA_DIR
            local original_select, original_notify, original_mkdir = vim.ui.select, vim.notify, vim.fn.mkdir
            local root = vim.fn.tempname()
            app.dest = root .. "/fish/conf.d/flume-tools.fish"
            vim.env.FLUME_DATA_DIR = root .. "/shared"
            vim.ui.select = function(_, _, done)
                done("Install")
            end
            vim.notify = function() end
            local ok, err = pcall(function()
                vim.fn.mkdir(vim.fn.fnamemodify(app.dest, ":h"), "p")
                local personal_file = app.dest
                if destination_type == "dir" then
                    vim.fn.mkdir(app.dest, "p")
                    personal_file = app.dest .. "/personal"
                end
                vim.fn.writefile({ "# personal content" }, personal_file)
                local mkdir_calls = 0
                vim.fn.mkdir = function(...)
                    mkdir_calls = mkdir_calls + 1
                    return original_mkdir(...)
                end

                equal(vim.fn.getftype(root .. "/shared"), "", "no initial shared state")
                local result
                extras.install("fish_tools", function(completed)
                    result = completed
                end)
                equal(result.status, "refused", "occupied destination refused")
                equal(result.reload_command, nil, "refusal has no reload command")
                equal(vim.fn.getftype(app.dest), destination_type, "destination type preserved")
                equal(read_all(personal_file), "# personal content\n", "destination content preserved")
                equal(vim.fn.getftype(root .. "/shared/current"), "", "no active set created")
                equal(vim.fn.getftype(root .. "/shared"), "", "no shared directory created")
                equal(mkdir_calls, 0, "refusal precedes directory creation")
            end)
            app.dest, vim.env.FLUME_DATA_DIR = original_dest, original_data
            vim.ui.select, vim.notify, vim.fn.mkdir = original_select, original_notify, original_mkdir
            vim.fn.delete(root, "rf")
            if not ok then
                error(err)
            end
        end)
    end

    for _, destination_type in ipairs({ "file", "dir" }) do
        test("Fish tool installation preserves a " .. destination_type .. " created during activation", function()
            local extras = require("flume.extras")
            local state = require("flume.state")
            local app = extras.get_apps().fish_tools
            local original_dest, original_data = app.dest, vim.env.FLUME_DATA_DIR
            local original_select, original_notify = vim.ui.select, vim.notify
            local original_legacy_current = state.get_legacy_current
            local root = vim.fn.tempname()
            app.dest = root .. "/fish/conf.d/flume-tools.fish"
            vim.env.FLUME_DATA_DIR = root .. "/shared"
            state.get_legacy_current = function()
                return root .. "/legacy/current"
            end
            vim.ui.select = function(_, _, done)
                done("Install")
            end
            local personal_file = destination_type == "dir" and app.dest .. "/personal" or app.dest
            local callback_calls = 0
            vim.notify = function(message)
                if message:find("legacy links could not be updated", 1, true) then
                    callback_calls = callback_calls + 1
                    equal(vim.fn.getftype(root .. "/shared/current"), "link", "callback follows publication")
                    equal(vim.fn.getftype(app.dest), "", "destination initially absent")
                    vim.fn.mkdir(vim.fn.fnamemodify(personal_file, ":h"), "p")
                    vim.fn.writefile({ "# personal content from notification" }, personal_file)
                end
            end
            local ok, err = pcall(function()
                -- A personal legacy directory makes real activation notify the user.
                vim.fn.mkdir(root .. "/legacy/current", "p")
                local result
                extras.install("fish_tools", function(completed)
                    result = completed
                end)
                equal(callback_calls, 1, "activation invoked the user notification callback")
                equal(
                    read_all(personal_file),
                    "# personal content from notification\n",
                    "destination content preserved"
                )
                equal(vim.fn.getftype(app.dest), destination_type, "destination type preserved")
                equal(result.status, "refused", "newly occupied destination refused")
                equal(result.reload_command, nil, "refusal has no reload command")
            end)
            app.dest, vim.env.FLUME_DATA_DIR = original_dest, original_data
            vim.ui.select, vim.notify = original_select, original_notify
            state.get_legacy_current = original_legacy_current
            vim.fn.delete(root, "rf")
            if not ok then
                error(err)
            end
        end)
    end

    test("Fish tool refusal preserves a stale set and successful reinstall refreshes it completely", function()
        local extras = require("flume.extras")
        local state = require("flume.state")
        local flume = require("flume")
        local app = extras.get_apps().fish_tools
        local original_dest, original_data, original_schema = app.dest, vim.env.FLUME_DATA_DIR, flume.config.schema
        local original_select, original_notify = vim.ui.select, vim.notify
        local uv = vim.uv or vim.loop
        local root = vim.fn.tempname()
        local current = root .. "/shared/current"
        app.dest = root .. "/fish/conf.d/flume-tools.fish"
        vim.env.FLUME_DATA_DIR = root .. "/shared"
        vim.ui.select = function(_, _, done)
            done("Install")
        end
        vim.notify = function() end
        local ok, err = pcall(function()
            state.activate("opal")
            flume.config.schema = "mesa"
            vim.fn.writefile({ "# older tool setup" }, current .. "/fish-tools.fish")
            local old_target = assert(uv.fs_readlink(current))
            local old_set = root .. "/shared/" .. old_target
            local published = {}
            for _, name in ipairs(vim.fn.readdir(old_set)) do
                published[name] = read_all(old_set .. "/" .. name)
            end
            local shared_entries = table.concat(vim.fn.readdir(root .. "/shared"), ",")
            vim.fn.mkdir(vim.fn.fnamemodify(app.dest, ":h"), "p")
            vim.fn.writefile({ "# personal fragment" }, app.dest)

            local result
            extras.install("fish_tools", function(completed)
                result = completed
            end)
            equal(result.status, "refused", "stale helper cannot override refusal")
            equal(read_all(app.dest), "# personal fragment\n", "personal fragment preserved")
            equal(uv.fs_readlink(current), old_target, "refusal preserves active target")
            equal(table.concat(vim.fn.readdir(root .. "/shared"), ","), shared_entries, "no replacement set created")
            equal(sorted_keys(keyset(vim.fn.readdir(old_set))), sorted_keys(published), "published files retained")
            for name, content in pairs(published) do
                equal(read_all(old_set .. "/" .. name), content, "refusal preserves published bytes: " .. name)
            end

            assert(uv.fs_unlink(app.dest))
            assert(uv.fs_symlink(current .. "/fish-tools.fish", app.dest))
            extras.install("fish_tools", function(completed)
                result = completed
            end)
            equal(result.status, "already_linked", "refresh retains installed link")
            equal(uv.fs_readlink(app.dest), current .. "/fish-tools.fish", "stable destination retained")
            truthy(uv.fs_readlink(current) ~= old_target, "stale set replaced before already_linked")
            equal(read_all(current .. "/schema"), "opal\n", "refresh preserves shared schema, not editor schema")
            equal(sorted_keys(keyset(vim.fn.readdir(current))), sorted_keys(published), "replacement set is complete")
            for _, integration in ipairs(require("flume.integrations").list) do
                equal(
                    read_all(current .. "/" .. integration.current),
                    read_all(extras.get_plugin_dir() .. "/" .. integration.source:format("-opal")),
                    "replacement publishes bundled bytes: " .. integration.name
                )
            end
            for name, content in pairs(published) do
                equal(read_all(old_set .. "/" .. name), content, "refresh retains old published bytes: " .. name)
            end
        end)
        app.dest, vim.env.FLUME_DATA_DIR, flume.config.schema = original_dest, original_data, original_schema
        vim.ui.select, vim.notify = original_select, original_notify
        vim.fn.delete(root, "rf")
        if not ok then
            error(err)
        end
    end)

    test("all-app installation waits for each completion before the next prompt", function()
        local extras = require("flume.extras")
        local original_install = extras.install
        local calls, pending, completed = {}, nil, nil
        extras.install = function(name, done)
            calls[#calls + 1] = name
            pending = done
        end
        local ok, err = pcall(function()
            extras.install_all(function(results)
                completed = results
            end)
            equal(table.concat(calls, ","), "ghostty", "only one install starts")
            local names = { "ghostty", "kitty", "tmux", "lsd", "opencode", "lazygit", "fish", "fish_tools", "pi" }
            for index, name in ipairs(names) do
                equal(calls[index], name, "ordered install")
                equal(#calls, index, "no overlapping install")
                equal(completed, nil, "batch completion waits")
                pending({ app = name, status = name == "fish" and "cancelled" or "linked" })
            end
            equal(#completed, #names, "every outcome is reported")
            equal(completed[7].status, "cancelled", "cancelled prompt still settles")
        end)
        extras.install = original_install
        if not ok then
            error(err)
        end
    end)

    test("auto-install destinations remain safe", function()
        local apps_config = require("flume.extras").get_apps()
        local config_home = vim.env.XDG_CONFIG_HOME
        if not config_home or config_home == "" then
            config_home = "~/.config"
        end
        local expected = {
            fish = config_home .. "/fish/conf.d/flume.fish",
            fish_tools = config_home .. "/fish/conf.d/flume-tools.fish",
            pi = "~/.pi/agent/themes/flume.json",
            ghostty = "~/.config/ghostty/themes/flume",
            kitty = "~/.config/kitty/themes/flume.conf",
            opencode = "~/.config/opencode/themes/flume.json",
            tmux = "~/.tmux/flume-theme.conf",
            lsd = "~/.config/lsd/colors.yaml",
            lazygit = "~/.config/lazygit/flume.yml",
        }
        equal(sorted_keys(apps_config), sorted_keys(expected), "auto-install app set")
        for app, destination in pairs(expected) do
            equal(apps_config[app].dest, destination, app .. " safe destination")
        end

        local instructions = table.concat(require("flume.extras").get_instruction_lines(), "\n")
        truthy(not instructions:find("ln -sf", 1, true), "manual instructions force-replace destinations")
        truthy(instructions:find("if [ -e '", 1, true), "manual instructions do not refuse existing files")
        truthy(instructions:find("ln -s '", 1, true), "manual instructions do not shell-quote links")
        truthy(instructions:find("export LG_CONFIG_FILE=", 1, true), "Lazygit instructions configure layered files")
    end)

    test("LSD filename instructions preserve existing color entries", function()
        local lines = require("flume.extras").get_instruction_lines()
        local instructions = table.concat(lines, "\n")
        truthy(instructions:find('set -gx LS_COLORS "$LS_COLORS:ow=0;35"', 1, true), "Fish LSD filename setup")
        truthy(
            instructions:find('export LS_COLORS="${LS_COLORS:+$LS_COLORS:}ow=0;35"', 1, true),
            "Bash/Zsh LSD filename setup"
        )

        local command
        for _, line in ipairs(lines) do
            if line:find("export LS_COLORS=", 1, true) == 1 then
                command = line
            end
        end
        truthy(command, "LSD shell command missing")

        for _, case in ipairs({
            { setup = "unset LS_COLORS", expected = "ow=0;35" },
            { setup = "LS_COLORS=''", expected = "ow=0;35" },
            {
                setup = "LS_COLORS='di=01;34:ow=30;42:tw=30;43:*.rs=35'",
                expected = "di=01;34:ow=30;42:tw=30;43:*.rs=35:ow=0;35",
            },
        }) do
            local output = vim.fn.system({
                "sh",
                "-c",
                case.setup .. "; " .. command .. '; printf "%s" "$LS_COLORS"',
            })
            equal(vim.v.shell_error, 0, "LSD shell setup exits successfully")
            equal(output, case.expected, "LSD shell setup preserves prior entries and appends override")
        end
    end)
end

return M
