# Flume color system

In the [Go example](languages/go.md), `Drain` uses the name `items` four times in three lines:

```go
items := q.items
q.items = nil
return items
```

Which `items` did we just set to `nil`? Follow the accent. It marks the field on the right of the
first line and the left of the second. The local stays in the ordinary text color. That's the slice
`Drain` returns, even though the queue is now empty.

Flume colors names by role. Leaving locals alone gives the field accent room to do its job.

## Palettes, roles and themes

A **palette** assigns colors to named **roles** such as `syntax_function`, `selection_bg` and
`error`. The `schema` option selects a palette: Dusk, Opal, Mira or Mesa.

Neovim highlight groups and external **themes** map these roles to each application's UI. Roles
are independent of terminal color slots. Changing ANSI red doesn't change the error color.

The [palette manifest](palette-manifest.md) lists exact role values and tested contrast pairs.

## Palette direction

Compare the [Go previews](languages/go.md) twice. First look at the empty space to the right of
the code. Which background would you want to fill your screen? Then look at the body of `Push`.
The same names get accents in every palette, but they stand out to different degrees.

**[Dusk](themes/dusk.md)** uses a dark violet background. Amber types and coral literals contrast
with blue calls and sage strings. Tags and attributes share the function blue, so it needs to stay
readable across a whole block of markup.

**[Mira](themes/mira.md)** is lighter than Dusk. The background leans blue-violet, but the text
is nearly neutral. Look at `append(q.items, item)`. The blue in `append` picks out the call. Give
`q` and `item` a little of that blue and the call has less to set it apart. Repeat that tint on
every local in the file and blue starts to look like the color of the text itself.

Mint strings stand apart from sky-blue calls, and peach literals from honey types. Comments and
ordinary punctuation stay gray and meet the contrast target even on diffs. Raised surfaces,
cursor lines, statuslines and active rows stay close to the background. Coral-red errors and gold
warnings stand out against it. Focus and information use a separate teal.

In both dark palettes, ANSI colors and file icons can carry more color than the code. Review them
in terminal output, picker icons and exported diffs rather than matching their RGB values to syntax
or diagnostic colors.

**[Opal](themes/opal.md)** uses a light lilac background. Deep apricot keeps types distinct from
copper numbers and booleans. The cursor line and active list rows share a cool lilac fill.
Statuslines use a quieter background and mark the active pane with the foreground. Warnings have a
separate yellow fill.

