# Contributing

For a highlight fix, use `:Inspect` to identify the affected group. Include a small example and
the language or plugin. For a palette change, compare all four palettes on ordinary text,
selections, diffs and diagnostics.

See the [README](README.md#install) for installation. Before changing behavior, read the
[style guide](STYLE.md), the relevant [design](docs/DESIGN.md), implementation and tests.

## Setup

[Load your checkout](docs/DEVELOPMENT.md#setup) with Neovim, Python and the pinned version of
StyLua available. The checks won't install tools or switch shared themes.

## Make a change

From the repository root:

```sh
stylua --verify .
./scripts/check
```

Inspect the finished diff as well as the check results. Update the existing explanation when a
promise, supported procedure or design changes. Palette-role or exporter changes also need the
[regeneration commands](docs/DEVELOPMENT.md#regenerate-palette-artifacts) and checks of the
resulting outputs. Do not hand-edit the generated palette manifest or extras.

## Checks and review

Run the [checks for your change](docs/TESTING.md#required-checks-for-a-change) and report what you
observed. `./scripts/check` runs without parsers. It can tell you which color a capture would use,
but not whether the parser emits that capture or a running application picked up a new theme.

Capture real application output rather than recoloring pixels or assigning syntax colors by hand.
[Compare the screenshots](docs/showcase.md) and review any new baseline visually. Say which native
checks you couldn't run. Changes to authorization, durable ordering, recovery, hostile input or
frozen external contracts require independent read-only review and the applicable checks.

## User-state safety

Do not activate shared themes, change live user configuration or update visual baselines merely to
make a check pass. Tests and captures must use isolated state. Do not install optional tools,
commit, publish or push without a request covering those effects. Coding agents should also read
[AGENTS.md](AGENTS.md).
