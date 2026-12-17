## Repro
1. Open the web build, wire a client to a db and press Launch.
2. Look at the metrics line on any component.

## Expected
A readable health state, and a queue size a new player understands.

## Actual
The line reads like `□ 133% q120`. The symbol before the percentage is a missing-glyph box, and players can't tell what "q" means. It is the queue: requests waiting because the component is over capacity.

## Suspected area
- `game/run/health.gd:8-13`: `ICONS` uses ✓, ⚠ and ✕. Godot's built-in font has none of the three (checked with `ThemeDB.fallback_font.has_char`), and the web build has no system font to fall back on.
- `game/build/component_node.gd:41-53`: `show_metrics` formats the line, including the bare `q`

## Acceptance criteria
- **AC1**: a regression test reproduces the bug and passes after the fix: every character `show_metrics` can produce exists in `ThemeDB.fallback_font`
- **AC2**: the health state is shown as a word, OK, Busy or Full, together with its color
- **AC3**: a queue reads as "N waiting", and is not mentioned when nothing is waiting

## Out of scope
- Bundling an icon font, utilization bars and hatching (item 050)
- The health thresholds and colors

## Assumptions
- Words are used instead of shipping a font with the symbols
