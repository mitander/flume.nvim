local M = {}

local helpers = require("tests.helpers")
local color_number = helpers.color_number

function M.register(test, equal, truthy)
    local palettes = require("flume.palette")
    local palette = palettes.dusk
    local schema_names = palettes.schema_order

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
        equal(
            vim.api.nvim_get_hl(0, { name = "Function", link = false }).fg,
            0x345678,
            "reload applies schema overrides"
        )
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
        equal(
            vim.api.nvim_get_hl(ns, { name = "StatusLine" }).bg,
            color_number(palette.surface),
            "Opal preview surface"
        )
        truthy(vim.deep_equal(config, flume.config), "namespace changed editor config")
        truthy(vim.deep_equal(colors, flume.colors), "namespace changed resolved colors")
        truthy(
            vim.deep_equal(normal, vim.api.nvim_get_hl(0, { name = "Normal", link = false })),
            "global Normal changed"
        )
        equal(vim.g.terminal_color_1, terminal, "terminal ink changed")
        equal(vim.o.background, background, "background changed")
    end)

    test("named lualine theme follows palettes and runtime overrides", function()
        for _, schema in ipairs(require("flume.palette").schema_order) do
            require("flume").setup({ schema = schema, watch_sync = false, overrides = { accent = "#abcdef" } })
            local colors = require("flume").colors
            local theme = dofile("lua/lualine/themes/flume.lua")
            local expected_bg = schema == "opal" and colors.surface or colors.surface_alt

            for _, mode in ipairs({ "normal", "insert", "visual", "replace", "command", "terminal" }) do
                equal(theme[mode].c.fg, colors.text, schema .. " " .. mode .. " text")
                equal(theme[mode].c.bg, expected_bg, schema .. " " .. mode .. " surface")
            end
            equal(theme.normal.a.fg, "#abcdef", "lualine ignored override")
            equal(theme.inactive.c.bg, colors.surface, "inactive surface")
            for _, section in ipairs({ "a", "b", "c" }) do
                equal(theme.inactive[section].fg, colors.muted, "inactive statusline content uses readable muted ink")
            end

            local highlight = vim.api.nvim_get_hl(0, { name = "NvimTreeStatusLine", link = false })
            equal(highlight.fg, tonumber(colors.text:sub(2), 16), "tree statusline text")
            equal(highlight.bg, tonumber(expected_bg:sub(2), 16), "tree statusline surface")
            equal(highlight.bold, true, "tree statusline weight")
        end
        require("flume").setup({})
    end)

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
end

return M
