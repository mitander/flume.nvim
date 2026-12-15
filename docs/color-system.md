# Flume color system

A line of code can contain a function, a type, several variables and a field access. Giving every
name a different color adds activity, but does not necessarily explain the line. Flume reserves
color for a few recurring distinctions and leaves ordinary identifiers neutral.

Consider this Go fragment:

```go
func findUser(id int) User {
    return users[id]
}
```

The function name and types use different color families. Keywords mark the control structure. `id`
and `users` stay in the ordinary text color. You can follow the names without every repeated
variable adding another accent. The [Go gallery](languages/go.md) shows the same idea in context.

The same restraint applies outside code. A diagnostic or selection needs to be noticeable without
requiring the rest of the editor to become brighter. Backgrounds, ordinary text and state colors
therefore have different jobs.

## Palettes, roles and themes

A **palette** is a complete named set of colors: Dusk, Opal, Mira or Mesa. The Lua option `schema`
selects that name. It is not a separate kind of theme.

A **role** names a color's job, such as `syntax_function`, `selection_bg` or `error`. A Neovim
highlight group uses those roles to color part of the editor. For example, `Function` uses the
function role. External **themes** map the same palette roles to another application's settings.

Changing a role is different from changing a terminal color slot. An error may share a red hue with
ANSI red, but its meaning and override remain independent. This is what lets a light palette change
its UI without treating every red item as an error or every green panel as a successful operation.

The [generated palette manifest](palette-manifest.md) lists exact role values and tested contrast
pairs. The sections below explain the design and the mapping rules behind them.

## Palette direction

Dusk, Opal, Mira and Mesa share semantic roles but may assign different hue families to them.
Provider mappings and contrast targets stay consistent. Dusk and Mira use related violet dark
canvases with different ink intensity. Opal pairs bright lilac paper with vivid inks. Mesa pairs
darker mineral-gray paper with more restrained inks.

**Dusk** retains its violet dark canvas with amber types, blue functions, purple keywords, sage
strings, rose-red properties and softened coral literals. Clearer fields balance the warm type and
literal accents. The blue in the final `fmt` of `fmt::Debug::fmt` stands out from the colons but
stays quieter than the amber type. Tags and attributes share that blue, so it also needs to work
across a whole block of markup.

**Mira** is the more open, easygoing dark palette, with a slightly lifted blue-violet canvas.
Matte honey types, sky-blue calls, lavender keywords, rose-red fields, mint strings
and peach literals provide gentle landmarks. Nearly achromatic text avoids a blue cast. Stronger
chroma separates calls from mint strings and peach literals from honey types without brightening
the whole file. Types and calls still lead frequently repeated fields and secondary text.
Comments and punctuation use readable neutral grays, retaining the contrast target on diff surfaces.
Coral-red errors and gold warnings keep stronger emphasis.
UI focus and informational states retain their independent teal ink.
Raised surfaces, cursor lines, statuslines and active rows stay quiet and close to the canvas.

The dark palettes are close relatives rather than unrelated hue collections. Dusk keeps a deeper
violet foundation, while Mira softens contrast between syntax families on a lighter, less violet
canvas without sacrificing text readability. Both retain independent ANSI and file-icon
inks. These can carry more color emphasis than source text without changing syntax or diagnostic
roles. Review them on terminal output, picker icons and exported diff surfaces rather than forcing
their RGB values to match syntax.

**Opal** pairs light lilac paper with deep apricot types, vivid violet keywords, pink-berry fields,
copper literals, eucalyptus strings and clear blue functions. In a row such as
`operating_system: &'static str`, the long field name helps distinguish otherwise similar rows.
Richer apricot keeps the short `str` visible beside the blue lifetime without muting the field.
Numbers and booleans use a darker, redder copper to distinguish them from types.
The cursor line and active list rows share a cool lilac fill.
Statuslines use a quieter surface, with foreground emphasis marking the active pane.
Both tiers and the pale green, gold, rose and blue
diff fills retain readable syntax ink. Amber warnings keep their independent yellow fill.

**Mesa** uses a cool mineral gray that stays distinct from Opal even in an empty buffer. The
cursor line and hover rows use a slightly darker gray. The active statusline and current picker
row take the next step down. Both surfaces keep comments readable. Darker line numbers preserve
gutter contrast.

The gray keeps ochre local to types rather than tinting the whole editor. Deeper violet keywords
and petrol-blue calls balance the jade strings and lighter berry fields. Clay sets
`nil` apart from the keyword in `return nil` and the field in `q.items = nil`. Special punctuation,
including TSX tag delimiters, shares that clay. These inks stay independent of diagnostics, success
colors and UI focus.

Choose by light or dark surroundings, canvas tint and ink intensity. There is no
language-specific palette: a function has the same role whether you are reading Go or Rust. The
[gallery](gallery.md) compares all four on the same fixtures.

Review balance in type-heavy code with few strings as well as mixed examples. Repeated named types
and constructors can dominate a real file even when a short, string-rich specimen looks balanced.
Keep useful counterweights in frequently occurring roles rather than depending on rare literals or
changing correct language-provider mappings to conceal a palette imbalance.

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

Comments and documentation share a quiet gray so long blocks of prose recede behind code.
Both roles still target 4.5:1 on the canvas, cursor line, raised surfaces and diffs. In Mesa,
changed words use a paler blue than the surrounding rose-gray line. This keeps edits inside a
comment readable without darkening every comment in the buffer.

Named constants use `syntax_constant`, sharing the neutral `syntax_primary` ink in every palette.
Uppercase identifiers remain distinguishable without competing with function calls. Numbers,
booleans, and built-in constants retain `syntax_boolean`; tags and symbol literals use
`syntax_special` to preserve their accent independently of named constants.

Specific Tree-sitter captures and LSP token types resolve through these families. Provider mappings
follow these rules:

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

Role-definition tests do not prove which captures a parser emits. The optional native lane opens
representative Zig, Rust, Python, TypeScript, TSX, Go, and Elixir sources from `examples/`, plus
focused receiver, constructor, binding and generic-fallback specimens including Lua. It checks
actual captures and effective role colors in all four palettes.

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
emit broad variable tokens that defer to the separately checked parser roles. It observes actual gopls tokens and their resolved highlight roles,
not rendered pixels or other language servers. The pinned snapshot lane runs both checkers.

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
