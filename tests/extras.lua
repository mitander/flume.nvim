local M = {}

local function read_all(path)
    local file = assert(io.open(path, "rb"))
    local content = file:read("*a")
    file:close()
    return content
end

local function keyset(values)
    local result = {}
    for _, value in ipairs(values) do
        result[value] = true
    end
    return result
end

local function sorted_keys(values)
    local result = vim.tbl_keys(values)
    table.sort(result)
    return table.concat(result, ",")
end

local function luminance(hex)
    local function channel(offset)
        local value = tonumber(hex:sub(offset, offset + 1), 16) / 255
        return value <= 0.04045 and value / 12.92 or ((value + 0.055) / 1.055) ^ 2.4
    end
    return 0.2126 * channel(2) + 0.7152 * channel(4) + 0.0722 * channel(6)
end

local function contrast(a, b)
    local lighter = math.max(luminance(a), luminance(b))
    local darker = math.min(luminance(a), luminance(b))
    return (lighter + 0.05) / (darker + 0.05)
end

-- Version 1 consumers may require any of these roles. Keep this inventory independent
-- of the current palette tables so removing a role from source and exports still fails.
local required_v1_roles = {
    "accent",
    "active_line",
    "active_line_number",
    "bg",
    "black",
    "blue",
    "border",
    "border_focused",
    "border_variant",
    "bright_black",
    "bright_blue",
    "bright_cyan",
    "bright_green",
    "bright_magenta",
    "bright_red",
    "bright_white",
    "bright_yellow",
    "cyan",
    "diff_add",
    "diff_add_bg",
    "diff_add_emphasis",
    "diff_change",
    "diff_change_bg",
    "diff_delete",
    "diff_delete_bg",
    "diff_delete_emphasis",
    "diff_text_bg",
    "dim_black",
    "dim_blue",
    "dim_cyan",
    "dim_green",
    "dim_magenta",
    "dim_red",
    "dim_white",
    "dim_yellow",
    "element",
    "element_active",
    "element_hover",
    "error",
    "fg",
    "green",
    "hint",
    "hint_bg",
    "icon_blue",
    "icon_copper",
    "icon_cyan",
    "icon_green",
    "icon_neutral",
    "icon_orange",
    "icon_pink",
    "icon_purple",
    "icon_red",
    "icon_yellow",
    "indent_guide",
    "info",
    "line_number",
    "magenta",
    "match",
    "muted",
    "on_accent",
    "placeholder",
    "predictive",
    "red",
    "selection_bg",
    "selection_fg",
    "success",
    "surface",
    "surface_alt",
    "syntax_attribute",
    "syntax_boolean",
    "syntax_comment",
    "syntax_constant",
    "syntax_doc_comment",
    "syntax_function",
    "syntax_keyword",
    "syntax_namespace",
    "syntax_primary",
    "syntax_property",
    "syntax_punctuation",
    "syntax_punctuation_bracket",
    "syntax_punctuation_special",
    "syntax_special",
    "syntax_string",
    "syntax_type",
    "terminal_bg",
    "text",
    "warn_bg",
    "warning",
    "white",
    "yellow",
}

local function assert_required_v1_roles(colors)
    for _, role in ipairs(required_v1_roles) do
        assert(colors[role], "Missing v1 role: " .. role)
    end
end

