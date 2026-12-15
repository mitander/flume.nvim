local M = {}

function M.register(test, equal)
    test("exact icon highlights survive provider refresh without repeating callbacks", function()
        local flume = require("flume")
        local rust = { name = "Rs", color = "#112233" }
        local calls = 0
        local ok, err = xpcall(function()
            flume.setup({
                schema = "dusk",
                watch_sync = false,
                highlights = {
                    DevIconRs = function(colors)
                        calls = calls + 1
                        return { fg = colors.syntax_function, bold = true }
                    end,
                },
            })
            require("flume.devicons").setup({
                get_icons = function()
                    return { rs = rust }
                end,
                set_up_highlights = function()
                    vim.api.nvim_set_hl(0, "DevIconRs", { fg = rust.color })
                end,
            })
            for index, schema in ipairs({ "dusk", "mira", "opal" }) do
                if index > 1 then
                    flume.apply(schema)
                end
                local hl = vim.api.nvim_get_hl(0, { name = "DevIconRs", link = false })
                equal(hl.bold, true, "exact style")
                equal(rust.color, flume.colors.syntax_function, "picker RGB")
                equal(hl.fg, tonumber(rust.color:sub(2), 16), "provider and highlight agree")
                equal(calls, index, "one callback per application")
            end
            vim.cmd("colorscheme default")
            equal(rust.color, "#112233", "release overridden provider RGB")
        end, debug.traceback)
        pcall(vim.api.nvim_del_augroup_by_name, "FlumeDevicons")
        flume.setup({ watch_sync = false })
        assert(ok, err)
    end)

    test("foreground-free icon overrides keep provider RGB lookups usable", function()
        local flume = require("flume")
        local rust = { name = "Rs", color = "#112233" }
        local custom = { name = "MyFormat", color = "#abcdef" }
        local function check(icon, color)
            local hl = vim.api.nvim_get_hl(0, { name = "DevIcon" .. icon.name, link = false })
            equal(string.format("#%06x", hl.fg), color, icon.name .. " lookup RGB")
            equal(icon.color, color, icon.name .. " picker RGB")
            return hl
        end
        local ok, err = xpcall(function()
            flume.setup({
                watch_sync = false,
                highlights = { DevIconRs = { bold = true }, DevIconMyFormat = { link = "CursorLine" } },
            })
            require("flume.devicons").setup({
                get_icons = function()
                    return { rs = rust, custom = custom }
                end,
                set_up_highlights = function()
                    vim.api.nvim_set_hl(0, "DevIconRs", { fg = rust.color })
                    vim.api.nvim_set_hl(0, "DevIconMyFormat", { fg = custom.color })
                end,
            })
            for _, schema in ipairs({ "dusk", "opal" }) do
                flume.apply(schema)
                equal(check(rust, flume.colors.icon_copper).bold, true, "retained style")
                equal(check(custom, "#abcdef").bg, tonumber(flume.colors.active_line:sub(2), 16), "linked background")
            end
            vim.cmd.colorscheme("default")
            equal(rust.color, "#112233", "released provider RGB")
        end, debug.traceback)
        pcall(vim.api.nvim_del_augroup_by_name, "FlumeDevicons")
        flume.setup({ watch_sync = false })
        assert(ok, err)
    end)

    test("devicons colors identities without owning provider glyphs or foreign schemes", function()
        local flume, fzf = package.loaded.flume, package.loaded["fzf-lua.devicons"]
        local ok, err = xpcall(function()
            local active, refreshes, invalidations = false, 0, 0
            local colors = { icon_copper = "#aa3322", icon_neutral = "#808080" }
            package.loaded.flume = {
                colors = colors,
                is_active = function()
                    return active
                end,
            }
            package.loaded["fzf-lua.devicons"] = {
                set_state = function()
                    invalidations = invalidations + 1
                end,
            }
            local rust = { name = "Rs", icon = "R!", color = "#112233", cterm_color = "216" }
            local unknown = { name = "MyFormat", icon = "*", color = "#abcdef" }
            local default = { name = "Default", icon = "?" }
            local icons = { [1] = default, rs = rust, alias = rust, custom = unknown }
            local provider = {
                get_icons = function()
                    return icons
                end,
                set_up_highlights = function()
                    refreshes = refreshes + 1
                end,
            }
            local function changed()
                vim.api.nvim_exec_autocmds("ColorScheme", { group = "FlumeDevicons" })
            end
            require("flume.devicons").setup(provider)
            equal(refreshes, 0, "inactive provider untouched")
            active = true
            changed()
            equal(rust.color, colors.icon_copper, "custom Rust drawing gets Rust ink")
            equal(rust.icon, "R!", "custom drawing")
            equal(rust.cterm_color, "216", "indexed ink")
            equal(default.icon, "?", "default drawing")
            equal(default.color, colors.icon_neutral, "default ink")
            equal(unknown.color, "#abcdef", "unknown identity")

            rust.icon = "changed by provider"
            colors.icon_copper = "#552211"
            changed()
            equal(icons.alias.color, colors.icon_copper, "same-background recolor")
            equal(invalidations, 2, "picker cache invalidated on both applications")
            require("flume.devicons").setup(provider)
            active = false
            changed()
            equal(rust.color, "#112233", "release original color of aliased record")
            equal(rust.icon, "changed by provider", "do not restore stale artwork")
            equal(default.color, nil, "absence of RGB is restored")
            rust.color = "#010203"
            changed()
            equal(rust.color, "#010203", "second foreign scheme owns provider")
            equal(refreshes, 3, "only refresh while painting or releasing")
        end, debug.traceback)
        pcall(vim.api.nvim_del_augroup_by_name, "FlumeDevicons")
        package.loaded.flume, package.loaded["fzf-lua.devicons"] = flume, fzf
        assert(ok, err)
    end)
end

return M
