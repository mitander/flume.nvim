# Mira examples

Try `:colorscheme flume-mira` for a lighter background than Dusk without switching to a light
palette. Compare the mint strings in `main` with [Dusk's sage green](dusk.md#go).

[Install Flume](../../README.md#install) · [Compare palettes](../gallery.md) ·
[Why these colors?](../color-system.md#palette-direction)

[Go](#go) · [Working states](#diagnostics-and-working-states) · [Completion](#completion) ·
[LSP](#lsp) · [Integrations](#integrations) · [More languages](#more-languages)

## Go

[Compare palettes](../languages/go.md#mira) ·
[Why does my editor look different?](../gallery.md#why-does-my-editor-look-different)

![Mira Go syntax](../../assets/screenshots/mira/go.png)

## More languages

<details>
<summary>Rust, Python, TypeScript/TSX, Zig, Elixir and TOML</summary>

## Rust

[Compare palettes](../languages/rust.md#mira)

![Mira Rust syntax](../../assets/screenshots/mira/rust.png)

## Python

[Compare palettes](../languages/python.md#mira)

![Mira Python syntax](../../assets/screenshots/mira/python.png)

## TypeScript

[Compare palettes](../languages/tsx.md#mira)

![Mira TypeScript and TSX syntax](../../assets/screenshots/mira/tsx.png)

## Zig

[Compare palettes](../languages/zig.md#mira)

![Mira Zig syntax](../../assets/screenshots/mira/zig.png)

## Elixir

[Compare palettes](../languages/elixir.md#mira)

![Mira Elixir syntax](../../assets/screenshots/mira/elixir.png)

## TOML

[Compare palettes](../languages/toml.md#mira)

![Mira TOML syntax](../../assets/screenshots/mira/toml.png)

</details>

## Diagnostics and working states

Neovim diff panes with search matches, a selection and sample diagnostics.

![Mira diagnostics, selection, search, and diffs](../../assets/screenshots/selection/mira/go.png)

## Completion

Blink completion menu with suggestions from gopls.

![Mira completion menu](../../assets/screenshots/completion/mira/go.png)

## LSP

Tree-sitter with semantic tokens and hover signatures from gopls and ZLS. Diagnostics are hidden.
[Capture provenance and supported versions](../showcase.md#working-state-and-lsp-captures).

### Go with gopls

![Mira Go with gopls](../../assets/screenshots/lsp/mira/go.png)

### Zig with ZLS

![Mira Zig with ZLS](../../assets/screenshots/lsp/mira/zig.png)

## Integrations

[Configure your tools](../workflows.md#external-tools) or [set up lualine](../workflows.md#lualine).

Captured in Ghostty on Linux, not macOS or Kitty. Pi and OpenCode use synthetic offline sessions.

### Lualine

![Mira with the Flume lualine theme](../../assets/screenshots/lualine/mira/go.png)

### Neo-tree

![Mira Neo-tree sidebar with icons and Git state](../../assets/screenshots/neotree/mira/go.png)

### Terminal apps

![Mira Tmux](../../assets/screenshots/integrations/tmux/mira.png)
![Mira LSD](../../assets/screenshots/integrations/lsd/mira.png)
![Mira OpenCode](../../assets/screenshots/integrations/opencode/mira.png)
![Mira Lazygit](../../assets/screenshots/integrations/lazygit/mira.png)
![Mira fzf](../../assets/screenshots/integrations/fzf/mira.png)
![Mira Delta](../../assets/screenshots/integrations/delta/mira.png)
![Mira Pi](../../assets/screenshots/integrations/pi/mira.png)

Matching configuration files:

| Integration | Mira configuration                                       |
| ----------- | -------------------------------------------------------- |
| Ghostty     | [Theme](../../extras/ghostty/flume-mira)                 |
| Kitty       | [Theme](../../extras/kitty/flume-mira.conf)              |
| Tmux        | [Theme](../../extras/tmux/colors-mira.conf)              |
| LSD         | [Colors](../../extras/lsd/colors-mira.yaml)              |
| OpenCode    | [Theme](../../extras/opencode/flume-mira.json)           |
| Lazygit     | [Theme](../../extras/lazygit/flume-mira.yml)             |
| fzf         | [Options](../../extras/fzf/flume-mira.opts)              |
| Delta       | [Configuration](../../extras/delta/flume-mira.gitconfig) |
| Pi          | [Theme](../../extras/pi/flume-mira.json)                 |
