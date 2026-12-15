local M = {}
local uv = vim.uv or vim.loop

local function reload_ghostty()
    -- Ghostty on GTK reloads its configuration on SIGUSR2.
    if vim.fn.has("linux") == 1 then
        if vim.fn.executable("pkill") ~= 1 then
            return false
        end
        -- Nix wrappers rename the binary to .ghostty-wrapped. Linux truncates
        -- its process name to 15 characters. Escape the dot for pkill's regex.
        vim.fn.system({ "pkill", "-USR2", "-x", "(ghostty|\\.ghostty-wrappe)" })
        return vim.v.shell_error == 0
    end
    if vim.fn.has("mac") ~= 1 or vim.fn.executable("osascript") ~= 1 then
        return false
    end
    local script = [[
tell application "Ghostty"
    if not running then return 0
    set reloadCount to 0
    repeat with ghosttyWindow in windows
        repeat with ghosttyTerminal in terminals of ghosttyWindow
            if perform action "reload_config" on ghosttyTerminal then
                set reloadCount to reloadCount + 1
            end if
        end repeat
    end repeat
    return reloadCount
end tell
]]
    local output = vim.fn.system({ "osascript", "-e", script })
    local reload_count = tonumber(vim.trim(output))
    return vim.v.shell_error == 0 and reload_count ~= nil and reload_count > 0
end

local function reload_tmux()
    if vim.fn.executable("tmux") ~= 1 or vim.env.TMUX == nil then
        return false
    end
    vim.fn.system({ "tmux", "source-file", vim.fn.expand("~/.tmux.conf") })
    return vim.v.shell_error == 0
end

-- Resolve only the directory above current. A pinned set can resolve to
-- today's active file without following the next switch.
local function follows_current(source, current, filename)
    local suffix = "/" .. vim.fs.basename(current) .. "/" .. filename
    if source:sub(-#suffix) ~= suffix then
        return false
    end
    local parent = uv.fs_realpath(source:sub(1, -#suffix))
    return parent and parent == uv.fs_realpath(vim.fs.dirname(current))
end

local function pi_link()
    if not vim.env.HOME or vim.env.HOME == "" then
        return nil
    end
    local app = require("flume.integrations").apps.pi
    local path = vim.fn.expand(app.dest)
    local target = uv.fs_readlink(path)
    if not target then
        return nil
    end

    -- Interpret relative targets from the link's directory, but recreate them verbatim.
    local source = target
    if target:sub(1, 1) ~= "/" then
        source = vim.fs.dirname(path) .. "/" .. target
    end
    local state = require("flume.state")
    local current = state.get_current()
    if follows_current(source, current, app.current) then
        return path, target
    end
    local legacy = state.get_legacy_current()
    if follows_current(source, legacy, app.current) and uv.fs_readlink(legacy) == current then
        return path, target
    end
end

-- Pi watches its theme directory, so refresh the installed link to emit a filename event.
local function notify_pi()
    local path, target = pi_link()
    if not path then
        return false
    end
    local staged = path .. ".flume-sync-" .. tostring(uv.hrtime())
    local linked = uv.fs_symlink(target, staged, { dir = false, junction = false })
    if not linked then
        return false
    end
    local latest_path, latest_target = pi_link()
    local replaced = latest_path == path and latest_target == target and uv.fs_rename(staged, path)
    if not replaced then
        uv.fs_unlink(staged)
        return false
    end
    return true
end

function M.run(opts)
    opts = opts or {}
    local requested = opts.schema or require("flume").config.schema or "dusk"
    local schema = require("flume.palette").resolve(requested)
    local result = require("flume.state").activate(schema)
    local count = 0
    for _, changed in pairs(result) do
        if changed then
            count = count + 1
        end
    end
    result.schema = schema
    result.count = count
    result.any = count > 0
    if opts.notify == false then
        result.ghostty_reloaded = false
        result.tmux_reloaded = false
        result.pi_notified = false
    else
        result.ghostty_reloaded = reload_ghostty()
        result.tmux_reloaded = reload_tmux()
        result.pi_notified = notify_pi()
    end

    if not opts.quiet then
        local message = "Flume schema " .. schema .. " synchronized"
        if result.any then
            message = message .. string.format(" (%d files updated)", result.count)
        end
        local apps = require("flume.integrations").apps
        local current = require("flume.state").get_current()
        for _, adapter in ipairs({
            { name = "ghostty", reloaded = result.ghostty_reloaded, hint = "Ghostty: reload configuration manually." },
            { name = "tmux", reloaded = result.tmux_reloaded, hint = "Tmux: source ~/.tmux.conf manually." },
        }) do
            local app = apps[adapter.name]
            local destination = vim.fn.expand(app.dest)
            -- A missing app or an unrelated theme link is not a reload failure.
            local installed = vim.fn.getftype(destination) == "link"
                and vim.fn.resolve(destination) == vim.fn.resolve(current .. "/" .. app.current)
            if installed and not adapter.reloaded then
                message = message .. "\n" .. adapter.hint
            end
        end
        if not result.pi_notified and pi_link() then
            message = message .. "\nPi: reselect the flume theme or restart."
        end
        vim.notify(message, vim.log.levels.INFO)
    end

    return result
end

return M
