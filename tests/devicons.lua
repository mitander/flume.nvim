local M = {}

function M.register(test, equal)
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
