local M = {}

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

function M.render()
    local palettes = require("flume.palette")
    local roles = vim.tbl_keys(palettes.dusk)
    table.sort(roles)
    local lines = {
        "# Generated palette manifest",
        "",
        "Generated from `lua/flume/palette.lua`; do not edit by hand.",
        "",
        "## Exact roles",
        "",
        "| Role | Dusk | Opal | Mira | Mesa |",
        "| --- | --- | --- | --- | --- |",
    }
    for _, role in ipairs(roles) do
        local values = {}
        for _, schema in ipairs(palettes.schema_order) do
            values[#values + 1] = "`" .. palettes[schema][role] .. "`"
        end
        lines[#lines + 1] = "| `" .. role .. "` | " .. table.concat(values, " | ") .. " |"
    end

    lines[#lines + 1] = ""
    lines[#lines + 1] = "## Contrast pairs"
    lines[#lines + 1] = ""
    lines[#lines + 1] = "| Schema | Pair | Ratio | Target |"
    lines[#lines + 1] = "| --- | --- | ---: | ---: |"
    local pairs = {
        { "syntax_primary", "bg", 4.5 },
        { "syntax_primary", "diff_text_bg", 4.5 },
        { "line_number", "bg", 4.5 },
        { "dim_green", "bg", 4.5 },
        { "dim_yellow", "bg", 4.5 },
        { "dim_red", "bg", 4.5 },
        { "syntax_type", "bg", 4.5 },
        { "syntax_type", "element_active", 4.5 },
        { "syntax_type", "diff_text_bg", 4.5 },
        { "syntax_comment", "active_line", 4.5 },
        { "syntax_comment", "element_active", 4.5 },
        { "syntax_function", "element_active", 4.5 },
        { "syntax_namespace", "element_active", 4.5 },
        { "syntax_punctuation_special", "diff_text_bg", 4.5 },
        { "error", "diff_delete_bg", 4.5 },
        { "fg", "diff_add_emphasis", 4.5 },
        { "fg", "diff_delete_emphasis", 4.5 },
        { "green", "diff_delete_emphasis", 4.5 },
        { "red", "diff_add_emphasis", 4.5 },
        { "bright_blue", "diff_add_emphasis", 4.5 },
        { "bright_blue", "diff_delete_emphasis", 4.5 },
        { "cyan", "diff_add_bg", 4.5 },
        { "cyan", "diff_delete_bg", 4.5 },
        { "warning", "warn_bg", 4.5 },
        { "info", "hint_bg", 4.5 },
        { "on_accent", "accent", 4.5 },
        { "on_accent", "match", 4.5 },
        { "match", "warn_bg", 4.5 },
        { "match", "element_active", 4.5 },
        { "text", "diff_text_bg", 4.5 },
        { "border_focused", "bg", 3.0 },
        { "selection_fg", "selection_bg", 4.5 },
        { "selection_bg", "bg", 3.0 },
        { "selection_bg", "active_line", 3.0 },
        { "muted", "surface_alt", 4.5 },
    }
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
        pairs[#pairs + 1] = { "icon_" .. family, "bg", 3.0 }
        pairs[#pairs + 1] = { "icon_" .. family, "element_active", 3.0 }
    end
    for _, schema in ipairs(palettes.schema_order) do
        local colors = palettes[schema]
        for _, pair in ipairs(pairs) do
            lines[#lines + 1] = string.format(
                "| %s | `%s` / `%s` | %.2f:1 | %.1f:1 |",
                palettes.schemas[schema].display_name,
                pair[1],
                pair[2],
                contrast(colors[pair[1]], colors[pair[2]]),
                pair[3]
            )
        end
    end
    lines[#lines + 1] = ""
    return table.concat(lines, "\n")
end

return M
