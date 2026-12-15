-- Run with --headless --clean from the repository root. Inspect the rendered
-- cell so a competing capture or modifier cannot pass on token identity alone.
local workspace, client
local function check()
    vim.opt.runtimepath:prepend(vim.fn.getcwd())
    if vim.env.FLUME_TS_RUNTIME then
        vim.opt.runtimepath:prepend(vim.env.FLUME_TS_RUNTIME)
    end
    vim.opt.termguicolors = true
    vim.opt.number = false
    vim.opt.signcolumn = "no"
    vim.opt.laststatus = 0
    local lines = vim.fn.readfile("tests/snapshots/fixtures/rust-roles.rs")
    workspace = vim.fn.tempname()
    assert(vim.fn.mkdir(workspace, "", 448) == 1)
    workspace = assert((vim.uv or vim.loop).fs_realpath(workspace))
    assert(vim.fn.writefile({
        "[package]",
        'name = "flume_probe"',
        'version = "0.1.0"',
        'edition = "2021"',
        "[[bin]]",
        'name = "probe"',
        'path = "main.rs"',
    }, workspace .. "/Cargo.toml") == 0)
    assert(vim.fn.writefile(lines, workspace .. "/main.rs") == 0)
    vim.cmd.edit(workspace .. "/main.rs")
    local buf = vim.api.nvim_get_current_buf()
    vim.bo.filetype = "rust"
    vim.diagnostic.enable(false, { bufnr = buf })
    vim.treesitter.start(buf, "rust")
    vim.treesitter.get_parser(buf):parse(true)
    local probes = {
        { 1, "Marker", "struct", "syntax_type" },
        { 4, "MAX", "const", "syntax_constant" },
        { 5, "Some", "enumMember", "syntax_type" },
        { 5, "MAX", "const", "syntax_constant" },
    }
    for _, probe in ipairs(probes) do
        probe.col = assert(lines[probe[1]]:find(probe[2], 1, true))
    end
    -- Prime Neovim's headless grid inspector before redrawing the test cells.
    vim.cmd.redraw()
    vim.api.nvim__inspect_cell(1, 0, 0)
    local palette = require("flume.palette")
    local function check_inks(stage)
        for _, schema in ipairs(palette.schema_order) do
            require("flume").setup({ schema = schema, watch_sync = false })
            vim.cmd("redraw!")
            for _, probe in ipairs(probes) do
                local pos = vim.fn.screenpos(0, probe[1], probe.col)
                local cell = vim.api.nvim__inspect_cell(1, pos.row - 1, pos.col - 1)
                local expected = tonumber(palette.get(schema).colors[probe[4]]:sub(2), 16)
                assert(
                    cell[1] == probe[2]:sub(1, 1) and cell[2].foreground == expected,
                    ("%s %s line %d %s: expected %s, got %s"):format(
                        stage,
                        schema,
                        probe[1],
                        probe[2],
                        probe[4],
                        vim.inspect(cell)
                    )
                )
            end
        end
        print("ok - Rust " .. stage .. " rendered roles in all four palettes")
    end
    check_inks("parser-only")
    local id = assert(vim.lsp.start({
        name = "rust-analyzer",
        cmd = { "rust-analyzer" },
        root_dir = workspace,
        cmd_env = { CARGO_NET_OFFLINE = "true", CARGO_TARGET_DIR = workspace .. "/target" },
    }, { bufnr = buf }))
    client = assert(vim.lsp.get_client_by_id(id))
    -- Require all four resolved tokens in the same observation. Startup can
    -- briefly classify MAX as a struct before the standard library resolves.
    assert(
        vim.wait(60000, function()
            for _, probe in ipairs(probes) do
                local found = false
                for _, token in ipairs(vim.lsp.semantic_tokens.get_at_pos(buf, probe[1] - 1, probe.col - 1) or {}) do
                    found = found or (token.client_id == id and token.type == probe[3])
                end
                if not found then
                    return false
                end
            end
            return true
        end, 50),
        "rust-analyzer did not resolve the fixture; check the Rust toolchain and rust-src"
    )
    check_inks("resolved")
end

local ok, err = xpcall(check, debug.traceback)
if client then
    client:stop(true)
    vim.wait(5000, function()
        return client:is_stopped()
    end, 50)
end
if workspace then
    vim.fn.delete(workspace, "rf")
end
if not ok then
    io.stderr:write(err .. "\n")
    vim.cmd("cquit 1")
end
vim.cmd("qa!")
