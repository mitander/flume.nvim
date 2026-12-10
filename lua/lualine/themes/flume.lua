-- Lualine loads named themes afresh on ColorScheme; do not cache this table.
local flume = require("flume")
local c = flume.colors
local statusline_bg = require("flume.palette").statusline_bg(flume.config.schema, c)
local theme = {}

for mode, accent in pairs({
    normal = c.accent,
    insert = c.success,
    visual = c.magenta,
    replace = c.error,
    command = c.warning,
    terminal = c.info,
}) do
    theme[mode] = {
        a = { fg = accent, bg = statusline_bg, gui = "bold" },
        b = { fg = c.text, bg = statusline_bg },
        c = { fg = c.text, bg = statusline_bg },
    }
end

theme.inactive = {
    a = { fg = c.muted, bg = c.surface },
    b = { fg = c.muted, bg = c.surface },
    c = { fg = c.muted, bg = c.surface, gui = "bold" },
}

return theme
