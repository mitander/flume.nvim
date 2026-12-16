# Development

You can try a new color in one editor, regenerate the terminal themes and run the tests without
switching any other application. Run shell commands from the repository root. See
[Testing](TESTING.md#required-checks-for-a-change) for checks specific to your change.

## Setup

Put Neovim, Python 3.11+ and StyLua 2.5.2 on `PATH`. That's the StyLua version CI uses.
`./scripts/check` doesn't install tools.

Load the checkout through your plugin manager or Neovim runtime path. For local reload-on-save,
enable development mode in that editor:

```lua
require("flume").setup({ schema = "dusk", dev = true })
```

Save a Lua file under `lua/` or run `:FlumeReload` to reload only this editor. See `:help flume-dev`
([online](../doc/flume.txt)) for scope and error recovery. The checks don't require `dev`.

**Use `:FlumeSync` only when you want to switch shared themes too.** With `dev = true`, it reloads
source and regenerates extras before sharing the current palette. Add a palette name to switch at
the same time. Without development mode, the command uses the bundled files.

## Edit and check

```sh
stylua --verify .
./scripts/check
```

StyLua formats Lua and verifies the resulting syntax tree. Check the
[formatting exclusions](../STYLE.md#formatting-and-lints) before formatting individual files.

`./scripts/check` checks formatting, whitespace, shell syntax and local documentation links. It runs
headless Lua and Python tests and compares generated files with their sources. Screenshot preflight
checks the recorded inputs and image dimensions without opening an interactive editor or capturing
new images.

## Regenerate palette artifacts

After changing palette roles or exporters:

```sh
nvim --headless --clean -c "lua dofile('scripts/generate-palette-manifest.lua')"
nvim --headless --clean -c "set rtp^=." -c "lua require('flume.compiler').compile_all({ activate = false })" -c "qa!"
```

The first command updates `docs/palette-manifest.md`. The second updates canonical extras without
switching shared themes. Inspect the generated diff and run `./scripts/check` again. Editor-local
overrides do not define committed exports.

## Optional shell checks

With ShellCheck and shfmt already installed:

```sh
shellcheck -s sh scripts/check examples/ansi.sh tests/snapshots/fixtures/*.sh
shfmt -d -i 2 scripts/check
```

These tools are optional and are not required or installed by the gate. The ANSI example and
snapshot scripts are exact rendering fixtures. Check them without rewriting their formatting or
output.

## Capture commands

The separate snapshot lane needs Python 3.11+ and a running local Docker-compatible runtime:

```sh
./scripts/snapshots test
./scripts/snapshots update
```

Run `test` to compare images without changing the baselines. Use `update` only for an intentional
change. It replaces images after the requested captures succeed. Review the result visually.

The first run downloads and builds the pinned environment. See
[Showcase](showcase.md#reproducible-integration-snapshots) to select scenes and read the report.
Skip both commands for editorial changes that leave capture inputs and visual claims unchanged.
