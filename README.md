<p align="center">
  <img src="assets/flume.svg" alt="Flume" width="260">
  <br><br>
</p>

Flume is a Neovim colorscheme inspired by
[Jonathan Zawada's artwork for Flume](https://zawada.art/work/flume-skin/). It has two dark and two
light palettes, with optional matching themes for your terminal and developer tools.

In the [Go preview](docs/languages/go.md), `items := q.items` uses the same name twice. Only the
field gets an accent. Flume keeps ordinary variables neutral so you can pick out fields, functions
and types as you scan a file.

![Opal, Mesa, Mira, and Dusk in a cascading palette showcase](assets/screenshots/showcase.png)

[Compare the palettes](docs/gallery.md) · [Why these colors?](docs/color-system.md)

> [!NOTE]
> Before v1.0, palette colors may change between releases to improve contrast, readability and
> visual balance. To keep your current colors, [pin a release](#choose-a-version).
>
> Feedback and palette requests are welcome.
> [Open an issue](https://github.com/mitander/flume.nvim/issues) with a screenshot or example if you can.

## Install

You'll need Neovim 0.9+ and a true-color terminal. Add this to your
[lazy.nvim](https://github.com/folke/lazy.nvim) configuration:

```lua
{
    "mitander/flume.nvim",
    version = "*",
    lazy = false,
    priority = 1000,
    config = function()
        vim.opt.termguicolors = true
        require("flume").setup({ schema = "dusk" })
    end,
}
```

Install the plugin and restart Neovim. Run `:echo g:colors_name`. You should see `flume-dusk`.
`setup()` applies the theme, so you don't need a separate `:colorscheme` call.

With another plugin manager, select a release tag and put the two lines inside `config` in your
`init.lua` after the plugin loads.

## Usage

Switch to Opal in the current editor:

```vim
:colorscheme flume-opal
```

To start Neovim with Opal, set `schema = "opal"` in `setup()`. Neither change switches your
terminal. To have it follow along, [set up a shared theme](#external-themes).

Tree-sitter parsers and language servers are optional. Flume colors their output but doesn't install
them. If a name [looks different from the gallery](docs/gallery.md#why-does-my-editor-look-different),
put the cursor on it and run `:Inspect` to see which highlights apply.

## Palettes

Use the short name in `schema` and the `flume-` prefix with `:colorscheme`.

| Palette                     | Background           | Color direction                                                  |
| --------------------------- | -------------------- | ---------------------------------------------------------------- |
| [Dusk](docs/themes/dusk.md) | Violet dark          | Amber types, blue functions, purple keywords and rose-red fields |
| [Opal](docs/themes/opal.md) | Lilac-tinted light   | Apricot types, clear blue calls, violet keywords and vivid berry fields |
| [Mira](docs/themes/mira.md) | Lifted blue-violet dark | Matte honey types, sky-blue calls, lavender keywords and mint strings |
| [Mesa](docs/themes/mesa.md) | Mineral-gray light   | Ochre types, deeper violet keywords, petrol-blue calls and jade strings |

[Compare by language](docs/gallery.md#browse-by-language) · [Palette design](docs/color-system.md#palette-direction)

## Choose a version

The example above uses `version = "*"`. When you update through lazy.nvim, you get tagged releases
rather than every change on `master`. The [changelog](CHANGELOG.md) describes the color changes.

**Keep specific colors.** Replace `version = "*"` with an exact tag, for example `tag = "v0.3.0"`
to keep the v0.3.0 colors.

**Try unreleased changes.** Replace `version = "*"` with these fields:

```lua
version = false,
branch = "master",
```

**Switch an existing installation to releases.** Without a release constraint, lazy.nvim keeps
following your configured branch. If you're ahead of the latest tag, switching can take you back to
an older version. Read that release's documentation first. Set `version = "*"`, remove any explicit
`branch`, `tag` or `commit` override and run `:Lazy update flume.nvim`.

Upgrading an older configuration? `:help flume-migration` explains the compatibility entry
`colorscheme flume`, one-time option warnings and old extra paths
([online](doc/flume.txt)).

## Configuration

Each `setup()` call starts from the defaults. To try italic comments and a line number that follows
the palette's accent, replace the `setup()` call in the install example:

```lua
require("flume").setup({
    schema = "dusk",
    styles = { comments = { italic = true } },
    highlights = {
        CursorLineNr = function(colors)
            return { fg = colors.accent, bold = true }
        end,
    },
})
```

Run `:set cursorline number` to see the result. The function uses the active palette's accent.
See `:help flume-options` ([online](doc/flume.txt)) for transparency and other overrides.

## Integrations

### Neovim plugins

Flume defines highlight groups for supported plugins, including pickers, file trees, completion and
Git signs. Configure those plugins normally. They are not dependencies, and there is no extra
installation step for their highlights. See `:help flume-highlights` for the list.
For fzf.vim, use the [editor-local color recipe](docs/workflows.md#fzf-inside-neovim) to follow
colorscheme changes without copying hex values.

Lualine also has a named theme. Set `options = { theme = "flume" }` in your existing lualine
configuration. The theme follows palette changes. See `:help flume-lualine` for an example.

### External themes

Optional **extras** are theme files for Ghostty, Kitty, Tmux, LSD, OpenCode, Lazygit, Fish, fzf,
Delta and Pi. You can use a fixed palette or make configured applications follow a shared choice.
They are not required for the Neovim colorscheme.

Start with the [setup and reload table](docs/workflows.md#external-tools). Check the destination
first because `:FlumeInstallExtras` can replace existing symlinks. You still need to select the
theme in the application. If you already use v0.2 extras, follow the
[migration guide](docs/semantic-export.md#migration-from-checkout-owned-state) to relink them.

Once your applications are configured, switch this editor and publish the shared palette:

```vim
:FlumeSync mira
```

Check the application window. Flume requests reloads where supported, but you may need to reload
manually. [Ghostty still showing the old palette?](docs/workflows.md#ghostty)

By default, another open Flume editor switches to Mira too. A new editor still starts with its
configured palette. Set `follow_sync = true` to start with the shared choice, or set both
`follow_sync = false` and `watch_sync = false` to keep an editor independent.
See `:help flume-follow_sync`. External themes use default palette colors, not editor-local overrides.

## Troubleshooting

Start with `:checkhealth flume`. For unexpected colors, startup issues or an application that keeps
the old palette, see `:help flume-troubleshooting` ([online](doc/flume.txt)).

## Documentation

- [Gallery](docs/gallery.md): compare palettes on code, editor states and external tools.
- [Color system](docs/color-system.md): design ideas, role meanings and contrast targets.
- [External-tool recipes](docs/workflows.md): install, select and reload matching themes.
- [Help reference](doc/flume.txt): all options and commands.
- [Semantic export](docs/semantic-export.md): use Flume colors in another application.

<a id="contributing"></a>

## Development

Start with [Contributing](CONTRIBUTING.md) to prepare a change for review.

- [Find where a color comes from](docs/DESIGN.md) and check the [style guide](STYLE.md).
- [Load a checkout and regenerate themes](docs/DEVELOPMENT.md).
- [Choose checks for your change](docs/TESTING.md) or [reproduce a screenshot](docs/showcase.md).

## License

MIT. See [LICENSE](LICENSE).
