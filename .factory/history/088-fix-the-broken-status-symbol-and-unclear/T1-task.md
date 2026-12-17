## Goal
Make the metrics line on a component readable: `OK 30%`, `Full 97% · 12 waiting`, `Busy 80% · booting 60s`.

## Read first (only these; use the line ranges)
- `game/run/health.gd:1-23`: the whole class
- `game/build/component_node.gd:38-53`: `show_metrics`
- `tests/game/test_hud.gd:33-43`: `test_show_metrics_tints_by_state`, which asserts the old symbols
- `docs/06-player-experience.md:71`: the accessibility line

## Do
- First add the glyph assertions below and see them fail.
- In `health.gd`, replace `ICONS` with `WORDS := {"ok": "OK", "warn": "Busy", "bad": "Full"}`. Update the class comment: words, because the built-in font lacks ✓ ⚠ ✕ and the web build has no system font.
- In `show_metrics`, set the text to the word and the percentage. Append ` · N waiting` only when the integer backlog is above 0, then ` · booting Ns` when servers are booting. `·` is in the built-in font.
- Update the comment above `show_metrics`.
- In `docs/06-player-experience.md:71`, say that states show words (OK / Busy / Full) for now because the built-in web font has no ✓ / ⚠ / ✕.

## Verify
- Update `test_show_metrics_tints_by_state` in `tests/game/test_hud.gd`: rho 0.97 with backlog 12 gives exactly `Full 97% · 12 waiting`; rho 0.3 with backlog 0 gives exactly `OK 30%`.
- Add test `test_metrics_use_only_drawable_characters` in the same file: for each health state, call `show_metrics` with a backlog and `"booting": [60]`, and assert `ThemeDB.fallback_font.has_char(c.unicode_at(0))` for every character of the label's text.
- `factory test tests/game/test_hud.gd` must pass, then the full gate

## Constraints
- Expected size: ~45 changed lines across 4 files. If it's much bigger, stop and report.
- Use static types everywhere.
- Don't touch: `sim/`, `addons/`, `game/run/run_view.gd`
