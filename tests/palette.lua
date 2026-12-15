local M = {}

local helpers = require("tests.helpers")
local color_number = helpers.color_number
local luminance = helpers.luminance
local contrast = helpers.contrast

function M.register(test, equal, truthy)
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
            truthy(
                contrast(colors.selection_fg, colors.selection_bg) >= 4.5,
                schema .. " selected text must be readable"
            )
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

    test("stable schema registry and light foundations are preserved", function()
        equal(table.concat(schema_names, ","), "dusk,opal,mira,mesa")
        equal(palettes.opal.bg, "#f4f2f7")
        equal(palettes.opal.surface, "#eeebf5")
        truthy(luminance(palettes.mesa.bg) < luminance(palettes.opal.bg), "Mesa paper stays darker than Opal")
        for _, schema in ipairs({ "opal", "mesa" }) do
            local colors = palettes[schema]
            truthy(luminance(colors.bg) > luminance(colors.surface), schema .. " surface must recede from the canvas")
            truthy(
                luminance(colors.surface) > luminance(colors.surface_alt),
                schema .. " alternate surface keeps depth"
            )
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
            for _, role in ipairs({
                "syntax_keyword",
                "syntax_primary",
                "syntax_type",
                "syntax_function",
                "syntax_string",
            }) do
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
end

return M