function M.register(test, equal, truthy)
    local palettes = require("flume.palette")
    local apps = {
        "ghostty",
        "kitty",
        "tmux",
        "lsd",
        "opencode",
        "lazygit",
        "fish",
        "fzf",
        "delta",
        "pi",
        "palette",
    }

    local function suffix(schema)
        return palettes.schemas[schema].suffix
    end

    local function path(app, schema)
        local ending = suffix(schema)
        local patterns = {
            ghostty = "extras/ghostty/flume%s",
            kitty = "extras/kitty/flume%s.conf",
            tmux = "extras/tmux/colors%s.conf",
            lsd = "extras/lsd/colors%s.yaml",
            opencode = "extras/opencode/flume%s.json",
            lazygit = "extras/lazygit/flume%s.yml",
            fish = "extras/fish/flume%s.fish",
            fzf = "extras/fzf/flume%s.opts",
            delta = "extras/delta/flume%s.gitconfig",
            pi = "extras/pi/flume%s.json",
            palette = "extras/palette/flume%s.json",
        }
        return patterns[app]:format(ending)
    end

    test("integration inventory includes generated palettes and static Fish tool setup", function()
        local expected = { ["extras/fish/flume-tools.fish"] = true }
        for _, app in ipairs(apps) do
            for _, schema in ipairs(palettes.schema_order) do
                expected[path(app, schema)] = true
            end
        end
        local actual = {}
        for _, app in ipairs(apps) do
            for _, artifact in ipairs(vim.fn.glob("extras/" .. app .. "/*", false, true)) do
                if vim.fn.isdirectory(artifact) == 0 then
                    actual[artifact] = true
                end
            end
        end
        equal(sorted_keys(actual), sorted_keys(expected), "generated integration inventory")
        equal(vim.tbl_count(actual), 45, "generated and static artifact count")
        local registered = {}
        for _, integration in ipairs(require("flume.integrations").list) do
            for _, schema in ipairs(palettes.schema_order) do
                registered[integration.source:format(suffix(schema))] = true
            end
        end
        equal(sorted_keys(registered), sorted_keys(expected), "registered artifact inventory")
    end)

    test("versioned semantic exports contain exact canonical roles", function()
        for _, schema in ipairs(palettes.schema_order) do
            local data = vim.json.decode(read_all(path("palette", schema)))
            equal(sorted_keys(data), "appearance,colors,format_version,schema", "export envelope")
            equal(data.format_version, 1, "format version")
            assert_required_v1_roles(data.colors)
            equal(data.schema, schema, "export schema")
            equal(data.appearance, palettes.schemas[schema].appearance, "export appearance")
            equal(sorted_keys(data.colors), sorted_keys(palettes[schema]), "export role inventory")
            for role, color in pairs(palettes[schema]) do
                equal(data.colors[role], color, schema .. " semantic " .. role)
            end
        end
    end)

    test("v1 required roles reject removals even when source and export agree and allow additions", function()
        for _, role in ipairs(required_v1_roles) do
            local source = vim.deepcopy(palettes.dusk)
            source[role] = nil
            local exported = vim.json.decode(vim.json.encode(source))
            equal(sorted_keys(source), sorted_keys(exported), "source and export still agree")
            local ok, err = pcall(assert_required_v1_roles, exported)
            equal(ok, false, "missing frozen role must fail: " .. role)
            truthy(tostring(err):find("Missing v1 role: " .. role, 1, true), "specific missing role")
        end
        local additive = vim.deepcopy(palettes.dusk)
        additive.future_role = "#123456"
        assert_required_v1_roles(additive)
    end)

    test("terminal integration contracts parse for every schema", function()
        local ghostty_scalar_keys = keyset({
            "background",
            "foreground",
            "selection-background",
            "selection-foreground",
            "cursor-color",
            "cursor-text",
        })
        local kitty_keys = keyset({
            "background",
            "foreground",
            "selection_background",
            "selection_foreground",
            "cursor",
            "cursor_text_color",
            "tab_bar_background",
            "tab_bar_margin_color",
            "active_tab_foreground",
            "active_tab_background",
            "active_tab_font_style",
            "inactive_tab_foreground",
            "inactive_tab_background",
            "inactive_tab_font_style",
        })
        for index = 0, 15 do
            kitty_keys["color" .. index] = true
        end

        for _, schema in ipairs(palettes.schema_order) do
            local colors = palettes[schema]
            local ghost = read_all(path("ghostty", schema))
            local scalars, slots = {}, {}
            for line in ghost:gmatch("[^\n]+") do
                local key, value = line:match("^([%w%-]+) = (#[%x]+)$")
                if key == "palette" then
                    error("Ghostty palette line parsed as scalar")
                elseif key then
                    truthy(not scalars[key], schema .. " duplicate Ghostty key " .. key)
                    scalars[key] = value
                end
                local index, color = line:match("^palette = (%d+)=(#[%x]+)$")
                if index then
                    index = tonumber(index)
                    truthy(not slots[index], schema .. " duplicate Ghostty ANSI " .. index)
                    slots[index] = color
                end
            end

            equal(sorted_keys(scalars), sorted_keys(ghostty_scalar_keys), schema .. " Ghostty scalar keys")
            equal(vim.tbl_count(slots), 16, schema .. " Ghostty ANSI count")
            for index = 0, 15 do
                truthy(slots[index], schema .. " missing Ghostty ANSI " .. index)
            end
            equal(scalars.background, colors.terminal_bg, schema .. " Ghostty background")
            equal(scalars["cursor-color"], colors.accent, schema .. " Ghostty cursor")

            local kitty = {}
            for line in read_all(path("kitty", schema)):gmatch("[^\n]+") do
                if not line:match("^#") then
                    local key, value = line:match("^(%S+)%s+(%S+)$")
                    if key then
                        truthy(not kitty[key], schema .. " duplicate Kitty key " .. key)
                        kitty[key] = value
                    end
                end
            end

            equal(sorted_keys(kitty), sorted_keys(kitty_keys), schema .. " Kitty keys")
            equal(kitty.background, colors.terminal_bg, schema .. " Kitty background")
            equal(kitty.color0, colors.black, schema .. " Kitty ANSI 0")
            equal(kitty.color15, colors.bright_white, schema .. " Kitty ANSI 15")
        end
    end)

    test("Fish fragments replace all pager row colors with semantic roles", function()
        for _, schema in ipairs(palettes.schema_order) do
            local colors = palettes[schema]
            local values = {}
            for line in read_all(path("fish", schema)):gmatch("[^\n]+") do
                if not line:match("^#") then
                    local name, value = line:match("^set %-g ([%w_]+) (.+)$")
                    truthy(name, schema .. " unexpected Fish statement: " .. line)
                    truthy(not values[name], schema .. " duplicate Fish variable")
                    values[name] = value
                end
            end
            equal(vim.tbl_count(values), 31, schema .. " Fish variable count")
            equal(values.fish_color_normal, colors.fg:sub(2), schema .. " ordinary Fish and terminal text match")
            for _, variant in ipairs({ "", "secondary_" }) do
                local prefix = "fish_pager_color_" .. variant
                equal(values[prefix .. "background"], "--background=normal", schema .. " transparent pager")
                equal(values[prefix .. "prefix"], colors.match:sub(2) .. " --underline", schema .. " pager match")
                equal(values[prefix .. "completion"], colors.text:sub(2), schema .. " pager text")
                equal(values[prefix .. "description"], colors.muted:sub(2), schema .. " pager description")
            end
            equal(
                values.fish_pager_color_selected_background,
                "--background=" .. colors.selection_bg:sub(2),
                schema .. " selected background"
            )
            for _, part in ipairs({ "prefix", "completion", "description" }) do
                local style = part == "prefix" and " --underline" or ""
                equal(
                    values["fish_pager_color_selected_" .. part],
                    colors.selection_fg:sub(2) .. style,
                    schema .. " selected ink"
                )
            end
            truthy(contrast(colors.selection_fg, colors.selection_bg) >= 4.5, schema .. " Fish selection contrast")
            truthy(contrast(colors.muted, colors.terminal_bg) >= 4.5, schema .. " Fish description contrast")
            equal(values.fish_color_command, colors.syntax_function:sub(2), schema .. " Fish commands")
            equal(values.fish_color_param, colors.syntax_primary:sub(2), schema .. " Fish parameters")
            equal(values.fish_color_valid_path, "--underline", schema .. " paths retain syntax ink")
        end
    end)

    if vim.fn.executable("fish") == 1 then
        test("Fish startup loads conf.d colors before personal config overrides", function()
            local root = vim.fn.tempname()
            vim.fn.mkdir(root .. "/fish/conf.d", "p")
            local ok, err = pcall(function()
                assert(
                    (vim.uv or vim.loop).fs_symlink(
                        vim.fn.fnamemodify(path("fish", "dusk"), ":p"),
                        root .. "/fish/conf.d/flume.fish"
                    )
                )
                local function read_startup_color()
                    local output = vim.fn.system({
                        "env",
                        "XDG_CONFIG_HOME=" .. root,
                        "fish",
                        "--private",
                        "-c",
                        "printf '%s\\n' $fish_pager_color_description",
                    })
                    equal(vim.v.shell_error, 0, "Fish startup exit")
                    return output
                end
                equal(read_startup_color(), palettes.dusk.muted:sub(2) .. "\n", "conf.d startup colors")
                vim.fn.writefile({ "set -g fish_pager_color_description red" }, root .. "/fish/config.fish")
                equal(read_startup_color(), "red\n", "config.fish overrides conf.d")
            end)
            vim.fn.delete(root, "rf")
            if not ok then
                error(err)
            end
        end)

        test("Fish sources fragments in an isolated session and replaces previous colors", function()
            local config = vim.fn.tempname()
            vim.fn.mkdir(config, "p")
            local ok, err = pcall(function()
                for _, schema in ipairs(palettes.schema_order) do
                    local output = vim.fn.system({
                        "env",
                        "XDG_CONFIG_HOME=" .. config,
                        "fish",
                        "--no-config",
                        "--private",
                        "-c",
                        "set -g fish_pager_color_secondary_description red; "
                            .. "source $argv[1]; or exit 1; "
                            .. "printf '%s\\n' $fish_pager_color_selected_background "
                            .. "$fish_pager_color_selected_description $fish_pager_color_secondary_description; "
                            .. "set --query --global fish_color_command",
                        path("fish", schema),
                    })
                    equal(vim.v.shell_error, 0, schema .. " Fish source")
                    equal(
                        output,
                        "--background="
                            .. palettes[schema].selection_bg:sub(2)
                            .. "\n"
                            .. palettes[schema].selection_fg:sub(2)
                            .. "\n"
                            .. palettes[schema].muted:sub(2)
                            .. "\n",
                        schema .. " native Fish pager variables"
                    )
                end
            end)
            vim.fn.delete(config, "rf")
            if not ok then
                error(err)
            end
        end)
    end

    test("tmux lsd and fzf contracts parse for every schema", function()
        local tmux_keys = keyset({
            "thm_bg",
            "thm_fg",
            "thm_surface",
            "thm_muted",
            "thm_on_accent",
            "thm_black",
            "thm_gray",
            "thm_lgray",
            "thm_accent",
            "thm_red",
            "thm_green",
            "thm_yellow",
            "thm_blue",
            "thm_pink",
            "thm_cyan",
            "thm_orange",
        })
        local lsd_keys = keyset({
            "user",
            "group",
            "permission.read",
            "permission.write",
            "permission.exec",
            "permission.exec-sticky",
            "permission.no-access",
            "permission.octal",
            "permission.acl",
            "permission.context",
            "date.hour-old",
            "date.day-old",
            "date.older",
            "size.none",
            "size.small",
            "size.medium",
            "size.large",
            "inode.valid",
            "inode.invalid",
            "links.valid",
            "links.invalid",
            "tree-edge",
            "git-status.default",
            "git-status.unmodified",
            "git-status.ignored",
            "git-status.new-in-index",
            "git-status.new-in-workdir",
            "git-status.typechange",
            "git-status.deleted",
            "git-status.renamed",
            "git-status.modified",
            "git-status.conflicted",
        })
        local fzf_keys = keyset({
            "fg",
            "bg",
            "hl",
            "fg+",
            "bg+",
            "hl+",
            "info",
            "prompt",
            "pointer",
            "marker",
            "spinner",
            "header",
            "border",
            "gutter",
            "query",
        })

        for _, schema in ipairs(palettes.schema_order) do
            local tmux = {}
            for key, value in read_all(path("tmux", schema)):gmatch('%%hidden ([%w_]+)="(#[%x]+)"') do
                truthy(not tmux[key], schema .. " duplicate Tmux key " .. key)
                tmux[key] = value
            end
            equal(sorted_keys(tmux), sorted_keys(tmux_keys), schema .. " Tmux keys")
            -- Keep legacy meanings while adding semantic UI roles, independent of renderer order.
            local tmux_roles = {
                thm_bg = "bg",
                thm_fg = "fg",
                thm_surface = "surface",
                thm_muted = "muted",
                thm_on_accent = "on_accent",
                thm_black = "black",
                thm_gray = "black",
                thm_lgray = "placeholder",
                thm_accent = "accent",
                thm_red = "red",
                thm_green = "green",
                thm_yellow = "yellow",
                thm_blue = "blue",
                thm_pink = "magenta",
                thm_cyan = "cyan",
                thm_orange = "bright_red",
            }
            for variable, role in pairs(tmux_roles) do
                equal(tmux[variable], palettes[schema][role], schema .. " Tmux " .. variable)
            end

            local lsd, section = {}, nil
            for line in read_all(path("lsd", schema)):gmatch("[^\n]+") do
                line = line:gsub("(#[%x]+)%s+#.*$", "%1"):gsub('"', "")
                local top = line:match("^([%w%-]+):%s*$")
                if top then
                    section = top
                else
                    local key, value = line:match("^([%w%-]+):%s*(#[%x]+)")
                    if key then
                        lsd[key] = value
                        section = nil
                    else
                        key, value = line:match("^  ([%w%-]+):%s*(#[%x]+)")
                        if key then
                            truthy(section, schema .. " LSD nested key without section")
                            lsd[section .. "." .. key] = value
                        end
                    end
                end
            end
            equal(sorted_keys(lsd), sorted_keys(lsd_keys), schema .. " LSD keys")
            truthy(lsd.user ~= lsd.group, schema .. " LSD user/group roles stay distinct")
            truthy(lsd["date.hour-old"] ~= lsd["size.none"], schema .. " LSD date/size roles stay distinct")
            equal(lsd["inode.valid"], palettes[schema].muted, schema .. " LSD inode numbers are readable metadata")
            truthy(lsd["inode.valid"] ~= lsd["links.valid"], schema .. " LSD inode/link roles stay distinct")
            for key, value in pairs(lsd) do
                truthy(value:match("^#[%x]+$") ~= nil, schema .. " LSD " .. key .. " is not a hex color")
            end

            local fzf_options = read_all(path("fzf", schema))
            truthy(fzf_options:match("^%-%-no%-bold %-%-color="), schema .. " fzf prefix")
            local fzf_colors = {}
            for key, value in fzf_options:gmatch("([%w+]+):(#[%x]+)") do
                fzf_colors[key] = value
            end

            equal(sorted_keys(fzf_colors), sorted_keys(fzf_keys), schema .. " fzf keys")
            equal(fzf_colors.bg, palettes[schema].bg, schema .. " fzf background")
            equal(fzf_colors.prompt, palettes[schema].accent, schema .. " fzf prompt")
        end
    end)

    test("Pi and OpenCode JSON aliases resolve for every schema", function()
        local pi_top = keyset({ "$schema", "name", "vars", "colors", "export" })
        local opencode_top = keyset({ "$schema", "defs", "theme" })
        for _, schema in ipairs(palettes.schema_order) do
            local colors = palettes[schema]
            local pi = vim.json.decode(read_all(path("pi", schema)))
            equal(sorted_keys(pi), sorted_keys(pi_top), schema .. " Pi top-level keys")
            equal(pi.name, palettes.schemas[schema].integration_name, schema .. " Pi theme name")
            for key, alias in pairs(pi.colors) do
                truthy(pi.vars[alias], schema .. " Pi colors." .. key .. " has unknown alias " .. tostring(alias))
            end
            for key, alias in pairs(pi.export) do
                truthy(pi.vars[alias], schema .. " Pi export." .. key .. " has unknown alias " .. tostring(alias))
            end
            equal(pi.vars.bg, colors.bg, schema .. " Pi background")
            equal(pi.vars.diffAdd, colors.diff_add, schema .. " Pi added color")
            equal(pi.colors.syntaxVariable, "fg", schema .. " Pi neutral variables")
            equal(pi.colors.selectedBg, "elementActive", schema .. " Pi current row follows other pickers")
            equal(pi.colors.toolPendingBg, "surfaceAlt", schema .. " Pi neutral pending panel")
            equal(pi.colors.toolSuccessBg, "surface", schema .. " Pi neutral successful panel")
            equal(pi.vars[pi.colors.toolSuccessBg], colors.surface, schema .. " Pi success surface")
            equal(pi.colors.toolErrorBg, "diffDeleteBg", schema .. " Pi distinct error panel")
            for field, role in pairs({
                warning = "warning",
                borderAccent = "border_focused",
                syntaxOperator = "syntax_punctuation",
                mdCodeBlockBorder = "muted",
            }) do
                equal(pi.vars[pi.colors[field]], colors[role], schema .. " Pi " .. field)
            end

            local opencode = vim.json.decode(read_all(path("opencode", schema)))
            equal(sorted_keys(opencode), sorted_keys(opencode_top), schema .. " OpenCode top-level keys")
            for key, alias in pairs(opencode.theme) do
                truthy(
                    opencode.defs[alias],
                    schema .. " OpenCode theme." .. key .. " has unknown alias " .. tostring(alias)
                )
            end
            equal(opencode.defs.bg, colors.bg, schema .. " OpenCode background")
            equal(opencode.theme.syntaxVariable, "syntax_primary", schema .. " OpenCode neutral variables")
            for field, role in pairs({
                error = "error",
                warning = "warning",
                success = "success",
                info = "info",
                diffAdded = "diff_add",
                diffRemoved = "diff_delete",
                diffHighlightAdded = "bright_green",
                diffHighlightRemoved = "bright_red",
            }) do
                equal(opencode.defs[opencode.theme[field]], colors[role], schema .. " OpenCode " .. field)
            end
        end
    end)

    test("Lazygit and Delta contracts parse for every schema", function()
        local lazygit_keys = keyset({
            "activeBorderColor",
            "inactiveBorderColor",
            "searchingActiveBorderColor",
            "optionsTextColor",
            "selectedLineFgColor",
            "selectedLineBgColor",
            "inactiveViewSelectedLineBgColor",
            "cherryPickedCommitBgColor",
            "cherryPickedCommitFgColor",
            "markedBaseCommitBgColor",
            "markedBaseCommitFgColor",
            "unstagedChangesColor",
            "defaultFgColor",
        })
        local delta_keys = keyset({
            "delta.light",
            "delta.features",
            "delta.syntax-theme",
            "delta.flume.minus-style",
            "delta.flume.minus-emph-style",
            "delta.flume.plus-style",
            "delta.flume.plus-emph-style",
            "delta.flume.line-numbers",
            "delta.flume.line-numbers-minus-style",
            "delta.flume.line-numbers-plus-style",
            "delta.flume.line-numbers-left-style",
            "delta.flume.line-numbers-right-style",
            "delta.flume.line-numbers-zero-style",
            "delta.flume.commit-decoration-style",
            "delta.flume.file-style",
            "delta.flume.file-decoration-style",
            "delta.flume.hunk-header-style",
            "delta.flume.hunk-header-decoration-style",
        })

        for _, schema in ipairs(palettes.schema_order) do
            local colors = palettes[schema]
            local lazygit_content = read_all(path("lazygit", schema))
            equal(lazygit_content:find("customIcons:", 1, true), nil, "Lazygit keeps its configured glyphs")
            local lazygit = {}
            for key in lazygit_content:gmatch("\n    ([%w]+Color):") do
                lazygit[key] = true
            end
            equal(sorted_keys(lazygit), sorted_keys(lazygit_keys), schema .. " Lazygit theme keys")
            truthy(
                lazygit_content:find('selectedLineFgColor: ["default"]', 1, true),
                schema .. " Lazygit active row must retain filename and status inks"
            )
            truthy(
                lazygit_content:find('selectedLineBgColor: ["' .. colors.element_active .. '"]', 1, true),
                schema .. " Lazygit active row must use its quiet control surface"
            )
            truthy(lazygit_content:find("\ngit:\n  diffRenderers:\n", 1, true), "Lazygit diff renderer array")
            truthy(lazygit_content:find("\n      command: 'delta ", 1, true), "Lazygit Delta command")
            for _, legacy in ipairs({
                "\n  authorColors:",
                "\n  branchColorPatterns:",
                "\n  pagers:",
                "\n  paging:",
                "\n      pager:",
            }) do
                truthy(not lazygit_content:find(legacy, 1, true), "Lazygit must not migrate " .. legacy)
            end
            local gui = assert(lazygit_content:match("\ngui:\n(.-)\ngit:\n"), "Lazygit gui section")
            truthy(
                gui:find('\n    authorColors:\n      "*": "' .. colors.syntax_primary .. '"', 1, true),
                schema .. " Lazygit gui.theme.authorColors mapping"
            )
            truthy(
                gui:find('\n    branchColorPatterns:\n      ".*": "' .. colors.accent .. '"', 1, true),
                schema .. " Lazygit gui.theme.branchColorPatterns mapping"
            )
            truthy(
                lazygit_content:find('inactiveBorderColor: ["' .. colors.muted .. '"]', 1, true),
                schema .. " Lazygit inactive headings"
            )
            for _, side in ipairs({ "left", "right", "zero" }) do
                truthy(
                    lazygit_content:find("--line-numbers-" .. side .. "-style=" .. colors.muted, 1, true),
                    schema .. " Lazygit pager ordinary numbers"
                )
            end
            for _, mapping in ipairs({
                '--minus-style="syntax ' .. colors.diff_delete_bg .. '"',
                '--minus-emph-style="syntax ul ' .. colors.diff_delete_emphasis .. '"',
                '--plus-style="syntax ' .. colors.diff_add_bg .. '"',
                '--plus-emph-style="syntax ul ' .. colors.diff_add_emphasis .. '"',
            }) do
                truthy(lazygit_content:find(mapping, 1, true), schema .. " Lazygit pager missing " .. mapping)
            end

            local delta_path = path("delta", schema)
            local command = { "git", "config", "--file", delta_path, "--name-only", "--get-regexp", "^delta" }
            local output = vim.fn.systemlist(command)
            equal(vim.v.shell_error, 0, schema .. " Delta git-config parse")
            local parsed_delta = {}
            for _, key in ipairs(output) do
                parsed_delta[key] = true
            end
            equal(sorted_keys(parsed_delta), sorted_keys(delta_keys), schema .. " Delta keys")

            local delta_content = read_all(delta_path)
            for _, mapping in ipairs({
                'minus-style = syntax "' .. colors.diff_delete_bg .. '"',
                'minus-emph-style = syntax ul "' .. colors.diff_delete_emphasis .. '"',
                'plus-style = syntax "' .. colors.diff_add_bg .. '"',
                'plus-emph-style = syntax ul "' .. colors.diff_add_emphasis .. '"',
                'line-numbers-minus-style = "' .. colors.diff_delete .. '"',
                'line-numbers-plus-style = "' .. colors.diff_add .. '"',
                'line-numbers-left-style = "' .. colors.muted .. '"',
                'line-numbers-right-style = "' .. colors.muted .. '"',
                'line-numbers-zero-style = "' .. colors.muted .. '"',
            }) do
                truthy(delta_content:find(mapping, 1, true), schema .. " Delta missing " .. mapping)
            end

            local light =
                vim.fn.system({ "git", "config", "--file", delta_path, "--get", "delta.light" }):gsub("%s+$", "")
            equal(vim.v.shell_error, 0, schema .. " Delta light parse")
            equal(
                light,
                palettes.schemas[schema].appearance == "light" and "true" or "false",
                schema .. " Delta light mode"
            )
        end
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

    test("generated palette manifest matches canonical Lua palette", function()
        equal(read_all("docs/palette-manifest.md"), require("flume.manifest").render(), "palette manifest drift")
    end)
end

return M
