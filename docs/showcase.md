# Showcase production

Capture and compare the [gallery](gallery.md), integration and README images. Use a
[focused run](#focused-runs) for a single application, palette or scene.

Run commands from the repository root on macOS or Linux with Python 3.11+ and a running local
Docker-compatible runtime. The first run downloads and builds the pinned environment. Later runs
reuse it. Captures use isolated state and open no desktop windows. They need no Screen Recording or
Accessibility permissions. Capturing every scene can take several minutes.

## Reproducible integration snapshots

Compare fresh captures with the committed images:

```sh
./scripts/snapshots test
```

Open the temporary HTML report at the printed path. Compare the expected image, the fresh capture
and the image that highlights their differences. Even one changed pixel fails the comparison.
`test` never replaces an image or edits the baseline manifest.

The command freezes its inputs, runs native editor checks if you selected editor scenes, captures
the scenes and builds any images derived from them. Missing evidence, a different environment or a
failed capture also gives a nonzero exit status. CI runs the same command in a separate job and
keeps the report.

### If the comparison fails

- Start with `failure.json` for the stage, affected cases, exit status or exception and any paths
  rejected as unsafe.
- Check `capture/` for partial output from capture, manifest validation, composition or comparison.
  The runner keeps named regular files without following output symlinks. It keeps container stdout
  and stderr even if the case log never opened.
- For editor scenes, check `native.log` for parser, gopls semantic token and installed lualine
  results. If the run failed before that log opened, check `native-container.log`.

### Update the baselines

Once you've checked why the images changed, generate candidate baselines:

```sh
./scripts/snapshots update
```

`update` uses the same capture and composition path and publishes only after all requested captures
and compositions succeed. Review its before/after report and Git diff before committing. An update
is a candidate for review, not automatic visual approval.

Published images under `assets/screenshots/` are the baselines, not copies of a second image set.
`tests/snapshots/baselines/manifest.json` records their hashes, input fingerprints, dimensions,
renderer, and environment identity. Neovim images also have parser/state/server sidecars. Commit
changed images and metadata with the source change.

Publication is atomic per file, not across the whole matrix. The manifest is written last, so
interrupted image changes fail evidence checks. Rerun `update` to finish or restore the affected
files with Git. If only input provenance changes while pixels and environment stay identical,
interruption leaves valid evidence from the previous capture. Snapshot tests compare pixels and
environment, not input hashes; editor preflight additionally checks source provenance.

### Focused runs

Use `--app`, `--schema` and `--scene` to narrow a run. You can repeat filters. The two `test`
examples only compare images. The `update` examples replace the selected baselines:

```sh
./scripts/snapshots test --app fzf
./scripts/snapshots update --app delta --schema opal
./scripts/snapshots update --app neovim --scene neovim-hero-zig
./scripts/snapshots test --app neovim --scene neovim-completion-go
```

The Delta example replaces only Opal's capture. To rebuild the contact sheet, the runner combines
it with the verified Dusk, Mira and Mesa images already in Git. Those three keep their original
input fingerprints. The Zig example rebuilds the README composite. Use `neovim-zig` instead to
refresh the Tree-sitter-only gallery images without changing the hero.

Fingerprints cover more than one fixture, so an unrelated edit can leave older hashes on images
whose pixels haven't changed. If every record needs to reflect the finished source, run a full
update after the last fixture edit.

**If the environment changed, refresh all four palettes.** To combine images, the runner requires
the current build recipe digest and identical recorded environments, including render settings,
font checksums, Mesa version and geometry. Matching recipe hashes alone aren't enough.

Palette/exporter changes still need the generated-extra refresh described in the
[development commands](DEVELOPMENT.md#regenerate-palette-artifacts). App fixtures consume the
shipped exports, not editor-local overrides.

## Capture environment

Capture runs offline with an isolated home, read-only source, fixed fixtures, locale, fonts and
Linux amd64 tools. ARM Macs use the same binaries as CI. Two isolated capture containers run at a
time. Ghostty 1.3.1 renders on a private Xvfb display with Mesa software OpenGL. X11 pixels convert
directly to RGB PNG and compose through pinned Pillow, without intermediate YUV conversion. Tests
check exact RGB preservation and pixel equality.

The checksum-locked Linux Ghostty package comes from the community-maintained
`mkasberg/ghostty-ubuntu` release, not an official Ghostty binary. Linux captures do not qualify
macOS Ghostty or Kitty rendering, selection, tabs or live reload.

Tapes, fixtures, inventory, and composition live in `tests/snapshots/`. Its `Dockerfile` pins the
base image and Debian archive; `tools.json` locks release and grammar archives by checksum. Change
versions deliberately and refresh all affected baselines. `scripts/snapshots` is the only maintained
capture and composition entry point.

## Canonical editor captures

The palette comparison and README hero use the same Zig fixture. Every palette also has Go, Rust,
Python, TypeScript/TSX, Elixir, and TOML captures. They use real Neovim 0.12.5 Tree-sitter
highlighting, not manually colored tokens. Syntax scenes exclude diagnostics, Git state, menus,
notifications, and language servers.

The environment compiles grammars pinned by nvim-treesitter revision
`4916d6592ede8c07973490d9322f187e07dfefac`, with its matching queries and inherited queries. These
are capture dependencies, not requirements for using Flume. The runtime builds both standalone
TypeScript and TSX from the same locked grammar archive, so native checks cover both file types.
Each capture records parser revision/checksum, observed query fingerprints, fixture and theme
inputs, image checksum, and renderer identity. `theme_inputs_sha256` is one digest of the names and
hashes of `init.lua`, the canonical palette, all language highlight mappings, all repository query
extensions, and that palette's Ghostty export. Adding or removing a mapping or query also changes
the digest. This shared fingerprint deliberately invalidates every editor scene after a Rust query
edit, even Go. All mapping modules execute during setup, and the observed highlight-query list
alone does not cover injection or documentation dependencies. The digest avoids repeating the
shared file list in every sidecar, without claiming language-local dependencies. The separate
`queries` list still records the files reported by that scene's real parser, including inherited
queries.

Other rendering inputs include the shared editor fixture and launcher, tape, and scene-geometry
source. Integration scenes also fingerprint their named theme or sidebar/project fixture. Command
registration, reload and sync orchestration live separately in `commands.lua`, so changes to that
plumbing do not invalidate editor capture provenance. Changes to palette application or highlight
mapping still require new captures. Neovim itself reports readiness before Ghostty captures the
painted terminal state. The capture fixture reveals the real statusline location field only after
readiness. No preview label is added to the image.

| Palette | Appearance | Gallery                                               |
| ------- | ---------- | ----------------------------------------------------- |
| Dusk    | Dark       | [Languages, states, and integrations](themes/dusk.md) |
| Opal    | Light      | [Languages, states, and integrations](themes/opal.md) |
| Mira    | Dark       | [Languages, states, and integrations](themes/mira.md) |
| Mesa    | Light      | [Languages, states, and integrations](themes/mesa.md) |

### Typography and framing

Syntax gallery images live at `assets/screenshots/<schema>/<language>.png`. The Zig gallery and
hero use 112 columns × 32 rows. Other language examples and LSP scenes with hover use 100 × 48.
The Neo-tree scene uses 132 × 44.
Typography uses checksum-locked JetBrains Mono 2.304 from the
[Nerd Fonts 3.5.1 release](https://github.com/ryanoasis/nerd-fonts/releases/tag/v3.5.1). Its
`JetBrainsMono Nerd Font Mono` family preserves ligatures and supplies monospaced icons. Every
palette and app uses SemiBold, with real Bold, SemiBold Italic, and Bold Italic faces. Contact-sheet
labels use the same family. This capture choice does not change the user's terminal font. The hero
uses a 38-pixel em; compact editor scenes use a 24-pixel em. Ghostty's X11 point sizes are 28.5 and
18 at 96 DPI. Cell height increases by 12% and cell width by 2%. Capture checks the resolved font
files and fails on fallback. Neovim keeps mode-specific, non-blinking cursor shapes: block in Normal
mode, bar in Insert mode. Syntax specimens park the block cursor on whitespace to keep text
readable. Capture does not mask pixels or allow comparison tolerance. Ghostty explicitly uses native
sRGB alpha blending instead of Linux's `linear-corrected` default. This follows macOS's native
blending mode and avoids host-dependent rounding in the linear sRGB framebuffer path. Mesa llvmpipe
provides single-threaded software rendering. The manifest records blending, the renderer
environment, and the installed Mesa version. See
[Ghostty's alpha-blending modes](https://ghostty.org/docs/config/reference#alpha-blending).

Pinned Pillow adds padding, an understated title bar with three macOS-style buttons, no redundant
window-title text, and antialiased rounded corners. Frame padding, controls, titlebar, and corners
scale with captured width so they keep consistent proportions at a shared gallery display width.
Terminal pixels are never resized or filtered. The terminal background is opaque; only the outer
corners are transparent. Complete fixtures fit without scrolling. Gallery links embed the
full-resolution images.

Ghostty shapes ligatures and Nerd Font icons and renders diagnostic undercurls. One family and
weight across the portfolio keep font choice from becoming another palette-comparison variable.
Linux FreeType/OpenGL rasterization does not reproduce macOS CoreText/Metal pixels exactly. The
composed frame keeps native-style shading and generous padding, rather than capturing a desktop
window.

Syntax captures demonstrate Tree-sitter, not LSP semantic highlighting. Use the
[native language checks](color-system.md#verify-language-highlighting) to inspect provider roles
independently of screenshots. `scripts/preflight-screenshots.py` checks input and image provenance,
matching runtimes, and geometry for all 56 maintained editor captures, including lualine and
Neo-tree. Geometry is compared across palettes within each scene, not between different viewports.
`--states` limits validation to the 16 selection, completion and LSP captures. Its optional OCR checks
require Tesseract. The snapshot commands do not require host OCR tools.

## Working-state and LSP captures

[`states.go`](../examples/states.go) and [`states.lua`](../examples/states.lua) exercise Neovim's
real diff engine, changed-word surfaces, search, four fixture diagnostics with
signs/undercurls/virtual text, and Visual selection.

[`completion.go`](../examples/completion.go) and [`completion.lua`](../examples/completion.lua) show
a separate editing moment: gopls supplies `strings.TrimSpace` and `strings.TrimSuffix` candidates
for a partially typed call. Blink displays a completion menu and resolved, syntax-highlighted
documentation popup. Both windows use single-line borders, the theme's `Normal` background, and
`Visual` selection highlights. Blink is checksum-locked and uses its Lua matcher with binary
downloads disabled for offline capture. To run the example separately, set `FLUME_BLINK_RUNTIME` to
a Blink checkout. Capture requires server identity, observed candidates, nonempty documentation, and
rendered syntax highlights, not a hand-written list.

[`lsp-showcase.lua`](../examples/lsp-showcase.lua) attaches real gopls v0.16.2 or ZLS 0.16.0 to an
isolated workspace. Capture workspaces have stable paths inside each private container: ZLS includes
file URLs in hover content, and variable path lengths change the popup width. Go 1.23.2 and Zig
0.16.0 are pinned with those servers. Readiness requires observed semantic tokens and server hover
content. After hover, both Zig scenes request fresh semantic tokens because ZLS can initially mark
all three names in `std.debug.print` as variables. Capture waits for `std` and `debug` to resolve as
namespaces and `print` as a function. Each scene records token counts from that response.

Diagnostics are suppressed to isolate provider coloring. The hover shows the signature and
available documentation at a real call site. Sidecars identify server version, settings, executable
checksum, observed token counts, and hover content. These images do not qualify other server
versions or languages.

The lualine scene loads the real checksum-locked plugin with the named `flume` theme, with real
devicons. Its statusline uses the same palette as the editor. Its sidecar records the installed
plugin's theme selection, evaluated statusline text and applied lualine highlights after the first
refresh, rather than treating setup options alone as rendering evidence.

The Neo-tree scene loads the real checksum-locked plugin, Plenary, Nui, and nvim-web-devicons. Its
isolated project contains staged additions, modified files, and an untracked file. The sidebar
exercises file icons, directory colors, selection, indent guides, Git indicators, and
inactive-window surfaces. Its sidecar must include the observed sidebar lines. The `selected_file`
field names the requested fixture target. The icon and Git-status flags describe fixture configuration,
not independent assertions about every rendered indicator. No host repository or personal file names
appear.

| Palette | Selection and diagnostics                               | Completion                        | Tree-sitter + LSP                                                       |
| ------- | ------------------------------------------------------- | --------------------------------- | ----------------------------------------------------------------------- |
| Dusk    | [States](themes/dusk.md#diagnostics-and-working-states) | [Menu](themes/dusk.md#completion) | [Go](themes/dusk.md#go-with-gopls) · [Zig](themes/dusk.md#zig-with-zls) |
| Opal    | [States](themes/opal.md#diagnostics-and-working-states) | [Menu](themes/opal.md#completion) | [Go](themes/opal.md#go-with-gopls) · [Zig](themes/opal.md#zig-with-zls) |
| Mira    | [States](themes/mira.md#diagnostics-and-working-states) | [Menu](themes/mira.md#completion) | [Go](themes/mira.md#go-with-gopls) · [Zig](themes/mira.md#zig-with-zls) |
| Mesa    | [States](themes/mesa.md#diagnostics-and-working-states) | [Menu](themes/mesa.md#completion) | [Go](themes/mesa.md#go-with-gopls) · [Zig](themes/mesa.md#zig-with-zls) |

## Code examples

Sources live in `examples/`. They use each language's conventions rather than translating the same
exercise. The Rust owned-input envelope adapts Kuna's rejection pattern, the Zig queue adapts
Depthbound's bounded per-tick storage, and Python uses Flume's contrast-pair calculation. Go and
TypeScript provide self-contained queue and picker implementations. These are runnable adaptations,
not dependency-heavy excerpts loaded from other checkouts. No source imports a personal project or
reads live project data.

Specimens balance declarations, ordinary bindings, receivers, fields, calls, control flow, comments
and literals within a single viewport. Generic declarations and uses appear where they belong to
the implementation rather than being added to every language. Role coverage spans the examples;
no single file demonstrates every highlight group.

| Source                         | Mechanism                                                               |
| ------------------------------ | ----------------------------------------------------------------------- |
| [Go](../examples/flume.go)     | A bounded generic queue reports overflow and transfers its batch to the caller. |
| [Rust](../examples/flume.rs)   | A rejected generic input stays owned while Debug logs only the error.    |
| [Python](../examples/flume.py) | A validated color pair calculates contrast from linear-light luminance. |
| [TypeScript](../examples/flume.ts) | A generic picker resets selection when its visible items change.   |
| [TSX](../examples/flume.tsx)   | A React counter records undo history through functional updates.        |
| [Zig](../examples/flume.zig)   | A generic fixed-capacity queue rejects overflow without allocating.     |
| [Elixir](../examples/flume.ex) | A regex parser feeds a frequency-counting pipeline.                     |
| [TOML](../examples/flume.toml) | Illustrative preview-server configuration, not Flume configuration.     |

Go requires 1.22+, Python 3.10+, and Elixir 1.10+. Rust uses only the standard library. TSX requires
React and its TypeScript types. `zig run examples/flume.zig` prints `queued: { 40, 2 }` with Zig
0.16.0. `go run examples/flume.go` reports a full queue and then prints its retained batch.
`python3 examples/flume.py` reports the example color pair's contrast. Run `elixir tests/examples.exs`
to check the log parser. The native capture lane checks actual parser roles, not program execution.

## README composite

You don't need to take a desktop screenshot or run ImageMagick. The snapshot commands build and
check `assets/screenshots/showcase.png` with the pinned version of Pillow. The 2800 × 1720 image
layers the Opal, Mesa, Mira and Dusk Zig captures over the original artwork, with Dusk in front.
The source images in `assets/screenshots/hero/<schema>/zig.png` use Tree-sitter and ZLS. The hero
requests hover documentation to check server readiness but never opens the popup. It keeps the
same cursor position and palette-specific filename as the syntax gallery.
Pillow preserves colors, rounded corners and aspect ratios. Each window fits both dimensions so
its statusline stays in the frame.

## Integration contact sheets

Each contact sheet shows the same real application fixture and geometry across all four palettes.
The short fzf, LSD and Tmux fixtures use 16-row viewports instead of mostly empty windows. Pi and
OpenCode restore synthetic offline sessions without model calls, credentials, extensions, plugins or
personal configuration. Their UI is real.

OpenCode's fixture covers basic Markdown layout, emphasis, inline code, core UI colors and a
completed text-file edit through its real diff component. The code fence is plain code. It does not
qualify OpenCode's asynchronous syntax parser or heading/link styles. Real language-parser coverage
belongs to the Neovim scenes.

| Integration | Exercised surface                                                                                                 |
| ----------- | ----------------------------------------------------------------------------------------------------------------- |
| Tmux        | Teal session identity, lilac active window, muted inactive windows and state inks                                                                       |
| LSD         | File types, permissions, sizes, dates, symlinks, and Git state                                                    |
| OpenCode    | Core UI colors, Markdown emphasis, inline code, plain code and a real text-file edit diff from an offline session |
| Lazygit     | Repository files and add/change/delete diff state                                                                 |
| fzf         | Search, current item, and multi-selection                                                                         |
| Delta       | Added/changed/deleted diff lines and line numbers                                                                 |
| Pi          | Markdown, code, thinking, and successful/failed tool results                                                      |

The capture environment pins Lazygit 0.66.2, which supports `selectedLineFgColor` and the
exported Delta diff renderer. For exporter changes, also run the
[native installed-link check](TESTING.md#lazygit-selected-rows): a screenshot alone cannot prove
that loading the theme preserves published bytes.

The palette galleries embed each app's snapshot. Each integration directory also contains
`contact-sheet.png`, generated and tested from its four raw captures.

Ghostty and Kitty exports retain configuration-contract checks for syntax, settings, ANSI slots, and
exact canonical colors. Captures also exercise Ghostty's Linux renderer, but not its selection,
tabs, or live reload. Use the [native-theme trial](TESTING.md#native-theme-qualification) for an
isolated manual check of those behaviors, native Kitty rendering and Pi's live theme reload. It does
not update screenshot baselines or exercise Ghostty's global reload adapter.

Historical hierarchy comparisons retain their inputs in
[capture metadata](../assets/screenshots/hierarchy/metadata.json). They are archived evidence, not
maintained showcase assets regenerated by this pipeline. Exact role values and contrast pairs belong
to the [palette manifest](palette-manifest.md), not screenshot comparison tables.
