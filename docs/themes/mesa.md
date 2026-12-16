# Mesa examples

Try `:colorscheme flume-mesa` for a cooler gray background than Opal, with ochre types,
petrol-blue calls and jade strings.

[Install Flume](../../README.md#install) · [Compare palettes](../gallery.md) ·
[Why these colors?](../color-system.md#palette-direction)

[Go](#go) · [Working states](#diagnostics-and-working-states) · [Completion](#completion) ·
[LSP](#lsp) · [Integrations](#integrations) · [More languages](#more-languages)

## Go

[Compare palettes](../languages/go.md#mesa) ·
[Why does my editor look different?](../gallery.md#why-does-my-editor-look-different)

![Mesa Go syntax](../../assets/screenshots/mesa/go.png)

## More languages

<details>
<summary>Rust, Python, TypeScript/TSX, Zig, Elixir and TOML</summary>

## Rust

[Compare palettes](../languages/rust.md#mesa)

![Mesa Rust syntax](../../assets/screenshots/mesa/rust.png)

## Python

[Compare palettes](../languages/python.md#mesa)

![Mesa Python syntax](../../assets/screenshots/mesa/python.png)

## TypeScript

[Compare palettes](../languages/tsx.md#mesa)

![Mesa TypeScript and TSX syntax](../../assets/screenshots/mesa/tsx.png)

## Zig

[Compare palettes](../languages/zig.md#mesa)

![Mesa Zig syntax](../../assets/screenshots/mesa/zig.png)

## Elixir

[Compare palettes](../languages/elixir.md#mesa)

![Mesa Elixir syntax](../../assets/screenshots/mesa/elixir.png)

## TOML

[Compare palettes](../languages/toml.md#mesa)

![Mesa TOML syntax](../../assets/screenshots/mesa/toml.png)

</details>

## Diagnostics and working states

Neovim diff panes with search matches, a selection and sample diagnostics.

![Mesa diagnostics, selection, search, and diffs](../../assets/screenshots/selection/mesa/go.png)

## Completion

Blink completion menu with suggestions from gopls.

![Mesa completion menu](../../assets/screenshots/completion/mesa/go.png)

## LSP

Tree-sitter with semantic tokens and hover signatures from gopls and ZLS. Diagnostics are hidden.
[Capture provenance and supported versions](../showcase.md#working-state-and-lsp-captures).

### Go with gopls

![Mesa Go with gopls](../../assets/screenshots/lsp/mesa/go.png)

### Zig with ZLS

![Mesa Zig with ZLS](../../assets/screenshots/lsp/mesa/zig.png)

## Integrations

[Configure your tools](../workflows.md#external-tools) or [set up lualine](../workflows.md#lualine).

Captured in Ghostty on Linux, not macOS or Kitty. Pi and OpenCode use synthetic offline sessions.

### Lualine

![Mesa with the Flume lualine theme](../../assets/screenshots/lualine/mesa/go.png)

### Neo-tree

![Mesa Neo-tree sidebar with icons and Git state](../../assets/screenshots/neotree/mesa/go.png)

### Terminal apps

![Mesa Tmux](../../assets/screenshots/integrations/tmux/mesa.png)
![Mesa LSD](../../assets/screenshots/integrations/lsd/mesa.png)
![Mesa OpenCode](../../assets/screenshots/integrations/opencode/mesa.png)
![Mesa Lazygit](../../assets/screenshots/integrations/lazygit/mesa.png)
![Mesa fzf](../../assets/screenshots/integrations/fzf/mesa.png)
![Mesa Delta](../../assets/screenshots/integrations/delta/mesa.png)
![Mesa Pi](../../assets/screenshots/integrations/pi/mesa.png)

Matching configuration files:

| Integration | Mesa configuration                                       |
| ----------- | -------------------------------------------------------- |
| Ghostty     | [Theme](../../extras/ghostty/flume-mesa)                 |
| Kitty       | [Theme](../../extras/kitty/flume-mesa.conf)              |
| Tmux        | [Theme](../../extras/tmux/colors-mesa.conf)              |
| LSD         | [Colors](../../extras/lsd/colors-mesa.yaml)              |
| OpenCode    | [Theme](../../extras/opencode/flume-mesa.json)           |
| Lazygit     | [Theme](../../extras/lazygit/flume-mesa.yml)             |
| fzf         | [Options](../../extras/fzf/flume-mesa.opts)              |
| Delta       | [Configuration](../../extras/delta/flume-mesa.gitconfig) |
| Pi          | [Theme](../../extras/pi/flume-mesa.json)                 |
