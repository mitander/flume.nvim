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

require("tests.palette").register(test, equal, truthy)
require("tests.editor").register(test, equal, truthy)
require("tests.watch").register(test, equal, truthy)
require("tests.activation").register(test, equal, truthy)
require("tests.migration").register(test, equal, truthy)
require("tests.extras").register(test, equal, truthy)
require("tests.install").register(test, equal, truthy)
require("tests.devicons").register(test, equal)
require("tests.fish_tools").register(test, equal, truthy)
require("tests.sync").register(test, equal, truthy)
require("tests.workflows").register(test, equal, truthy)
require("tests.reload").register(test, equal, truthy)
require("tests.state").register(test, equal, truthy)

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
