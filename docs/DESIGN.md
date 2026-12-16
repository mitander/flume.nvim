# Design

Neovim can be on Opal while Ghostty is still on Dusk. The two programs read different things:

- `:colorscheme flume-opal` changes [this editor's highlights](#resolve-an-editor-palette).
- `:FlumeCompile` [regenerates the files under `extras/`](#compile-without-activating). It leaves
  both the editor and the shared palette alone.
- `:FlumeSync opal` [publishes Opal](#publish-shared-themes), requests reloads where supported
  and applies Opal in this editor. Only the editor gets your local overrides.

[Ghostty must still load the shared theme](workflows.md#ghostty). The sync message can't tell you
what's on screen.

The [color system](color-system.md) explains what the colors mean and which pairs need contrast.
The [semantic export](semantic-export.md) describes how another program can read them.

## Ownership

| Owner                                         | Responsibility                                                                      |
| --------------------------------------------- | ----------------------------------------------------------------------------------- |
| `lua/flume/palette.lua`                       | Canonical palettes, role values and schema metadata                                 |
| `lua/flume/init.lua`                          | Editor options, palette application and resolved highlights                         |
| `lua/flume/commands.lua`                      | User commands, source reload/rollback and sync orchestration                        |
| `lua/flume/languages/`                        | Narrow language-provider highlight corrections                                      |
| `queries/`                                   | Capture precedence corrections with Flume-specific highlight groups                  |
| `lua/flume/integrations.lua`                  | Ordered integration inventory, artifact names, install destinations and setup hints |
| `lua/flume/compiler.lua`                      | Palette-to-text renderers and canonical artifact writes                             |
| `lua/flume/extras.lua`                        | Consent, safe installation and setup instructions                                   |
| `lua/flume/state.lua`                         | Shared data directory, complete active sets and legacy forwarding                   |
| `lua/flume/sync.lua`                          | Shared activation and application reload requests                                   |
| `lua/flume/watch.lua` and `dev.lua`           | Shared-palette following and local development reload                               |

## Resolve an editor palette

Palette-specific `schema_overrides` take precedence over global `overrides`. Exact `highlights`
apply last and affect only the named groups.

```text
Palette defaults ─┬─► global overrides ─► palette overrides ─► exact highlights ─► editor
                  └─► exporters ─► files in extras/
```

The exporter never sees the overrides. See the [resolution rules](color-system.md#invariants) and
`:help flume-highlights-option` ([online](../doc/flume.txt)).

Older configurations can still select `flume`. If you're using Opal, that entry keeps Opal and
records `flume-opal` as the colorscheme name. At setup, Flume warns once for each legacy selector
and translates it to `schema` before applying anything. It rejects conflicting selectors and
unknown names. Handling compatibility here keeps aliases out of the palette registry and exporters.
It doesn't publish a shared theme. See `:help flume-migration` ([online](../doc/flume.txt)).

### How editors follow shared changes

By default, an open Flume editor watches for shared changes. A new editor only starts with the
shared choice if you set `follow_sync = true`.

Each editor refreshes the palette module from its own installation, even when the palette name
stays the same. It keeps local overrides, styles and exact highlights without reloading the whole
plugin. Separate installations need the same palette source to show the same defaults. Changes to
other files in the set don't trigger a repaint if the palette metadata is unchanged.

Palette read failures leave the editor unchanged. If applying fresh colors fails, the watcher
restores the previous palette cache and options and attempts to repaint the old theme. A newer setup
or foreign colorscheme owns the editor instead of that rollback. Only successful refreshes advance
the observed activation, so publishing the same set again can retry a failure. Errors, including a
failed recovery repaint, are reported.

To keep an editor independent, disable both `follow_sync` and `watch_sync`. See the
[help reference](../doc/flume.txt) for all options and commands.

## Compile without activating

Both [regeneration commands](DEVELOPMENT.md#regenerate-palette-artifacts) read the Lua palettes.
The first builds the manifest. The second calls `compile_all({ activate = false })` to refresh the
files under `extras/` without switching shared themes. There's no second color table to keep in sync.

## Add an integration

Add its artifact names and optional install destination to `integrations.lua`, then add a plain
renderer in `compiler.lua`. Renderers return text without choosing paths or writing files. The
compiler owns those writes and retains the `compile_<name>()` entry points. Shared publication and
health checks consume the same inventory. Keep app-specific color mappings in the renderer rather
than inventing a configuration language for them.

### When the file is the same for every palette

A static setup file needs an inventory entry but no renderer. The optional Fish tool
fragment is shipped once, copied into each complete active set and installed separately from Fish
syntax colors. It derives the stable shared path through its installation symlink. It normally
configures fzf and Lazygit only when unset, and replaces only the world-writable-directory rule in
`LS_COLORS`. An explicit `source ... --adopt` replaces session tool exports without changing
persistent universal variables. Personal prompts, application layouts and custom consumer mappings
remain with the consumer.

A stale static setup fragment is refreshed through complete-set publication, preserving the active
shared schema rather than selecting the installing editor's local palette. Published files are never
edited in place.

Installation reports linking separately from application selection and reload. The Fish tool
installer asks only whether to install the startup fragment. After installation it prints separate
source commands for preserving configured tools or adopting Flume's session exports. The source
argument controls the current-shell handoff, not a persistent override policy. Neovim cannot mutate
its parent shell's environment. Consent-based installs report completion through the same result
callback as immediate installs. The all-app installer processes the inventory in order so consent
dialogs cannot overlap. No installer edits `config.fish` or application configuration files.

## Publish shared themes

The editor's `FlumeSync` command normally publishes bundled artifacts. With `dev = true`, it first
reloads source and compiles canonical extras without activation, then performs the same sync. Source
reload or compilation failure stops before publication and reload requests. Save-time reload and
`FlumeReload` remain editor-local. Release selection belongs to the plugin manager, not dev mode.

Flume stages a complete set in the shared data directory, promotes it and atomically replaces the
`current` symlink. It retains older sets for readers already using them. After a switch, reopen
`current/palette.json` and read the palette name and colors from the same document.

Legacy checkout forwarding is transitional and must preserve unrelated paths. Its refusal and
recovery rules remain in
[the migration contract](semantic-export.md#migration-from-checkout-owned-state). Atomic active-set
selection is not proof that every external application reloaded. Sync requests reloads where
supported, while each consumer owns how and when it reads the selected file.

## Observe the result at its boundary

The optional `scripts/native-themes` trial copies the checkout and creates private application
configuration and shared state. Its switch driver disables external Ghostty/Tmux reload commands
while exercising Pi's filesystem notification. Native terminal reloads and visual observations stay
manual. Preparation does not launch apps, install tools, change live configuration or approve a
baseline. The trial is configuration isolation, not an OS sandbox.

A correct file on disk won't tell you whether the open window changed. Choose a
[test that observes the result](TESTING.md) you care about. For screenshots, check
[how the image was captured](showcase.md) and review it for readability before accepting a new
baseline.
