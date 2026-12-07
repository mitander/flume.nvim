local M = {}

local function invalidate_picker()
    -- fzf-lua serializes provider RGB and otherwise reuses it on same-background switches.
    local fzf = package.loaded["fzf-lua.devicons"]
    if type(fzf) == "table" and type(fzf.set_state) == "function" then
        fzf.set_state("devicons", nil)
    end
end

-- Call after the provider's setup. The hook survives Flume source reloads.
function M.setup(provider)
    local group = vim.api.nvim_create_augroup("FlumeDevicons", { clear = false })
    if #vim.api.nvim_get_autocmds({ group = group, event = "ColorScheme" }) > 0 then
        return
    end
    local painted = {}
    local function release()
        for icon, previous in pairs(painted) do
            if icon.color == previous.applied then
                icon.color = previous.original
            end
        end
        painted = {}
    end
    local function update()
        local flume = package.loaded.flume
        local active = flume and flume.is_active()
        if not active and not next(painted) then
            return
        end
        release()
        if active then
            -- Entries are shared with the provider's lookup tables. Change only RGB, not glyphs,
            -- cterm values or its persistent overrides. A background change can replace entries.
            local roles = require("flume.devicon_roles")
            for _, icon in pairs(provider.get_icons()) do
                local color = flume.colors[roles[icon.name]]
                if color and not painted[icon] then
                    painted[icon] = { original = icon.color, applied = color }
                    icon.color = color
                end
            end
        end
        provider.set_up_highlights(true)
        invalidate_picker()
    end
    -- Restore RGB before another scheme defines its DevIcon highlights. Flume's direct palette
    -- switches emit only ColorScheme, so update() also releases the last application itself.
    vim.api.nvim_create_autocmd("ColorSchemePre", {
        group = group,
        callback = function()
            if next(painted) then
                release()
                invalidate_picker()
            end
        end,
    })
    vim.api.nvim_create_autocmd("ColorScheme", { group = group, callback = update })
    update()
end

return M
