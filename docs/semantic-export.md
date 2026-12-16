# Semantic palette export

Read `current/palette.json` to follow `:FlumeSync` in another application. Flume exports colors by
role. Your application maps those roles to its UI.

## Find the active export

Run `:FlumeSync` to create the active set. In Neovim, print its data directory:

```vim
:lua print(require("flume").get_sync_dir())
```

The default is `stdpath("data") .. "/flume"`. Set `FLUME_DATA_DIR` before starting Neovim to choose
another absolute directory or share state between different Neovim application profiles. Configure
consumers with the printed path rather than guessing a plugin-manager location.

Open `<data-dir>/current/palette.json`. To follow changes, **watch the data directory** and reopen
that same path after a switch. Flume writes a complete immutable set, then atomically replaces the
`current` symlink. If you watch the resolved file or its parent set instead, you'll still be
watching the old palette.

Read `schema`, `appearance` and `colors` from one document to avoid mixing palettes during a switch.

Flume only replaces `current` when it is a symlink to a recognized Flume set. If a file, directory
or unrelated link occupies that path, synchronization stops. Inspect it and move it aside or choose
a separate `FLUME_DATA_DIR`. Do not edit `current` while Flume is synchronizing.

Canonical files also ship as `extras/palette/flume-<schema>.json`. These are fixed palettes, not the
active selection. Editor-local overrides do not affect either export.

## Format version 1

The document has four fields:

| Field            | Meaning                                                                    |
| ---------------- | -------------------------------------------------------------------------- |
| `format_version` | Integer `1`. Reject unsupported versions explicitly.                       |
| `schema`         | Canonical palette identifier, currently `dusk`, `opal`, `mira`, or `mesa`. |
| `appearance`     | `dark` or `light`.                                                         |
| `colors`         | Object mapping canonical role names to literal `#RRGGBB` colors.           |

All roles in the [palette manifest](palette-manifest.md) are exported. Role meanings belong to the
[color system](color-system.md). Consumers may ignore additional roles. Removing or changing the
meaning of a role requires a new format version; adding roles or palettes does not.

Here's what the reader sees for Opal, with just three roles shown:

```json
{
  "format_version": 1,
  "schema": "opal",
  "appearance": "light",
  "colors": {
    "bg": "#f4f2f7",
    "surface": "#eeebf5",
    "text": "#413b49"
  }
}
```

## Consumer responsibilities

- Map roles to your application's actual foreground/background pairs. Use `on_accent` for text on a
  filled accent, not ordinary text by default.
- Validate every required role before applying a palette. Do not combine incomplete light palettes
  with dark defaults.
- Bound file reads and accept literal RGB colors, not terminal escape sequences or style
  expressions.
- Distinguish an absent optional integration from a missing or invalid explicitly configured file.
  Report configuration failures rather than silently claiming synchronization.
- Document whether an open UI reloads or only new invocations follow switches. An export does not
  provide live reload automatically.
- Test all four palettes and atomic switches, including selected text and popup chrome.

## Migration from checkout-owned state

Since v0.3, the active files live outside the plugin checkout. If your tools still read
`extras/current`, move them to the shared directory so they keep working when a plugin manager
replaces the checkout.

1. Run `:FlumeSync` and [find the shared directory](#find-the-active-export).
2. Check the destinations with `:FlumeExtras`. The installer can replace existing symlinks.
   Run `:FlumeInstallExtras` with the [app name](workflows.md#external-tools) for each integration
   you want to relink.
3. Change manual includes to `<data-dir>/current/...`.

Until the first sync, startup can read a valid old `extras/current/schema`. On a writable checkout,
a successful sync forwards the old `extras/current` symlink to the shared directory and emits a
directory event for legacy watchers. Flume retains the old sets. The forwarding link only works as
long as the checkout exists.

A short-lived exclusive directory lock serializes legacy forwarding between Flume activations. A
stale lock is not stolen; if no Flume process is synchronizing, remove `extras/current.flume-lock`
or relink directly to the data directory.

Flume refuses regular files, directories, or unrecognized symlinks observed at the legacy path. Do
not edit that path concurrently with synchronization. If forwarding fails, synchronization still
succeeds in the new owner and reports a warning. Move the old path aside and relink manually.
Read-only plugin installations can use the new state without changing the checkout.
