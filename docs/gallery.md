# Palette gallery

Start with the background. For a dark editor, compare Dusk's deep violet with Mira's lighter
blue-violet. For a light editor, try Opal's bright lilac next to Mesa's cooler gray.

Then look at the repeated `self.items` and `self.count` in `push` below. How much do you want the
fields to stand out? The [roles](color-system.md) stay the same whichever palette you pick.

[Install Flume](../README.md#install) · [Browse by language](#browse-by-language) ·
[Why does my editor look different?](#why-does-my-editor-look-different)

## Browse by palette

Each preview shows the same [Zig file](../examples/flume.zig). Open one to see selections, diffs,
completion menus and terminal apps in that palette.

### [Dusk](themes/dusk.md)

[![Dusk palette in Neovim](../assets/screenshots/dusk/zig.png)](themes/dusk.md)

### [Mira](themes/mira.md)

[![Mira palette in Neovim](../assets/screenshots/mira/zig.png)](themes/mira.md)

### [Opal](themes/opal.md)

[![Opal palette in Neovim](../assets/screenshots/opal/zig.png)](themes/opal.md)

### [Mesa](themes/mesa.md)

[![Mesa palette in Neovim](../assets/screenshots/mesa/zig.png)](themes/mesa.md)

## Browse by language

Pick a file to compare all four palettes. In Go, try following `items` through the three lines of
`Drain`.

[Go](languages/go.md) · [Rust](languages/rust.md) · [Python](languages/python.md) ·
[TypeScript/TSX](languages/tsx.md) · [Zig](languages/zig.md) · [Elixir](languages/elixir.md) ·
[TOML](languages/toml.md)

## Why does my editor look different?

**One name looks different.** Put the cursor on it and run `:Inspect`. The language previews use
Tree-sitter without a language server. Your parser or queries may differ, or a language server may
supply a more specific highlight. Compare [Go with and without gopls](languages/go.md#mira).

**The whole file looks different.** Check that `:echo g:colors_name` shows the palette you picked
and `:set termguicolors?` prints `termguicolors`. The [previews](showcase.md#canonical-editor-captures)
use an opaque background and JetBrains Mono in Ghostty on Linux. Your font, terminal and
transparency settings can change the result.

[Install Flume](../README.md#install) · [Configure external tools](workflows.md) ·
[Refresh screenshots](showcase.md)
