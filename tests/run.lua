local failures = {}
local passed = 0

local function test(name, fn)
    local ok, err = xpcall(fn, debug.traceback)
    if ok then
        passed = passed + 1
        print("ok - " .. name)
    else
        failures[#failures + 1] = { name = name, err = err }
        print("not ok - " .. name)
    end
end

local function equal(actual, expected, message)
    if actual ~= expected then
        error(
            (message or "values differ") .. ": expected " .. vim.inspect(expected) .. ", got " .. vim.inspect(actual),
            2
        )
    end
end

local function truthy(value, message)
    if not value then
        error(message or "expected a truthy value", 2)
    end
end

local function color_number(hex)
    return tonumber(hex:sub(2), 16)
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

-- Never mutate the user's active themes or checkout while testing activation.
local repository = vim.fn.getcwd()
local fixture = vim.fn.tempname()
vim.fn.mkdir(fixture, "p")
fixture = assert((vim.uv or vim.loop).fs_realpath(fixture))
local copy = { "cp", "-R" }
for _, name in ipairs({
    "lua",
    "colors",
    "extras",
    "examples",
    "tests",
    "scripts",
    "docs",
    "doc",
    "README.md",
}) do
    copy[#copy + 1] = repository .. "/" .. name
end
copy[#copy + 1] = fixture
vim.fn.system(copy)
assert(vim.v.shell_error == 0, "could not copy test fixture")
local fixture_uv = vim.uv or vim.loop
fixture_uv.fs_unlink(fixture .. "/extras/current")
vim.cmd("cd " .. vim.fn.fnameescape(fixture))
vim.env.FLUME_DATA_DIR = fixture .. "/extras"
vim.opt.termguicolors = true
vim.opt.runtimepath:prepend(fixture)

local palettes = require("flume.palette")
local palette = palettes.dusk
local schema_names = palettes.schema_order

local required_roles = {
    "bg",
    "fg",
    "text",
    "on_accent",
    "error",
    "warning",
    "success",
    "info",
    "match",
    "diff_add",
    "diff_change",
    "diff_delete",
    "syntax_primary",
    "syntax_comment",
    "syntax_function",
    "syntax_keyword",
    "syntax_namespace",
    "syntax_string",
    "syntax_type",
}

test("palette has valid explicit colors", function()
    for key, value in pairs(palette) do
        truthy(type(value) == "string" and value:match("^#%x%x%x%x%x%x$"), key .. " is not #RRGGBB")
    end
    for _, key in ipairs(required_roles) do
        truthy(palette[key], "missing required palette role " .. key)
    end
end)

test("schemas have identical valid palette contracts", function()
    for _, schema in ipairs(schema_names) do
        local colors = palettes[schema]
        for key in pairs(palette) do
            truthy(colors[key], schema .. " palette is missing " .. key)
        end
        for key, value in pairs(colors) do
            truthy(palette[key], "Dusk palette is missing " .. key)
            truthy(
                type(value) == "string" and value:match("^#%x%x%x%x%x%x$"),
                schema .. " " .. key .. " is not #RRGGBB"
            )
        end
    end
end)

test("file icon families retain their hues and contrast in every schema", function()
    local hue_ranges = {
        red = { 340, 365 },
        copper = { 10, 22 },
        orange = { 15, 35 },
        yellow = { 35, 75 },
        green = { 75, 165 },
        cyan = { 165, 200 },
        blue = { 200, 255 },
        purple = { 255, 290 },
        pink = { 290, 340 },
    }
    for _, schema in ipairs(schema_names) do
        local colors = palettes[schema]
        local hues = {}
        for _, family in ipairs({
            "neutral",
            "red",
            "copper",
            "orange",
            "yellow",
            "green",
            "cyan",
            "blue",
            "purple",
            "pink",
        }) do
            local role = "icon_" .. family
            local color = assert(colors[role], "missing " .. role)
            for _, surface in ipairs({ "bg", "active_line", "surface", "surface_alt", "element_active" }) do
                truthy(contrast(color, colors[surface]) >= 3, schema .. " " .. role .. " on " .. surface)
            end
            if family ~= "neutral" then
                local red = tonumber(color:sub(2, 3), 16)
                local green = tonumber(color:sub(4, 5), 16)
                local blue = tonumber(color:sub(6, 7), 16)
                local high, low = math.max(red, green, blue), math.min(red, green, blue)
                local delta = high - low
                truthy(delta / high >= 0.1, schema .. " " .. role .. " lost its chromatic identity")
                local hue
                if high == red then
                    hue = ((green - blue) / delta) % 6
                elseif high == green then
                    hue = (blue - red) / delta + 2
                else
                    hue = (red - green) / delta + 4
                end
                hue = hue * 60
                if family == "red" and hue < 15 then
                    hue = hue + 360
                end
                hues[family] = hue
                local range = hue_ranges[family]
                truthy(hue >= range[1] and hue <= range[2], schema .. " " .. role .. " left its hue family")
            end
        end
        -- Copper stays redder and darker than orange, not just a second name for it.
        truthy(hues.orange - hues.copper >= 8, schema .. " copper and orange hues have converged")
        truthy(luminance(colors.icon_copper) < luminance(colors.icon_orange), schema .. " copper must be darker")
        truthy(
            contrast(colors.icon_copper, colors.icon_orange) >= 1.35,
            schema .. " copper and orange tones have converged"
        )
        truthy(hues.yellow - hues.orange >= 10, schema .. " gold and orange icons have converged")
        truthy(hues.blue - hues.cyan >= 10, schema .. " blue and cyan icons have converged")
    end
end)

test("primary and filled text meet contrast contracts", function()
    local ansi_roles = {
        "black",
        "red",
        "green",
        "yellow",
        "blue",
        "magenta",
        "cyan",
        "white",
        "bright_black",
        "bright_red",
        "bright_green",
        "bright_yellow",
        "bright_blue",
        "bright_magenta",
        "bright_cyan",
        "bright_white",
    }
    local light_foreground_roles = {
        "error",
        "warning",
        "success",
        "info",
        "match",
        "diff_add",
        "diff_change",
        "diff_delete",
        "syntax_attribute",
        "syntax_boolean",
        "syntax_comment",
        "syntax_doc_comment",
        "syntax_constant",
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
    }
    for _, schema in ipairs(schema_names) do
        local colors = palettes[schema]
        truthy(contrast(colors.syntax_primary, colors.bg) >= 4.5, schema .. " Normal text contrast is below 4.5:1")
        truthy(contrast(colors.on_accent, colors.accent) >= 4.5, schema .. " accent text contrast is below 4.5:1")
        truthy(contrast(colors.on_accent, colors.match) >= 4.5, schema .. " match text contrast is below 4.5:1")
        truthy(contrast(colors.border_focused, colors.bg) >= 3, schema .. " focused boundary contrast is below 3:1")
        if palettes.schemas[schema].appearance == "light" then
            for _, role in ipairs(light_foreground_roles) do
                truthy(contrast(colors[role], colors.bg) >= 4.5, schema .. " " .. role .. " is below 4.5:1")
            end
            for _, role in ipairs(ansi_roles) do
                truthy(
                    contrast(colors[role], colors.terminal_bg) >= 4.5,
                    schema .. " ANSI " .. role .. " is below 4.5:1"
                )
            end
        end
    end
end)

test("syntax text stays readable on retained-foreground surfaces", function()
    local surfaces = {
        "bg",
        "active_line",
        "surface",
        "surface_alt",
        "element_active",
        "diff_add_bg",
        "diff_change_bg",
        "diff_delete_bg",
        "diff_text_bg",
    }
    for _, schema in ipairs(schema_names) do
        local colors = palettes[schema]
        for role, foreground in pairs(colors) do
            if role:match("^syntax_") then
                for _, surface in ipairs(surfaces) do
                    local ratio = contrast(foreground, colors[surface])
                    truthy(ratio >= 4.5, string.format("%s %s on %s: %.2f:1", schema, role, surface, ratio))
                end
            end
        end
        truthy(colors.diff_text_bg ~= colors.diff_change_bg, schema .. " changed words need a distinct surface")
        truthy(colors.diff_text_bg ~= colors.dim_blue, schema .. " changed words must not use an ANSI ink")
    end
end)

test("configured state groups use readable semantic pairs", function()
    local flume = require("flume")
    local pairs = {
        { "Normal", "Normal" },
        { "Normal", "DiffText" },
        { "Normal", "DiffDelete" },
        { "Comment", "CursorLine" },
        { "Visual", "Visual" },
        { "@comment.documentation", "DiffText" },
        { "@property", "DiffText" },
        { "@module", "DiffText" },
        { "Pmenu", "Pmenu" },
        { "PmenuSel", "PmenuSel" },
        { "StatusLine", "StatusLine" },
        { "StatusLineNC", "StatusLineNC" },
        { "Folded", "Folded" },
        { "MatchParen", "MatchParen" },
        { "WildMenu", "WildMenu" },
        { "TabLine", "TabLine" },
        { "TabLineSel", "TabLineSel" },
        { "LineNr", "LineNr" },
        { "CursorLineNr", "CursorLineNr" },
        { "GitSignsStagedAddNr", "GitSignsStagedAddNr" },
        { "GitSignsStagedChangeNr", "GitSignsStagedChangeNr" },
        { "GitSignsStagedDeleteNr", "GitSignsStagedDeleteNr" },
        { "LspInlayHint", "Normal" },
        { "LspInlayHint", "CursorLine" },
        { "LspInlayHint", "DiffText" },
        { "LspCodeLens", "Normal" },
        { "Search", "Search" },
        { "IncSearch", "IncSearch" },
        { "CurSearch", "CurSearch" },
        { "Search", "DiffText" },
        { "CurSearch", "DiffText" },
        { "DiagnosticVirtualTextError", "DiagnosticVirtualTextError" },
        { "DiagnosticVirtualTextWarn", "DiagnosticVirtualTextWarn" },
        { "DiagnosticVirtualTextInfo", "DiagnosticVirtualTextInfo" },
        { "DiagnosticVirtualTextHint", "DiagnosticVirtualTextHint" },
    }
    for _, schema in ipairs(schema_names) do
        flume.setup({ schema = schema, watch_sync = false })
        equal(
            vim.api.nvim_get_hl(0, { name = "DiffText", link = false }).bg,
            color_number(palettes[schema].diff_text_bg),
            schema .. " DiffText surface"
        )
        equal(
            vim.api.nvim_get_hl(0, { name = "DiffText", link = false }).fg,
            nil,
            schema .. " DiffText retains syntax foregrounds"
        )
        for _, pair in ipairs(pairs) do
            local foreground = vim.api.nvim_get_hl(0, { name = pair[1], link = false }).fg
            local background = vim.api.nvim_get_hl(0, { name = pair[2], link = false }).bg
            local ratio = contrast(string.format("#%06x", foreground), string.format("#%06x", background))
            truthy(ratio >= 4.5, string.format("%s %s on %s: %.2f:1", schema, pair[1], pair[2], ratio))
        end
    end
end)

test("selection is visible without brightening retained syntax", function()
    for _, schema in ipairs(schema_names) do
        local colors = palettes[schema]
        for _, surface in ipairs({ "bg", "active_line", "surface", "surface_alt" }) do
            truthy(
                contrast(colors.selection_bg, colors[surface]) >= 3,
                schema .. " selection must stand apart from " .. surface
            )
            truthy(
                contrast(colors.muted, colors[surface]) >= 4.5,
                schema .. " secondary content must be readable on " .. surface
            )
        end
        truthy(contrast(colors.selection_fg, colors.selection_bg) >= 4.5, schema .. " selected text must be readable")
        require("flume").setup({ schema = schema, watch_sync = false })
        local deprecated = vim.api.nvim_get_hl(0, { name = "CmpItemAbbrDeprecated", link = false })
        equal(deprecated.strikethrough, true, schema .. " deprecated completion indicator")
        equal(deprecated.fg, nil, schema .. " deprecated items inherit the menu or selected ink")
        equal(deprecated.bg, nil, schema .. " deprecated items inherit the row background")

        local thumb = vim.api.nvim_get_hl(0, { name = "PmenuThumb", link = false })
        local track = vim.api.nvim_get_hl(0, { name = "PmenuSbar", link = false })
        truthy(
            contrast(string.format("#%06x", thumb.bg), string.format("#%06x", track.bg)) >= 3,
            schema .. " completion scrollbar position must remain visible"
        )
        for _, group in ipairs({ "Visual", "PmenuSel", "WildMenu" }) do
            local actual = vim.api.nvim_get_hl(0, { name = group, link = false })
            equal(actual.fg, color_number(colors.selection_fg), schema .. " " .. group .. " foreground")
            equal(actual.bg, color_number(colors.selection_bg), schema .. " " .. group .. " background")
        end
        for _, group in ipairs({
            "OilHidden",
            "NeoTreeGitIgnored",
            "NeoTreeMessage",
            "NvimTreeGitIgnored",
            "FoldColumn",
        }) do
            equal(
                vim.api.nvim_get_hl(0, { name = group, link = false }).fg,
                color_number(colors.muted),
                schema .. " " .. group .. " is content, not decoration"
            )
        end
        local message = vim.api.nvim_get_hl(0, { name = "NeoTreeMessage", link = false })
        local sidebar = vim.api.nvim_get_hl(0, { name = "NeoTreeNormal", link = false })
        equal(message.italic, true, "Neo-tree hidden-count message retains italic styling")
        truthy(
            contrast(string.format("#%06x", message.fg), string.format("#%06x", sidebar.bg)) >= 4.5,
            schema .. " Neo-tree count is readable on its sidebar"
        )
        equal(
            vim.api.nvim_get_hl(0, { name = "NeoTreeIndentMarker", link = false }).fg,
            color_number(colors.indent_guide),
            "Neo-tree decorative guides retain their ink"
        )
        for _, app in ipairs({ "ghostty", "kitty" }) do
            local path = "extras/" .. app .. "/flume-" .. schema .. (app == "kitty" and ".conf" or "")
            local export = table.concat(vim.fn.readfile(path), "\n")
            local separator = app == "kitty" and "_" or "%-"
            equal(
                export:match("\nselection" .. separator .. "foreground%s*=?%s*(#[%x]+)"),
                colors.selection_fg,
                schema .. " " .. app .. " selected ink"
            )
            equal(
                export:match("\nselection" .. separator .. "background%s*=?%s*(#[%x]+)"),
                colors.selection_bg,
                schema .. " " .. app .. " selection fill"
            )
        end
    end
end)

test("Markdown technical text stays upright while prose retains italics", function()
    for _, schema in ipairs(schema_names) do
        require("flume").setup({ schema = schema, watch_sync = false })
        for _, group in ipairs({ "@markup.link", "@markup.link.url", "@markup.raw", "@string.special.path" }) do
            local actual = vim.api.nvim_get_hl(0, { name = group, link = false })
            truthy(not actual.italic, schema .. " " .. group .. " must stay upright")
        end
        truthy(
            vim.api.nvim_get_hl(0, { name = "@markup.link.url", link = false }).underline,
            schema .. " URLs retain their underline"
        )
        for _, group in ipairs({ "@markup.italic", "@markup.quote" }) do
            truthy(
                vim.api.nvim_get_hl(0, { name = group, link = false }).italic,
                schema .. " " .. group .. " retains prose italics"
            )
        end
    end
end)

test("macro, import, directive and escape providers agree", function()
    for _, schema in ipairs(schema_names) do
        require("flume").setup({
            schema = schema,
            watch_sync = false,
            styles = { functions = { italic = true }, keywords = { italic = true } },
        })
        for _, groups in ipairs({
            { "Macro", "@function.macro", "@lsp.type.macro", "@flume.macro.rust" },
            { "Keyword", "Include", "@keyword", "@keyword.import" },
            { "PreProc", "Define", "PreCondit", "@keyword.directive", "@keyword.directive.define" },
            { "SpecialChar", "@string.escape" },
        }) do
            local expected = vim.api.nvim_get_hl(0, { name = groups[1], link = false })
            for _, group in ipairs(groups) do
                local actual = vim.api.nvim_get_hl(0, { name = group, link = false })
                equal(actual.fg, expected.fg, schema .. " " .. group)
                equal(actual.italic, expected.italic, schema .. " " .. group .. " style")
            end
        end
    end
end)

test("Rust macro capture honors qualified overrides and clears with another colorscheme", function()
    require("flume").setup({
        schema = "dusk",
        watch_sync = false,
        highlights = { ["@function.macro.rust"] = { fg = "#abcdef", bold = true } },
    })
    local macro = vim.api.nvim_get_hl(0, { name = "@flume.macro.rust", link = false })
    equal(macro.fg, 0xabcdef, "Rust macro override foreground")
    equal(macro.bold, true, "Rust macro override style")
    vim.cmd.colorscheme("default")
    equal(next(vim.api.nvim_get_hl(0, { name = "@flume.macro.rust", link = false })), nil)
end)

test("stable schema registry and light foundations are preserved", function()
    equal(table.concat(schema_names, ","), "dusk,opal,mira,mesa")
    equal(palettes.opal.bg, "#f4f2f7")
    equal(palettes.opal.surface, "#eeebf5")
    truthy(luminance(palettes.mesa.bg) < luminance(palettes.opal.bg), "Mesa paper stays darker than Opal")
    for _, schema in ipairs({ "opal", "mesa" }) do
        local colors = palettes[schema]
        truthy(luminance(colors.bg) > luminance(colors.surface), schema .. " surface must recede from the canvas")
        truthy(luminance(colors.surface) > luminance(colors.surface_alt), schema .. " alternate surface keeps depth")
        equal(colors.element_active, colors.surface_alt, schema .. " active controls use the strong surface")
    end
end)

test("comments remain subordinate and shared syntax accents stay related", function()
    for _, schema in ipairs(schema_names) do
        local colors = palettes[schema]
        equal(colors.fg, colors.syntax_primary, schema .. " terminal and editor share ordinary reading ink")
        local primary = contrast(colors.syntax_primary, colors.bg)
        equal(colors.syntax_doc_comment, colors.syntax_comment, schema .. " comment roles share quiet prose ink")
        for _, role in ipairs({ "syntax_comment", "syntax_doc_comment" }) do
            truthy(contrast(colors[role], colors.bg) < primary, schema .. " " .. role .. " must recede from code")
        end
        for _, role in ipairs({ "syntax_attribute", "syntax_special" }) do
            equal(colors[role], colors.syntax_function, schema .. " " .. role .. " shares the function accent")
        end
    end
end)

test("namespaces have distinct ink in imports and qualified calls", function()
    for _, schema in ipairs(schema_names) do
        local colors = palettes[schema]
        local namespace = colors.syntax_namespace
        for _, role in ipairs({ "syntax_keyword", "syntax_primary", "syntax_type", "syntax_function", "syntax_string" }) do
            truthy(namespace ~= colors[role], schema .. " namespaces differ from " .. role)
        end

        -- In error: io::Error, the field and module share a hue family. Keep a lightness cue too.
        truthy(contrast(namespace, colors.syntax_property) >= 1.2, schema .. " namespaces blend into fields")
    end
end)

test("named constants stay neutral while literals and tags retain their accents", function()
    for _, schema in ipairs(schema_names) do
        local colors = palettes[schema]
        equal(colors.syntax_constant, colors.syntax_primary, schema .. " constants share identifier ink")
        truthy(colors.syntax_constant ~= colors.syntax_function, schema .. " constants differ from calls")
        truthy(colors.syntax_constant ~= colors.syntax_boolean, schema .. " literals remain accented")

        require("flume").setup({ schema = schema, watch_sync = false })
        for _, group in ipairs({ "Constant", "@constant", "@constant.macro", "@lsp.type.enumMember" }) do
            local actual = vim.api.nvim_get_hl(0, { name = group, link = false })
            equal(actual.fg, color_number(colors.syntax_primary), schema .. " " .. group .. " stays neutral")
        end
        for _, group in ipairs({ "Number", "Float", "Boolean", "@number", "@boolean", "@constant.builtin" }) do
            local actual = vim.api.nvim_get_hl(0, { name = group, link = false })
            equal(actual.fg, color_number(colors.syntax_boolean), schema .. " " .. group .. " retains literal ink")
        end
        for _, group in ipairs({ "Tag", "@tag", "@string.special.symbol" }) do
            local actual = vim.api.nvim_get_hl(0, { name = group, link = false })
            equal(actual.fg, color_number(colors.syntax_special), schema .. " " .. group .. " retains its accent")
        end
    end
end)

test("Dusk balances warm syntax without dimming state or terminal inks", function()
    local dusk = palettes.dusk

    equal(dusk.syntax_primary, "#c1bdd0", "Dusk soft lavender reading ink")
    equal(dusk.bg, "#232136", "Dusk retains its violet canvas")
    equal(dusk.syntax_type, "#cfb584", "Dusk muted amber types")
    equal(dusk.syntax_property, "#cc8796", "Dusk clearer rose-red fields")
    equal(dusk.syntax_namespace, "#cba1b8", "Dusk dusty rose namespaces")
    equal(dusk.syntax_boolean, "#d1a393", "Dusk softened coral literals")
    equal(dusk.syntax_punctuation_special, "#b79a95", "Dusk quiet warm punctuation")
    equal(dusk.syntax_function, "#73afd4", "Dusk blue calls stand out beside repeated fields")
    equal(dusk.syntax_keyword, "#b391d6", "Dusk retains lavender keywords")
    equal(dusk.syntax_string, "#a4b78a", "Dusk retains sage strings")
    equal(dusk.warning, "#dfb86b", "Dusk warning amber stays strong")
    equal(dusk.error, "#f08692", "Dusk error rose stays strong")
    equal(dusk.yellow, "#dfb86b", "Dusk ANSI amber is unchanged")
    equal(dusk.red, "#ee7583", "Dusk ANSI red is unchanged")
    truthy(dusk.syntax_type ~= dusk.warning, "Dusk types must not inherit warning amber")
end)

test("Opal keeps porcelain syntax distinct from warning and success states", function()
    local opal = palettes.opal

    equal(opal.bg, "#f4f2f7", "Opal retains its cool paper canvas")
    equal(opal.surface, "#eeebf5", "Opal quiet statusline separates from the canvas")
    equal(opal.surface_alt, "#ede8f5", "Opal active rows use cool lilac")
    equal(opal.syntax_type, "#925c30", "Opal apricot types stand out beside berry fields")
    equal(opal.syntax_keyword, "#784d96", "Opal retains vivid violet keywords beside warm types")
    truthy(opal.syntax_type ~= opal.syntax_keyword, "Opal types must not merge with keywords")
    truthy(opal.syntax_type ~= opal.syntax_function, "Opal types must not merge with calls")
    truthy(luminance(opal.bg) > luminance(opal.surface), "Opal raised surfaces stay below the canvas")
    truthy(luminance(opal.surface) > luminance(opal.surface_alt), "Opal raised layers retain their order")
    equal(opal.active_line, opal.element_active, "Opal cursor line matches the active list row")
    equal(opal.element_hover, opal.surface, "Opal hover follows its raised surface")
    equal(opal.element_active, opal.surface_alt, "Opal active rows retain the alternate surface")
    equal(opal.syntax_property, "#96476f", "Opal retains colorful berry fields beside the warm type family")
    equal(opal.syntax_namespace, "#703f60", "Opal deep rose namespaces")
    equal(opal.syntax_boolean, "#8c4731", "Opal deeper copper literals")
    equal(opal.syntax_punctuation_special, opal.syntax_boolean, "Opal copper special punctuation")
    equal(opal.syntax_string, "#2d6a60", "Opal sea-glass strings")
    equal(opal.syntax_primary, "#534f59", "Opal retains neutral identifiers")
    equal(opal.syntax_comment, "#636875", "Opal uses a lighter slate for comments")
    equal(opal.syntax_function, "#23638a", "Opal clear blue calls balance berry and violet syntax")
    equal(opal.warn_bg, "#f3e3a6", "Opal warning surfaces keep the brighter yellow")
    equal(opal.warning, "#7e5500", "Opal warnings retain their amber ink")
    equal(opal.success, "#246b23", "Opal success retains its green ink")
    truthy(opal.syntax_type ~= opal.warning, "Opal types must not inherit warning gold")
    truthy(opal.syntax_string ~= opal.success, "Opal strings must not inherit success green")
end)

test("Mira and Mesa preserve their editor-first design anchors", function()
    local mira = palettes.mira
    local mesa = palettes.mesa

    equal(mira.bg, "#292938", "Mira lifted blue-violet foundation")
    equal(mira.surface, "#2e3040", "Mira raised surface follows its blue-violet canvas")
    equal(mira.surface_alt, "#343345", "Mira active surfaces stay quiet beside syntax")
    equal(mira.indent_guide, "#353847", "Mira decorative indent guides stay behind code")
    equal(mira.active_line, mira.surface, "Mira cursor line follows its raised surface")
    equal(mira.element_active, mira.surface_alt, "Mira active rows follow the alternate surface")
    equal(mira.fg, "#c5c6c9", "Mira low-chroma foreground avoids a blue cast and the earlier brighter ink")
    equal(mira.syntax_primary, mira.fg, "Mira identifiers follow the neutral foreground")
    equal(mira.text, "#d5d7df", "Mira UI text follows the softer foreground hierarchy")
    equal(mira.white, "#cac7d3", "Mira retains its independent ANSI white ink")
    equal(mira.bright_white, "#d8d4e0", "Mira retains its independent bright ANSI white ink")
    equal(mira.active_line_number, mira.text, "Mira current line number follows UI text")
    equal(mira.syntax_comment, "#9fa3b0", "Mira subordinate neutral comments retain diff contrast")
    equal(mira.syntax_function, "#86b1dc", "Mira sky-blue calls separate from mint strings")
    equal(mira.syntax_type, "#c9b385", "Mira matte honey types")
    equal(mira.syntax_keyword, "#b39ed3", "Mira lavender keywords")
    equal(mira.syntax_boolean, "#d39d85", "Mira peach literals")
    equal(mira.syntax_punctuation_special, mira.syntax_boolean, "Mira special punctuation follows peach literals")
    equal(mira.syntax_property, "#cc96a1", "Mira rose-red properties")
    equal(mira.syntax_namespace, "#d2acc1", "Mira soft rose namespaces")
    equal(mira.syntax_string, "#8dbaa3", "Mira mint strings stay distinct from success messages")
    equal(mira.selection_bg, "#868091", "Mira soft neutral selection surface")
    equal(mira.hint, "#95bbc9", "Mira hints use the sky-teal accent")
    equal(mira.info, mira.hint, "Mira informational states share the teal family")
    equal(mira.warning, "#e3bf70", "Mira warnings use gold")
    equal(mira.error, "#ec929b", "Mira coral-red errors stay distinct from rose syntax")
    equal(mira.diff_delete, mira.error, "Mira deletions follow the error family")
    equal(mira.red, "#e29aa4", "Mira terminal red follows the clearer pastel family")
    equal(mira.bright_red, "#f0afb6", "Mira bright red stays pastel")
    equal(mira.dim_red, "#bc818a", "Mira staged deletions retain readable rose-red numbers")
    truthy(mira.syntax_property ~= mira.syntax_boolean, "Mira fields must remain distinct from peach literals")
    -- Delta retains ANSI syntax inks on its added and emphasized deleted surfaces.
    truthy(contrast(mira.red, mira.diff_add_bg) >= 4.5, "Mira ANSI red on Delta additions")
    truthy(contrast(mira.white, mira.diff_delete_emphasis) >= 4.5, "Mira ANSI white on Delta deletions")
    equal(mesa.bg, "#e8e9eb", "Mesa mineral-gray paper stays distinct from Opal's lilac")
    equal(mesa.surface, "#e1e3e6", "Mesa raised surface follows its cool paper")
    equal(mesa.surface_alt, "#dde0e4", "Mesa active rows keep the stronger gray surface")
    equal(mesa.element_hover, mesa.surface, "Mesa hover follows its cool raised surface")
    equal(mesa.element_active, mesa.surface_alt, "Mesa active rows follow the stronger cool surface")
    equal(mesa.active_line, mesa.surface, "Mesa cursor line follows its raised surface")
    equal(mesa.selection_bg, "#766878", "Mesa retains its independent selection surface")
    equal(mesa.syntax_primary, "#535051", "Mesa retains its restrained neutral ink")
    equal(mesa.syntax_comment, "#60636c", "Mesa comments recede from ordinary code")
    truthy(luminance(mesa.diff_text_bg) > luminance(mesa.diff_change_bg), "Mesa changed words lighten the line")
    equal(mesa.syntax_type, "#7d521e", "Mesa retains warm mineral types")
    equal(mesa.syntax_function, "#3c5e76", "Mesa petrol-blue calls balance the local ochre type accent")
    equal(mesa.syntax_keyword, "#5f4a81", "Mesa deeper violet keywords counter ochre")
    equal(mesa.syntax_property, "#815071", "Mesa lighter berry fields stay distinct from violet keywords")
    equal(mesa.syntax_namespace, "#603c58", "Mesa muted rose namespaces")
    equal(mesa.syntax_string, "#326550", "Mesa clear jade strings avoid the yellow cast of olive")
    truthy(
        luminance(mesa.syntax_keyword) < luminance(mesa.syntax_property),
        "Mesa keywords stay deeper than berry fields rather than sharing one dark ink band"
    )
    equal(mesa.syntax_boolean, "#814847", "Mesa clay literals stand apart from violet keywords")
    equal(mesa.syntax_punctuation_special, mesa.syntax_boolean, "Mesa special punctuation follows clay literals")
    truthy(luminance(mira.bg) > luminance(palettes.dusk.bg), "Mira's canvas stays more open than Dusk")
    truthy(mira.syntax_function ~= palettes.dusk.syntax_function, "Mira's sky blue remains distinct from Dusk blue")
    truthy(mira.syntax_keyword ~= palettes.dusk.syntax_keyword, "Mira's lilac remains distinct from Dusk's purple")
    truthy(luminance(mira.bg) < luminance(mira.surface), "Mira's raised surface must sit above its canvas")
    truthy(
        contrast(mira.syntax_property, mira.bg) < contrast(mira.syntax_function, mira.bg),
        "Mira's frequent properties must recede behind function structure"
    )
    truthy(
        contrast(mira.syntax_punctuation, mira.bg) < contrast(mira.syntax_primary, mira.bg),
        "Mira punctuation must recede behind identifiers"
    )
    truthy(mesa.bg ~= "#e5e2d9", "Mesa regressed to the source website canvas")

    equal(mira.accent, "#95bbc9", "Mira UI focus keeps its teal ink")
    equal(mesa.accent, "#2f6271", "Mesa UI focus keeps its teal ink")
    truthy(mira.syntax_function ~= mira.accent, "Mira bluer calls must not recolor UI focus")
    truthy(mesa.syntax_function ~= mesa.accent, "Mesa bluer calls must not recolor UI focus")
    equal(mesa.info, "#306077", "Mesa informational states retain their independent ink")
    equal(mesa.success, "#43615a", "Mesa success ink must not follow syntax string refinements")
    equal(mesa.error, "#89455f", "Mesa error ink must not follow syntax field refinements")
    equal(mira.success, "#9cbeac", "Mira success retains its stronger mint ink")
    truthy(mira.syntax_string ~= mira.success, "Mira matte strings stay independent of success state")
    truthy(mesa.syntax_string ~= mesa.success, "Mesa syntax strings stay independent of success state")
    truthy(mesa.syntax_property ~= mesa.error, "Mesa syntax fields stay independent of error state")
    truthy(mira.syntax_primary ~= mira.accent, "Mira identifiers compete with structure")
    truthy(mesa.syntax_primary ~= mesa.accent, "Mesa identifiers compete with structure")
end)

test("colorscheme clears highlights from the previous theme", function()
    vim.api.nvim_set_hl(0, "FlumeLeakProbe", { fg = "#ff0000", bg = "#00ff00" })
    vim.cmd.colorscheme("flume-dusk")
    local probe = vim.api.nvim_get_hl(0, { name = "FlumeLeakProbe", link = false })
    equal(next(probe), nil, "custom highlight leaked from the previous theme")
end)

test("default schema resolves canonical Normal and Search colors", function()
    require("flume").setup({})
    local normal = vim.api.nvim_get_hl(0, { name = "Normal", link = false })
    local search = vim.api.nvim_get_hl(0, { name = "Search", link = false })
    equal(normal.fg, color_number(palette.syntax_primary), "Normal foreground")
    equal(normal.bg, color_number(palette.bg), "Normal background")
    equal(search.fg, color_number(palette.match), "Search foreground")
    equal(search.bg, color_number(palette.warn_bg), "Search background")
    equal(search.underline, true, "Search remains visible without hue")
    equal(vim.o.background, "dark", "background option")
    equal(vim.g.colors_name, "flume-dusk", "colorscheme name")
end)

test("named schema entry points resolve before overrides", function()
    local flume = require("flume")
    for _, schema in ipairs(schema_names) do
        flume.setup({ schema = schema, overrides = { syntax_comment = "#abcdef" } })
        vim.cmd.colorscheme("flume-" .. schema)
        local normal = vim.api.nvim_get_hl(0, { name = "Normal", link = false })
        local heading = vim.api.nvim_get_hl(0, { name = "@markup.heading", link = false })
        equal(normal.fg, color_number(palettes[schema].syntax_primary), schema .. " Normal foreground")
        equal(normal.bg, color_number(palettes[schema].bg), schema .. " Normal background")
        equal(heading.fg, color_number(palettes[schema].accent), schema .. " markup heading foreground")
        equal(vim.api.nvim_get_hl(0, { name = "Comment", link = false }).fg, 0xabcdef, schema .. " override")
        equal(vim.o.background, palettes.schemas[schema].appearance, schema .. " background option")
        equal(vim.g.colors_name, "flume-" .. schema, schema .. " colorscheme name")
    end
end)

test("editor and plugin highlights stay inside every schema palette", function()
    local role_contract = {
        ["@module"] = { fg = "syntax_namespace" },
        ["@variable"] = { fg = "syntax_primary" },
        ["@variable.member"] = { fg = "syntax_property" },
        ["@function.call"] = { fg = "syntax_function" },
        ["@function.method.call"] = { fg = "syntax_function" },
        FzfLuaNormal = { fg = "fg", bg = "bg" },
        FzfLuaBackdrop = { bg = "bg" },
        FzfLuaBorder = { fg = "border", bg = "bg" },
        FzfLuaTitle = { fg = "accent", bg = "bg" },
        FzfLuaCursorLine = { fg = "text", bg = "element_active" },
        FzfLuaFzfCursorLine = { fg = "text", bg = "element_active" },
        FzfLuaSearch = { fg = "match" },
        FzfLuaHeaderBind = { fg = "accent" },
        FzfLuaHeaderText = { fg = "muted" },
        FzfLuaPathColNr = { fg = "syntax_type" },
        FzfLuaPathLineNr = { fg = "muted" },
        FzfLuaLivePrompt = { fg = "accent" },
        FzfLuaLiveSym = { fg = "syntax_namespace" },
        FzfLuaBufNr = { fg = "muted" },
        FzfLuaBufFlagCur = { fg = "syntax_property" },
        FzfLuaBufFlagAlt = { fg = "accent" },
        FzfLuaTabTitle = { fg = "accent" },
        FzfLuaTabMarker = { fg = "success" },
        GitSignsStagedAdd = { fg = "dim_green", bg = "bg" },
        GitSignsStagedChange = { fg = "dim_yellow", bg = "bg" },
        GitSignsStagedDelete = { fg = "dim_red", bg = "bg" },
        Whitespace = { fg = "indent_guide" },
        IblIndent = { fg = "indent_guide" },
        IblWhitespace = { fg = "indent_guide" },
        IblScope = { fg = "line_number", bg = "bg" },
        IndentLine = { fg = "indent_guide" },
        IndentLineCurrent = { fg = "line_number" },
        NvimTreeCursorLine = { bg = "element_active" },
        NvimTreeActiveFile = { bg = "element_active" },
        NvimTreeWindowPicker = { fg = "on_accent", bg = "accent" },
    }

    local flume = require("flume")
    for _, schema in ipairs(schema_names) do
        flume.setup({ schema = schema })
        local colors = palettes[schema]
        for group, roles in pairs(role_contract) do
            local highlight = vim.api.nvim_get_hl(0, { name = group, link = false })
            for channel, role in pairs(roles) do
                equal(highlight[channel], color_number(colors[role]), schema .. " " .. group .. " " .. channel)
            end
        end
    end
end)

test("setup starts from defaults on every call", function()
    local flume = require("flume")
    flume.setup({ overrides = { syntax_comment = "#abcdef" } })
    equal(vim.api.nvim_get_hl(0, { name = "Comment", link = false }).fg, 0xabcdef)
    flume.setup({})
    equal(vim.api.nvim_get_hl(0, { name = "Comment", link = false }).fg, color_number(palette.syntax_comment))
end)

test("schema overrides follow palette switches and preserve global overrides", function()
    local flume = require("flume")
    local canonical = vim.deepcopy(palettes.opal)
    local schema_overrides = {
        opal = { syntax_comment = "#234567", syntax_function = "#345678" },
        mira = { syntax_function = "#456789" },
    }
    flume.setup({
        schema = "opal",
        watch_sync = false,
        overrides = { syntax_comment = "#123456" },
        schema_overrides = schema_overrides,
        highlights = { Comment = { fg = "#56789a" } },
    })
    equal(flume.colors.syntax_comment, "#234567", "schema override wins over global role")
    equal(vim.api.nvim_get_hl(0, { name = "Comment", link = false }).fg, 0x56789a, "exact highlight wins last")
    equal(flume.colors.syntax_function, "#345678", "Opal function override")
    equal(flume.get_colors("mira").syntax_function, "#456789", "explicit schema resolution")

    flume.apply("mira")
    equal(flume.colors.syntax_comment, "#123456", "global role remains available")
    equal(flume.colors.syntax_function, "#456789", "Mira uses its own override")
    flume.apply("dusk")
    equal(flume.colors.syntax_comment, "#123456", "unconfigured schema retains global override")
    equal(flume.colors.syntax_function, palettes.dusk.syntax_function, "Opal override does not leak")
    vim.cmd.colorscheme("flume-opal")
    equal(flume.colors.syntax_function, "#345678", "colorscheme entry applies schema override")
    truthy(flume.reload(), "reload with schema overrides")
    flume = require("flume")
    equal(flume.colors.syntax_function, "#345678", "reload retains schema overrides")
    equal(vim.api.nvim_get_hl(0, { name = "Function", link = false }).fg, 0x345678, "reload applies schema overrides")
    truthy(vim.deep_equal(palettes.opal, canonical), "editor overrides must not mutate the export palette")
    require("flume.compiler").compile_palette("opal")
    local export = vim.json.decode(table.concat(vim.fn.readfile("extras/palette/flume-opal.json"), "\n"))
    equal(export.colors.syntax_function, canonical.syntax_function, "generated export ignores editor overrides")
    truthy(
        vim.deep_equal(flume.config.schema_overrides, schema_overrides),
        "resolution must not mutate schema overrides"
    )

    flume.setup({ watch_sync = false })
    equal(next(flume.config.schema_overrides), nil, "setup resets schema overrides")
    equal(flume.colors.syntax_function, palettes.dusk.syntax_function, "setup restores canonical inks")
end)

test("transparent mode keeps inverse text and clears the primary background", function()
    require("flume").setup({ transparent = true })
    local normal = vim.api.nvim_get_hl(0, { name = "Normal", link = false })
    local header = vim.api.nvim_get_hl(0, { name = "LazyH1", link = false })
    equal(normal.bg, nil, "transparent Normal background")
    equal(header.fg, color_number(palette.on_accent), "filled header foreground")
    equal(header.bg, color_number(palette.accent), "filled header background")
end)

test("semantic states can be overridden independently from ANSI colors", function()
    require("flume").setup({
        overrides = { error = "#abcdef", red = "#123456" },
    })
    equal(vim.api.nvim_get_hl(0, { name = "DiagnosticError", link = false }).fg, 0xabcdef)
    equal(vim.g.terminal_color_1, "#123456")
end)

test("terminal colors can be disabled after being enabled", function()
    local flume = require("flume")
    flume.setup({ terminal_colors = true })
    equal(vim.g.terminal_color_0, palette.black)
    flume.setup({ terminal_colors = false })
    equal(vim.g.terminal_color_0, nil)
    equal(vim.g.terminal_color_15, nil)
end)

test("styles and exact highlight overrides are applied last", function()
    require("flume").setup({
        styles = { comments = { italic = true } },
        highlights = {
            Comment = { fg = "#abcdef", bold = true },
            ["@comment"] = function(colors)
                return { fg = colors.syntax_comment, underline = true }
            end,
            ["@constructor.lua"] = { fg = "#fedcba" },
        },
    })
    local comment = vim.api.nvim_get_hl(0, { name = "Comment", link = false })
    local capture = vim.api.nvim_get_hl(0, { name = "@comment", link = false })
    local language_capture = vim.api.nvim_get_hl(0, { name = "@constructor.lua", link = false })
    equal(comment.fg, 0xabcdef)
    equal(comment.bold, true)
    equal(capture.fg, color_number(palette.syntax_comment))
    equal(capture.underline, true)
    equal(language_capture.fg, 0xfedcba)
end)

test("syntax roles stay consistent across language providers", function()
    require("flume").setup({ styles = { types = { bold = true } } })

    local constructor = vim.api.nvim_get_hl(0, { name = "@constructor", link = false })
    equal(constructor.fg, color_number(palette.syntax_type), "constructor foreground")
    equal(constructor.bold, true, "constructor type style")

    local go_factory = vim.api.nvim_get_hl(0, { name = "@constructor.go", link = false })
    equal(go_factory.fg, color_number(palette.syntax_function), "Go factory is an ordinary function")
    truthy(not go_factory.bold, "Go factories must not inherit type emphasis")

    local enum_member = vim.api.nvim_get_hl(0, { name = "@lsp.type.enumMember", link = false })
    equal(enum_member.fg, color_number(palette.syntax_constant), "generic enum member foreground")

    local rust_variant = vim.api.nvim_get_hl(0, { name = "@lsp.type.enumMember.rust", link = false })
    equal(rust_variant.fg, color_number(palette.syntax_type), "Rust constructor foreground")
    equal(rust_variant.bold, true, "Rust constructor type style")
    local prelude_variant = vim.api.nvim_get_hl(0, { name = "@constant.builtin.rust", link = false })
    equal(prelude_variant.fg, rust_variant.fg, "Rust parser-only prelude variants match resolved constructors")
    equal(prelude_variant.bold, rust_variant.bold, "Rust parser-only prelude variants retain constructor style")
    local rust_const = vim.api.nvim_get_hl(0, { name = "@lsp.type.const.rust", link = false })
    equal(rust_const.fg, color_number(palette.syntax_constant), "Rust resolved constant foreground")

    local lua_constructor = vim.api.nvim_get_hl(0, { name = "@constructor.lua", link = false })
    equal(lua_constructor.fg, color_number(palette.syntax_punctuation_bracket), "Lua constructor foreground")

    local python_namespace = vim.api.nvim_get_hl(0, { name = "@lsp.type.namespace.python", link = false })
    equal(next(python_namespace), nil, "Python namespace defers to Tree-sitter")

    local lsp_variable = vim.api.nvim_get_hl(0, { name = "@lsp.type.variable", link = false })
    equal(next(lsp_variable), nil, "generic LSP variable defers to Tree-sitter")

    local lsp_decorator = vim.api.nvim_get_hl(0, { name = "@lsp.type.decorator", link = false })
    equal(lsp_decorator.fg, color_number(palette.syntax_attribute), "decorator foreground")

    local readonly_variable = vim.api.nvim_get_hl(0, { name = "@variable.readonly", link = false })
    equal(readonly_variable.fg, color_number(palette.syntax_primary), "readonly variable foreground")
    local readonly_property = vim.api.nvim_get_hl(0, { name = "@variable.member.readonly", link = false })
    equal(readonly_property.fg, color_number(palette.syntax_property), "readonly property foreground")

    local tsx_constructor = vim.api.nvim_get_hl(0, { name = "@constructor.tsx", link = false })
    equal(tsx_constructor.fg, color_number(palette.syntax_type), "TSX new-expression constructor foreground")
    equal(tsx_constructor.bold, true, "TSX constructor retains type style")

    local namespace = vim.api.nvim_get_hl(0, { name = "@lsp.type.namespace", link = false })
    equal(namespace.fg, color_number(palette.syntax_namespace), "generic namespace foreground")
    local zig_namespace = vim.api.nvim_get_hl(0, { name = "@lsp.type.namespace.zig", link = false })
    equal(zig_namespace.fg, color_number(palette.syntax_namespace), "Zig namespaces keep their semantic role")
    for _, group in ipairs({
        "@lsp.typemod.variable.readonly",
        "@lsp.typemod.variable.static",
        "@lsp.typemod.property.readonly",
        "@lsp.typemod.property.static",
    }) do
        equal(
            next(vim.api.nvim_get_hl(0, { name = group, link = false })),
            nil,
            group .. " must not recolor identifiers"
        )
    end

    equal(
        vim.api.nvim_get_hl(0, { name = "@keyword.import", link = false }).fg,
        color_number(palette.syntax_keyword),
        "import keyword foreground"
    )
    equal(
        vim.api.nvim_get_hl(0, { name = "@keyword.operator", link = false }).fg,
        color_number(palette.syntax_punctuation),
        "keyword operator foreground"
    )
    equal(
        vim.api.nvim_get_hl(0, { name = "@keyword.directive", link = false }).fg,
        color_number(palette.syntax_attribute),
        "directive foreground"
    )
end)

test("generic parameters and language receivers remain neutral without changing literals", function()
    local flume = require("flume")
    for _, schema in ipairs(palettes.schema_order) do
        flume.setup({
            schema = schema,
            watch_sync = false,
            styles = { types = { bold = true }, variables = { italic = true } },
        })
        local colors = palettes.get(schema).colors
        local parameter = vim.api.nvim_get_hl(0, { name = "@lsp.type.typeParameter", link = false })
        equal(parameter.fg, color_number(colors.syntax_primary), schema .. " generic parameter ink")
        equal(parameter.italic, true, schema .. " generic parameter binding style")
        truthy(not parameter.bold, schema .. " generic parameter must not inherit type emphasis")
        for _, language in ipairs({ "rust", "python", "lua", "typescript", "tsx" }) do
            local receiver = vim.api.nvim_get_hl(0, { name = "@variable.builtin." .. language, link = false })
            equal(receiver.fg, color_number(colors.syntax_primary), language .. " receiver ink")
            equal(receiver.italic, true, language .. " receiver binding style")
        end
        for _, group in ipairs({ "@boolean", "@constant.builtin", "@variable.builtin" }) do
            local literal = vim.api.nvim_get_hl(0, { name = group, link = false })
            equal(literal.fg, color_number(colors.syntax_boolean), group .. " retains its generic fallback")
        end
        equal(
            vim.api.nvim_get_hl(0, { name = "@type", link = false }).fg,
            color_number(colors.syntax_type),
            schema .. " parser-only generic fallback remains a type"
        )
    end
end)

test("setup applies and announces one schema exactly once", function()
    local count = 0
    local group = vim.api.nvim_create_augroup("FlumeSetupContract", { clear = true })
    vim.api.nvim_create_autocmd("ColorScheme", {
        group = group,
        pattern = "flume-opal",
        callback = function()
            count = count + 1
        end,
    })
    require("flume").setup({ schema = "opal" })
    equal(vim.g.colors_name, "flume-opal")
    equal(require("flume").config.schema, "opal")
    equal(count, 1, "setup ColorScheme event count")
    vim.api.nvim_del_augroup_by_id(group)
end)

test("public commands are registered", function()
    require("flume").setup({})
    for _, command in ipairs({
        "FlumeReload",
        "FlumeCompile",
        "FlumeSync",
        "FlumeInstallExtras",
        "FlumeExtras",
    }) do
        equal(vim.fn.exists(":" .. command), 2, command .. " command")
    end
    local schemas = vim.fn.getcompletion("FlumeSync ", "cmdline")
    table.sort(schemas)
    equal(table.concat(schemas, ","), "dusk,mesa,mira,opal", "FlumeSync schema completion")
    local commands = {}
    for command in pairs(vim.api.nvim_get_commands({})) do
        if command:match("^Flume") then
            commands[#commands + 1] = command
        end
    end
    table.sort(commands)
    equal(
        table.concat(commands, ","),
        "FlumeCompile,FlumeExtras,FlumeInstallExtras,FlumeReload,FlumeSync",
        "public command inventory"
    )
end)

test("screenshot initialization uses the single setup path", function()
    local script = table.concat(vim.fn.readfile("tests/snapshots/fixtures/neovim.lua"), "\n")
    truthy(script:find("require('flume').setup", 1, true), "screenshot setup call missing")
    truthy(not script:find("vim.cmd.colorscheme", 1, true), "screenshot applies setup and colorscheme")
end)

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
        truthy(vim.deep_equal(vim.api.nvim_get_hl(0, {}), foreign_highlights), "rollback repainted the foreign theme")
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
        truthy(vim.deep_equal(vim.api.nvim_get_hl(0, {}), foreign_highlights), "recovery repainted the foreign theme")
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

    local file = assert(io.open("extras/pi/flume-dusk.json", "rb"))
    local decoded = vim.json.decode(file:read("*a"))
    file:close()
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
        local generated = assert(io.open(path, "rb"))
        local generated_content = generated:read("*a")
        generated:close()
        for _, expected in ipairs(expected_mappings) do
            truthy(generated_content:find(expected, 1, true), path .. " is missing mapping " .. expected)
        end
        truthy(
            not generated_content:find("\n    selectedRangeBgColor:", 1, true),
            path .. " uses a removed Lazygit key"
        )
        truthy(not generated_content:find("\n    stagedChangesColor:", 1, true), path .. " uses a removed Lazygit key")
    end

    local ghostty = assert(io.open("extras/ghostty/flume-dusk", "rb"))
    local content = ghostty:read("*a")
    ghostty:close()
    local slots = {}
    for index in content:gmatch("palette = (%d+)=") do
        slots[tonumber(index)] = true
    end
    for index = 0, 15 do
        truthy(slots[index], "Ghostty theme is missing ANSI slot " .. index)
    end

    local function read_all(path)
        local generated = assert(io.open(path, "rb"))
        local content = generated:read("*a")
        generated:close()
        return content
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
        truthy(tostring(failure):find("LSD read role muted", 1, true), "wrong-color control failed for another reason")
        local missing = lsd:gsub('\n  read: "#[%x]+"[^\n]*', "", 1)
        accepted, failure = pcall(check_lsd_metadata, missing, colors, light)
        equal(accepted, false, "missing LSD metadata field escaped")
        truthy(tostring(failure):find("missing LSD metadata field: read", 1, true), "missing-field control lost cause")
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
        equal(pi_theme.vars[pi_theme.colors.syntaxKeyword], palettes[schema].syntax_keyword, schema .. " Pi syntax ink")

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
        equal(#vim.fn.glob("extras/current/*", false, true), 13, "ten apps, tool setup, semantic palette and schema")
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

require("tests.migration").register(test, equal, truthy)
require("tests.extras").register(test, equal, truthy)
require("tests.devicons").register(test, equal)
require("tests.fish_tools").register(test, equal, truthy)
test("namespace rendering preserves global theme and callback ordering", function()
    local flume = require("flume")
    local ns = vim.api.nvim_create_namespace("NamespaceRenderingTest")
    flume.setup({ schema = "dusk", watch_sync = false })
    local config, colors = vim.deepcopy(flume.config), vim.deepcopy(flume.colors)
    local normal = vim.api.nvim_get_hl(0, { name = "Normal", link = false })
    local terminal, background = vim.g.terminal_color_1, vim.o.background
    local palette, observed = flume.get_colors("opal"), nil
    equal(pcall(flume.set_highlights, ns, palette, {}), false, "preview must specify its schema")
    flume.set_highlights(ns, palette, {
        schema = "opal",
        styles = { comments = { italic = true } },
        highlights = {
            NamespaceCallbackProbe = function(c)
                observed = vim.api.nvim_get_hl(ns, { name = "Function", link = false }).fg
                return { fg = c.syntax_type }
            end,
        },
    })
    equal(observed, tonumber(palette.syntax_function:sub(2), 16), "callbacks see completed base highlights")
    equal(vim.api.nvim_get_hl(ns, { name = "Comment" }).italic, true, "namespace retains styles")
    equal(vim.api.nvim_get_hl(ns, { name = "StatusLine" }).bg, color_number(palette.surface), "Opal preview surface")
    truthy(vim.deep_equal(config, flume.config), "namespace changed editor config")
    truthy(vim.deep_equal(colors, flume.colors), "namespace changed resolved colors")
    truthy(vim.deep_equal(normal, vim.api.nvim_get_hl(0, { name = "Normal", link = false })), "global Normal changed")
    equal(vim.g.terminal_color_1, terminal, "terminal ink changed")
    equal(vim.o.background, background, "background changed")
end)
require("tests.workflows").register(test, equal, truthy)
require("tests.state").register(test, equal, truthy)

test("Vim help tags build", function()
    local root = vim.fn.tempname()
    local doc = root .. "/doc"
    vim.fn.mkdir(doc, "p")
    vim.fn.writefile(vim.fn.readfile("doc/flume.txt"), doc .. "/flume.txt")
    vim.cmd("helptags " .. vim.fn.fnameescape(doc))
    equal(vim.fn.filereadable(doc .. "/tags"), 1, "help tags file")
    vim.fn.delete(root, "rf")
end)

test("health check covers canonical schemas", function()
    local original_health = vim.health
    local errors = {}
    vim.health = {
        start = function() end,
        ok = function() end,
        warn = function() end,
        error = function(message)
            errors[#errors + 1] = message
        end,
    }

    for _, schema in ipairs({ "dusk", "opal", "mira", "mesa" }) do
        require("flume").setup({ schema = schema })
        package.loaded["flume.health"] = nil
        require("flume.health").check()
    end

    package.loaded["flume.health"] = nil
    vim.health = original_health
    equal(#errors, 0, "health errors")
end)

require("flume.watch").stop()
vim.cmd("cd " .. vim.fn.fnameescape(repository))
vim.fn.delete(fixture, "rf")

if #failures > 0 then
    io.stderr:write(string.format("\n%d test(s) failed; %d passed\n", #failures, passed))
    for _, failure in ipairs(failures) do
        io.stderr:write("\n[" .. failure.name .. "]\n" .. failure.err .. "\n")
    end
    vim.cmd("cquit 1")
else
    print(string.format("\n%d tests passed", passed))
    vim.cmd("qa!")
end
