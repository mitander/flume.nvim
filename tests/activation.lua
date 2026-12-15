local M = {}
local read_all = require("tests.helpers").read_all

function M.register(test, equal, truthy)
    local function check_lsd_metadata(content, colors, light)
        local roles = {
            read = "muted",
            ["no-access"] = "muted",
            unmodified = "muted",
            ignored = "muted",
            older = "syntax_doc_comment",
            context = "syntax_doc_comment",
            none = "info",
            small = "info",
        }
        if light then
            roles.write = "muted"
            roles.exec = "muted"
        end
        for field, role in pairs(roles) do
            local color = content:match("\n  " .. field:gsub("%-", "%%-") .. ': "(#[%x]+)"')
            truthy(color, "missing LSD metadata field: " .. field)
            equal(color, colors[role], "LSD " .. field .. " role " .. role)
        end
    end

    local palettes = require("flume.palette")
    local palette = palettes.dusk

    test("generated extras are current and machine-readable", function()
        local active_schema_file = io.open("extras/current/schema", "rb")
        local active_schema = active_schema_file and active_schema_file:read("*l") or "dusk"
        if active_schema_file then
            active_schema_file:close()
        end
        if not palettes.schemas[active_schema] then
            active_schema = "dusk"
        end
        local changed = require("flume.compiler").compile_all({ quiet = true, activate = false })
        equal(changed.any, false, "generated extras drift")
        equal(changed.count, 0, "generated extras changed count")

        local decoded = vim.json.decode(read_all("extras/pi/flume-dusk.json"))
        truthy(type(decoded) == "table" and decoded.name, "Pi theme JSON is invalid")
        equal(decoded.vars.diffAdd, palette.diff_add, "Pi added-line color")
        equal(decoded.vars.diffDelete, palette.diff_delete, "Pi removed-line color")
        equal(decoded.colors.toolDiffAdded, "diffAdd", "Pi added-line semantic role")
        equal(decoded.colors.toolDiffRemoved, "diffDelete", "Pi removed-line semantic role")

        local generated_diff_contracts = {
            ["extras/lazygit/flume-dusk.yml"] = {
                'inactiveViewSelectedLineBgColor: ["' .. palette.surface .. '"]',
                'unstagedChangesColor: ["' .. palette.diff_delete .. '"]',
                '--minus-style="syntax ' .. palette.diff_delete_bg .. '"',
                '--minus-emph-style="syntax ul ' .. palette.diff_delete_emphasis .. '"',
                '--plus-style="syntax ' .. palette.diff_add_bg .. '"',
                '--plus-emph-style="syntax ul ' .. palette.diff_add_emphasis .. '"',
                "--line-numbers-minus-style=" .. palette.diff_delete,
                "--line-numbers-plus-style=" .. palette.diff_add,
            },
            ["extras/delta/flume-dusk.gitconfig"] = {
                'minus-style = syntax "' .. palette.diff_delete_bg .. '"',
                'minus-emph-style = syntax ul "' .. palette.diff_delete_emphasis .. '"',
                'plus-style = syntax "' .. palette.diff_add_bg .. '"',
                'plus-emph-style = syntax ul "' .. palette.diff_add_emphasis .. '"',
                'line-numbers-minus-style = "' .. palette.diff_delete .. '"',
                'line-numbers-plus-style = "' .. palette.diff_add .. '"',
            },
        }
        for path, expected_mappings in pairs(generated_diff_contracts) do
            local generated_content = read_all(path)
            for _, expected in ipairs(expected_mappings) do
                truthy(generated_content:find(expected, 1, true), path .. " is missing mapping " .. expected)
            end
            truthy(
                not generated_content:find("\n    selectedRangeBgColor:", 1, true),
                path .. " uses a removed Lazygit key"
            )
            truthy(
                not generated_content:find("\n    stagedChangesColor:", 1, true),
                path .. " uses a removed Lazygit key"
            )
        end

        local content = read_all("extras/ghostty/flume-dusk")
        local slots = {}
        for index in content:gmatch("palette = (%d+)=") do
            slots[tonumber(index)] = true
        end
        for index = 0, 15 do
            truthy(slots[index], "Ghostty theme is missing ANSI slot " .. index)
        end

        local compiler = require("flume.compiler")
        local activation_contract = {
            ghostty = { source = "extras/ghostty/flume%s", current = "extras/current/ghostty" },
            kitty = { source = "extras/kitty/flume%s.conf", current = "extras/current/kitty.conf" },
            tmux = { source = "extras/tmux/colors%s.conf", current = "extras/current/tmux.conf" },
            lsd = { source = "extras/lsd/colors%s.yaml", current = "extras/current/lsd.yaml" },
            opencode = { source = "extras/opencode/flume%s.json", current = "extras/current/opencode.json" },
            lazygit = { source = "extras/lazygit/flume%s.yml", current = "extras/current/lazygit.yml" },
            fzf = { source = "extras/fzf/flume%s.opts", current = "extras/current/fzf.opts" },
            delta = { source = "extras/delta/flume%s.gitconfig", current = "extras/current/delta.gitconfig" },
            pi = { source = "extras/pi/flume%s.json", current = "extras/current/pi.json" },
            fish = { source = "extras/fish/flume%s.fish", current = "extras/current/fish.fish" },
            fish_tools = { source = "extras/fish/flume-tools.fish", current = "extras/current/fish-tools.fish" },
            palette = { source = "extras/palette/flume%s.json", current = "extras/current/palette.json" },
        }
        for _, schema in ipairs(require("flume.palette").schema_order) do
            local suffix = require("flume.palette").schemas[schema].suffix
            local lsd = read_all("extras/lsd/colors" .. suffix .. ".yaml")
            truthy(not lsd:find("\nname:", 1, true), schema .. " LSD theme uses unsupported name keys")
            local colors = palettes[schema]
            local light = palettes.schemas[schema].appearance == "light"
            check_lsd_metadata(lsd, colors, light)
            local changed, replacements = lsd:gsub('(\n  read: ")#[%x]+"', '%1#010203"', 1)
            equal(replacements, 1, "LSD negative control changes a quoted value")
            local accepted, failure = pcall(check_lsd_metadata, changed, colors, light)
            equal(accepted, false, "wrong quoted LSD metadata color escaped")
            truthy(
                tostring(failure):find("LSD read role muted", 1, true),
                "wrong-color control failed for another reason"
            )
            local missing = lsd:gsub('\n  read: "#[%x]+"[^\n]*', "", 1)
            accepted, failure = pcall(check_lsd_metadata, missing, colors, light)
            equal(accepted, false, "missing LSD metadata field escaped")
            truthy(
                tostring(failure):find("missing LSD metadata field: read", 1, true),
                "missing-field control lost cause"
            )
            local opencode = vim.json.decode(read_all("extras/opencode/flume" .. suffix .. ".json"))
            equal(opencode.theme.diffLineNumber, "muted", schema .. " OpenCode line numbers are content")
            equal(opencode.theme.markdownBlockQuote, "muted", schema .. " OpenCode block quotes are content")
            if light then
                local selection_fg = require("flume.palette")[schema].selection_fg
                local ghostty = read_all("extras/ghostty/flume" .. suffix)
                equal(
                    ghostty:match("\nselection%-foreground = (#[%x]+)"),
                    selection_fg,
                    schema .. " Ghostty selection foreground"
                )
                local kitty = read_all("extras/kitty/flume" .. suffix .. ".conf")
                equal(
                    kitty:match("\nselection_foreground%s+(#[%x]+)"),
                    selection_fg,
                    schema .. " Kitty selection foreground"
                )
            end

            local pi_theme = vim.json.decode(read_all("extras/pi/flume" .. suffix .. ".json"))
            equal(pi_theme.colors.mdHeading, "accent", schema .. " quiet Pi heading")
            equal(pi_theme.colors.thinkingXhigh, "accent", schema .. " Pi reasoning border uses UI focus ink")
            equal(pi_theme.vars[pi_theme.colors.thinkingXhigh], palettes[schema].accent, schema .. " Pi focus color")
            equal(pi_theme.colors.thinkingText, "muted", schema .. " Pi thinking prose stays quiet")
            equal(
                pi_theme.vars[pi_theme.colors.syntaxKeyword],
                palettes[schema].syntax_keyword,
                schema .. " Pi syntax ink"
            )

            compiler.activate(schema)
            equal(read_all("extras/current/schema"), schema .. "\n", schema .. " active schema marker")
            equal(vim.fn.filereadable("extras/current/tuxedo.toml"), 0, schema .. " obsolete active artifact")
            for adapter, paths in pairs(activation_contract) do
                equal(
                    read_all(paths.current),
                    read_all(paths.source:format(suffix)),
                    schema .. " active " .. adapter .. " extra"
                )
            end
        end

        local invalid_ok = pcall(compiler.activate, "unknown")
        truthy(not invalid_ok, "invalid activation schema was accepted")

        compiler.activate("dusk")
        local missing_source = "extras/pi/flume-opal.json"
        local held_source = missing_source .. ".contract"
        assert((vim.uv or vim.loop).fs_rename(missing_source, held_source))
        local partial_ok = pcall(compiler.activate, "opal")
        assert((vim.uv or vim.loop).fs_rename(held_source, missing_source))
        truthy(not partial_ok, "activation with a missing source unexpectedly succeeded")
        equal(
            read_all("extras/current/ghostty"),
            read_all("extras/ghostty/flume-dusk"),
            "failed activation partially replaced the active set"
        )

        compiler.activate(active_schema)
        equal((vim.uv or vim.loop).fs_lstat("extras/current").type, "link", "active set is not atomically linked")
    end)

    test("interleaved activations preserve complete immutable sets", function()
        local compiler = require("flume.compiler")
        local uv = vim.uv or vim.loop
        local rename = uv.fs_rename
        local original_schema = vim.fn.readfile("extras/current/schema")[1]
        local ok, err = xpcall(function()
            for _, timing in ipairs({ "before", "after" }) do
                for _, second_schema in ipairs({ "opal", "dusk" }) do
                    local interleaved = false
                    local first_set, second_set
                    uv.fs_rename = function(source, destination, ...)
                        local swapping = destination:match("/extras/current$") and not interleaved
                        if swapping then
                            first_set = uv.fs_readlink(source)
                            interleaved = true
                            if timing == "before" then
                                compiler.activate(second_schema)
                                second_set = uv.fs_readlink("extras/current")
                            end
                        end
                        local result, rename_error = rename(source, destination, ...)
                        if swapping and result and timing == "after" then
                            compiler.activate(second_schema)
                            second_set = uv.fs_readlink("extras/current")
                        end
                        return result, rename_error
                    end
                    compiler.activate("dusk")
                    uv.fs_rename = rename

                    truthy(interleaved, "second activation was not interleaved")
                    local expected_schema = timing == "before" and "dusk" or second_schema
                    local current_schema = vim.fn.readfile("extras/current/schema")[1]
                    equal(current_schema, expected_schema, "last swap did not win")
                    for set, schema in pairs({ [first_set] = "dusk", [second_set] = second_schema }) do
                        equal(vim.fn.readfile("extras/" .. set .. "/schema")[1], schema, "immutable schema was deleted")
                        for _, integration in ipairs(require("flume.extras").integrations) do
                            local actual = vim.fn.readfile("extras/" .. set .. "/" .. integration.current, "b")
                            local expected = vim.fn.readfile(integration.source:format("-" .. schema), "b")
                            equal(
                                table.concat(actual, "\n"),
                                table.concat(expected, "\n"),
                                "interleaved " .. integration.name
                            )
                        end
                    end
                end
            end
        end, debug.traceback)

        uv.fs_rename = rename
        compiler.activate(original_schema)
        if not ok then
            error(err)
        end
    end)

    test("activation reuses intact sets and recovers the final integration", function()
        local compiler = require("flume.compiler")
        local uv = vim.uv or vim.loop
        local schema = vim.fn.readfile("extras/current/schema")[1]
        local current = "extras/current/pi.json"
        local expected = vim.fn.readfile("extras/pi/flume-" .. schema .. ".json", "b")
        local original_set = uv.fs_readlink("extras/current")
        local ok, err = xpcall(function()
            local changes = compiler.activate(schema)
            equal(uv.fs_readlink("extras/current"), original_set, "intact set identity")
            equal(vim.tbl_count(changes), 12, "activation result inventory")
            for name, changed in pairs(changes) do
                equal(changed, false, name .. " unchanged artifact")
            end

            vim.fn.writefile({ "corrupt" }, current)
            compiler.activate(schema)
            truthy(uv.fs_readlink("extras/current") ~= original_set, "corrupt set was reused")
            equal(table.concat(vim.fn.readfile(current, "b"), "\n"), table.concat(expected, "\n"), "recovered artifact")

            local recovered_set = uv.fs_readlink("extras/current")
            compiler.activate(schema)
            equal(uv.fs_readlink("extras/current"), recovered_set, "active recovery set was not reused")

            compiler.activate(schema == "opal" and "dusk" or "opal")
            compiler.activate(schema)
            equal(uv.fs_readlink("extras/current"), recovered_set, "inactive recovery set was not reused")
        end, debug.traceback)

        -- Restore the deliberately corrupted immutable set, not the current link.
        vim.fn.writefile(expected, "extras/" .. original_set .. "/pi.json", "b")
        compiler.activate(schema)
        if not ok then
            error(err)
        end
    end)

    test("activation rejects sets with obsolete artifacts", function()
        local compiler = require("flume.compiler")
        local uv = vim.uv or vim.loop
        local schema = vim.fn.readfile("extras/current/schema")[1]
        compiler.activate(schema)
        local original_set = uv.fs_readlink("extras/current")
        local obsolete = "extras/" .. original_set .. "/obsolete.json"
        local ok, err = xpcall(function()
            vim.fn.writefile({ "obsolete" }, obsolete)
            compiler.activate(schema)
            truthy(uv.fs_readlink("extras/current") ~= original_set, "obsolete set was reused")
            equal(
                #vim.fn.glob("extras/current/*", false, true),
                13,
                "ten apps, tool setup, semantic palette and schema"
            )
            equal(vim.fn.filereadable("extras/current/obsolete.json"), 0, "obsolete artifact survived")

            local recovered_set = uv.fs_readlink("extras/current")
            compiler.activate(schema == "opal" and "dusk" or "opal")
            compiler.activate(schema)
            equal(uv.fs_readlink("extras/current"), recovered_set, "clean recovery set was not reused")
            equal(vim.fn.filereadable(obsolete), 1, "previous immutable set was deleted")
        end, debug.traceback)

        uv.fs_unlink(obsolete)
        compiler.activate(schema)
        if not ok then
            error(err)
        end
    end)
end

return M