Compare the panes in [Opal's diff and selection](themes/opal.md#diagnostics-and-working-states).
In the diff, you can read the change from `Hello` to `Welcome` without losing the green of the
string or the blue of `Sprintf`. A selection has a different job. You want to see exactly how much
you're about to replace. In the bottom pane, one light text color on a dark fill ties the comment
and function signature together. Even the search underline on `greeting` survives.

**[Mesa](themes/mesa.md)** uses cool mineral gray to keep the warmth of ochre types out of the
background. The cursor line and hover rows are slightly darker, followed by the active statusline
and current picker row. Comments stay readable on both surfaces. Darker line numbers preserve
gutter contrast. Literals and special punctuation, including TSX tag delimiters, share a clay
accent independent of diagnostics, success and focus colors.

### Review a palette change

All four palettes share the same provider mappings and contrast targets. A type can clear the
4.5:1 target against the background and still drown out the calls when it appears a dozen times.
Compare the [same file in all four palettes](gallery.md). Check a stretch of declarations as well
as code with plenty of strings. If the parser identified the types correctly, adjust the palette
rather than reclassifying them.

Light palettes are not inverted dark palettes. Pale backgrounds leave less room for a lighter
selection or diff fill, so they need dark text and deliberately chosen foreground/background pairs.
Dark palettes have more room for pastel syntax, but their ordinary text still does not need to be
white. The roles stay consistent while the RGB values and contrast relationships change.

Keep each palette's visual identity stable. Before v1.0, individual colors may change to address
readability, accessibility, mapping or visual balance problems. Show the problem by comparing the
same scene before and after the change, then check an unrelated scene for regressions. Keep the
original if the difference is only a preference. Record significant visual changes in the
[changelog](../CHANGELOG.md).

## Principles

1. **Quiet foundation.** Surfaces stay close in luminance so the editor recedes behind the code.
2. **Semantic color.** Diagnostics, diffs, matches, and syntax use named roles rather than terminal
   color slots.
3. **Controlled saturation.** Stronger color marks state or structure; ordinary identifiers remain
   neutral.
4. **Stable hierarchy.** Color families keep the same meaning across Tree-sitter, LSP, plugins, and
   generated extras.
5. **Palette identity.** A palette may change hue and chroma without changing provider role
   assignments or surface hierarchy. Balance repeated syntax in complete files, not just swatches.
6. **Explicit contrast.** Syntax text targets 4.5:1 on the canvas, cursor line, raised surfaces, and
   diff surfaces. Selected text uses a separate pair targeting 4.5:1; its fill targets 3:1 against
   the canvas and raised surfaces. Menu text, diagnostic virtual text, and filled labels also target
   4.5:1. Focused, state-bearing boundaries target 3:1. Decorative separators remain intentionally
   quieter and do not carry state by color alone.

## Layers

### Surfaces and text

`bg`, `surface`, and `surface_alt` establish depth. `element_active` is a quiet active-control
surface that retains syntax inks. `selection_bg` and `selection_fg` form a stronger pair for Visual
selection, completion selection, command-line menus, and terminal selection. These states replace
the original text color; they do not require brighter syntax throughout the palette.

Lazygit active rows use `element_active` with `selectedLineFgColor: ["default"]`, retaining filename
and Git-status inks. Do not put `selection_fg` on that quiet surface.

`text` and `fg` are primary inks. `muted` renders readable secondary content, including hidden and
ignored filenames, fold controls, inactive status text, inlay hints, code lenses and exported
metadata such as inode numbers. `placeholder` is for decoration or intentionally suppressed content,
not filenames. `on_accent` is reserved for text rendered on a filled accent or state color.

Line numbers are navigation text. `line_number` and the staged GitSigns inks that replace it target
4.5:1 on the canvas. Whitespace markers stay quieter so enabling `list` doesn't give every space
the weight of a digit.

### Semantic states

`error`, `warning`, `success`, `info`, and `match` describe application state. `diff_add`,
`diff_change`, and `diff_delete` describe version-control state. Their default values may share hues
with ANSI colors, but users can override them independently. `diff_text_bg` marks changed words
while retaining syntax foregrounds. It is distinct from `diff_change_bg` and does not consume an
ANSI ink.

Delta and Lazygit's Delta pager retain ANSI syntax inks on `diff_add_bg`, `diff_delete_bg`,
`diff_add_emphasis`, and `diff_delete_emphasis`. These fills target 4.5:1 with ordinary terminal
text and ANSI slots 1–7 and 9–15. Slots 0 and 8 remain specialized black/decorative inks, not the
syntax foreground contract. Changed words are also underlined because light palettes leave little
luminance room for a stronger fill. OpenCode's add/delete labels appear on the canvas. Its brighter
diff signs, body text and retained syntax inks are checked on the actual diff fills.

Search uses `match` text on `warn_bg`, with an underline. Current matches use bold, underlined
`text` on `diff_text_bg`. Visual selection replaces both the foreground and background while
retaining the search underline.

### Syntax

| Family    | Roles                                                                   |
| --------- | ----------------------------------------------------------------------- |
| Neutral   | `syntax_primary`, `syntax_comment`, `syntax_doc_comment`                |
| Structure | `syntax_function`, `syntax_type`, `syntax_keyword`, `syntax_namespace`  |
| Values    | `syntax_string`, `syntax_boolean`, `syntax_constant`, `syntax_property` |
| Detail    | `syntax_attribute`, `syntax_special`, `syntax_punctuation*`             |

In `q.items = nil`, the [Go test case](../scripts/check-highlights.lua) expects `@property` on
`items`. The [editor mapping](../lua/flume/init.lua) gives `@property` the `syntax_property` role.
Each [palette](../lua/flume/palette.lua) supplies its color. The [palette tests](../tests/palette.lua)
check the field color against the changed-word background in a diff. To check whether the Go queries
actually emit `@property`, [run the parser check](#verify-language-highlighting).

Comments and documentation share a quiet gray so long blocks of prose recede behind code.
Both roles still target 4.5:1 on the canvas, cursor line, raised surfaces and diffs. In Mesa,
changed words use a paler blue than the surrounding rose-gray line. This keeps edits inside a
comment readable without darkening every comment in the buffer.

Named constants use `syntax_constant`, sharing the neutral `syntax_primary` ink in every palette.
Uppercase identifiers remain distinguishable without competing with function calls. Numbers,
booleans, and built-in constants retain `syntax_boolean`; tags and symbol literals use
`syntax_special` to preserve their accent independently of named constants.

#### When Tree-sitter and a language server disagree

Put the cursor on a name and run `:Inspect` to see what each provider reported. A language server
can tell a type parameter from a named type. For a field, Tree-sitter's `@property` can be more
precise than a server's `variable` token. Flume leaves that broad token uncolored so the field
keeps its accent.

**Calls and types**

- Constructors use `syntax_type`; they create typed values rather than behaving like ordinary
  functions. TypeScript and TSX `new` expressions share this rule. JSX component and native-element
  names retain their tag captures instead of recoloring every TSX constructor as a tag. Nongeneric
  Go factory calls named `New...` or `Make...` remain ordinary functions, despite the query's
  naming-based constructor capture. Parser-only Go highlighting cannot always distinguish generic
  function calls from type conversions: the pinned grammar parses the `NewQueue[string]` call in
  `examples/flume.go` as a type conversion and emits `@type` for `NewQueue`. Retain that type-role
  fallback rather than guessing symbol identity from the name. LSP function tokens still use the
  function role. Composite literals retain their type captures.
- LSP `typeParameter` tokens use each palette's neutral identifier ink, distinguishing a parameter
  such as `T` from a named type such as `Box` without adding another accent family. This is not
  literal white or a comment-like dimming rule. Parser-only highlighting retains the type capture
  when its queries cannot distinguish parameters from named types. Do not guess symbol identity
  from names.

**Receivers, values and namespaces**

- Receiver captures for Rust `self`, Python `self`/`cls`, Lua `self`, and TypeScript/TSX
  `this`/`super` use neutral identifier ink. The TypeScript queries also place built-in object
  references in this family. More specific call, property and module captures still win. Literal
  captures remain accented, and other languages keep their existing built-in-variable fallback.
- Enumeration members remain `syntax_constant` by default because most language servers model them
  as values. A language-qualified override may use `syntax_type` when a server also uses that token
  for constructors, as rust-analyzer does for enum variants.
- Modules and namespaces use `syntax_namespace`, a cooler, more muted rose than fields. In Rust’s
  `fmt::Debug::fmt`, the first `fmt` stands apart from both the warm type and the blue call.
  In `error: io::Error`, the module `io` is lighter than the field `error` in Dusk and Mira and
  darker in Opal and Mesa. In Go, gopls can distinguish the package in `codec.Decode()` from the
  local receiver in `decoder.Decode()` and the field in `client.Codec.Decode()`. Tree-sitter alone
  can leave the package qualifier neutral. Keep fixes for inaccurate server tokens specific to the
  language.
- Broad LSP variable tokens defer to Tree-sitter, which can distinguish calls, members, and other
  syntactic roles more precisely. Readonly and static modifiers do not turn ordinary bindings or
  fields into constants. Python namespace tokens also defer because some servers apply them to
  imported modules, classes, and callables alike.

**Keywords and macros**

- Import keywords such as `use`, `from` and `import` follow the color and style of other keywords,
  as does legacy `Include`. In `use std::io`, only `use` takes the keyword style. Word-like
  operators follow punctuation. Preprocessor directives, including legacy `PreProc`, `Define`
  and `PreCondit`, follow attributes.
- Macro names use the function family across legacy syntax, Tree-sitter, and LSP. Rust's query
  extension gives macro names and their `!` the function role even when upstream queries also mark
  them as exceptions or debugging forms. Genuine keywords such as `try` keep keyword ink. The
  Flume-specific capture leaves upstream mappings intact under other colorschemes. String escapes
  use the special family, matching `SpecialChar`.

These mappings keep keyword-heavy languages from collapsing into one dominant hue.

Exact group overrides remain available for further language-specific exceptions. Such exceptions
should correct a parser or language-server mismatch, not establish a new language-specific color
system.

Language-qualified highlight corrections live in `lua/flume/languages/`, one file per language, so
both role and style choices remain independently reviewable. `queries/rust/highlights.scm` owns the
macro-only capture precedence correction. The set covers Go factory calls, Lua table constructors,
Python namespaces, Rust enum constructors, receiver captures, and Zig's legacy built-in fallback.
ZLS namespace tokens use the generic namespace role. Languages represented correctly by the generic
Tree-sitter and LSP groups should not receive an empty override file.

### Integration colors

Plugin integrations must resolve visible colors through semantic roles instead of accepting
plugin-provided named colors. Actions and key bindings use `accent`; descriptions and secondary
metadata use `muted`; search matches use `match`; retained-ink active rows use `element_active`;
explicit selected text uses the `selection_fg` / `selection_bg` pair; success and version-control
state use their corresponding semantic roles. This prevents light-mode defaults such as fzf-lua's
`MediumSpringGreen` from leaking into any schema.

Pi keeps successful tool results on the neutral `surface` and pending tools on `surface_alt`.
Failures retain their tinted error panel. Routine success should not turn a transcript into large
green blocks or borrow version-control addition fills.

### File icon colors

`icon_neutral`, `icon_red`, `icon_copper`, `icon_orange`, `icon_yellow`, `icon_green`, `icon_cyan`,
`icon_blue`, `icon_purple`, and `icon_pink` provide stable file-icon hue families. Every palette
defines these roles explicitly, independently of syntax and ANSI slots. Light palettes keep gold,
orange and copper separate. Copper is redder and darker than orange, giving an earthy rust ink its
own family without changing brighter orange icons. Dusk and Mira retain softer shades of those same
families.

Flume assigns ink, not artwork. The [devicons role map](../lua/flume/devicon_roles.lua) maps
recognized nvim-web-devicons identities to palette roles. Rust uses copper, Lua purple and Python
blue. Changing a provider's Rust glyph does not change its ink. Unknown identities keep their
provider colors. File status belongs to a separate indicator, not a second file-type palette.

Neovim's opt-in adapter updates provider RGB and highlights together because fzf-lua caches RGB
across same-background palette switches. Leaving Flume releases its colors. The provider keeps its
glyphs and indexed terminal colors throughout.

Consumers that combine a glyph and an RGB value in the same entry can resolve their own file maps
against the `icon_*` roles in the [semantic palette](semantic-export.md). Flume does not supply
those maps or a font. lsd colors its icon with its filename rather than taking independent RGB.

Icon inks target 3:1 on the canvas, raised surfaces, cursor line, and retained-ink active rows. Keep
a filename or distinct glyph alongside color. Strong selections that replace foregrounds should use
`selection_fg` instead. The manifest records canvas and active-row contrast pairs. Tests also
preserve hue ranges, copper/orange hue and luminance separation, and separation between gold/orange
and blue/cyan. These checks prevent family collapse, but do not establish perceptual distinction for
every viewer or renderer. Review glyphs at actual picker size, together with filenames and selected
rows, across all palettes. Hundreds of file types cannot each have a unique hue. Distinct glyphs and
coherent identity families matter more than making every icon colorful.

### Terminal colors

`black` through `bright_white` are the sixteen ANSI slots. They are terminal primitives, not
diagnostic or diff roles. The explicit `dim_*` values provide quieter ANSI-related inks, including
staged GitSigns.

## Invariants

- Palette values are explicit `#RRGGBB` colors.
- Semantic state highlights do not consume ANSI roles directly.
- `on_accent` is never made transparent.
- Global `overrides` are applied after the base palette resolves.
- The selected `schema_overrides[schema]` are applied after global overrides.
- User `highlights` are applied last and therefore win.
- Generated extras compile from the canonical palette, not editor-local overrides.
- Customization uses exact role overrides, not global saturation or chroma transforms.
- Contrast tests cover default opaque palettes. Transparency, user overrides, and terminal opacity
  require review against the actual rendered background.

## Verify language highlighting

To find out which capture `NewQueue` actually gets, run the parser check. It opens Zig, Rust,
Python, TypeScript, TSX, Go and Elixir files from `examples/` and checks both the captures and their
resolved colors in all four palettes. Smaller examples, including Lua, isolate receivers,
constructors, bindings and generic fallbacks.

Install the corresponding parsers and queries, then run from the repository root:

```sh
FLUME_TS_RUNTIME=/path/to/treesitter-runtime \
    nvim --headless --clean -c "lua dofile('scripts/check-highlights.lua')"
```

Replace the example path with a runtime containing `parser/` and `queries/`. This lane does not run
language servers or replace the parser-free `./scripts/check` gate.

With Go and gopls installed, separately check real semantic tokens:

```sh
nvim --headless --clean -c "lua dofile('scripts/check-semantic-tokens.lua')"
```

This uses a private Go module, home and caches with dependency and toolchain downloads disabled.
It checks generic declarations and references against named-type, function, factory-call and
literal controls in every palette. Field tokens vary across gopls versions: older versions can
emit broad variable tokens that defer to the parser roles. This check observes gopls tokens and
their resolved highlights, not rendered pixels or other language servers. The pinned snapshot
environment runs both checks.

To check Rust, use Neovim 0.11+ with the Rust parser and queries, `rust-analyzer` on `PATH`,
Cargo and an installed Rust toolchain with `rust-src`:

```sh
FLUME_TS_RUNTIME=/path/to/treesitter-runtime \
    nvim --headless --clean -i NONE -c "lua dofile('scripts/check-rust-roles.lua')"
```

This separate native check reads Neovim’s rendered cells before attaching rust-analyzer and after
it resolves the fixture. It checks prelude constructor, associated constant and struct ink in every
palette. It does not require provisional tokens emitted during indexing to match the final ones.

For other LSP-backed checks, open the same fixtures with the relevant server and use `:Inspect`. Inspect
semantic token modifiers as well as their base types.

| Language         | Expected distinction                                                                                                                             |
| ---------------- | ------------------------------------------------------------------------------------------------------------------------------------------------ |
| Zig              | Tree-sitter treats `std` as a variable at the call site and `debug` as a member. ZLS can resolve both as namespaces; `print` remains a function. |
| Rust             | Prelude variants use type ink with or without rust-analyzer. Associated constants such as `u32::MAX` use neutral constant ink.                   |
| Python           | Types and constructors use the type role; methods and members remain distinct. Pyright may provide no semantic tokens.                           |
| TypeScript / TSX | Ordinary `const` bindings stay neutral. Namespace tokens use the namespace role; component tags keep their tag role.                             |
| Go               | Fields use the property role, methods use the function role, and gopls can resolve package qualifiers as namespaces.                             |
| Elixir           | Module aliases, function calls, atoms, and ordinary variables use distinct roles.                                                                |

Do not infer live highlighting from hand-assigned screenshot colors. Canonical
[captures](showcase.md) use actual Tree-sitter queries and record their runtime.

## Regenerate the manifest

After changing `lua/flume/palette.lua`, regenerate the exact roles and contrast pairs from the
repository root:

```sh
nvim --headless --clean -c "lua dofile('scripts/generate-palette-manifest.lua')"
```

This updates `docs/palette-manifest.md`. Run `./scripts/check` to verify it matches the palette
source.
