Status: done
Gate: PASS (lint, test)
## Changed
- `game/run/health.gd`: replaced `ICONS` (✓ ⚠ ✕) with `WORDS := {"ok": "OK", "warn": "Busy", "bad": "Full"}`; class comment now says words are used because the built-in font lacks ✓ ⚠ ✕ and the web build has no system font.
- `game/build/component_node.gd`: `show_metrics` now renders `"<word> <N>%"`, appends ` · N waiting` only when the integer backlog is above 0, then ` · booting Ns` while servers are booting; updated the comment above the function.
- `tests/game/test_hud.gd`: rewrote `test_show_metrics_tints_by_state` to assert exact new strings; added `test_metrics_use_only_drawable_characters` regression test.
- `docs/06-player-experience.md`: accessibility line now says states show words (OK / Busy / Full) for now because the built-in web font has no ✓ / ⚠ / ✕.
## Tests
- Wrote tests first and saw them fail: `✕ 97% q12` / `✓ 30% q0` mismatched the expected strings and every ✓ ⚠ ✕ failed the `ThemeDB.fallback_font.has_char` check (2 failing tests, bug reproduced).
- `test_show_metrics_tints_by_state` in `tests/game/test_hud.gd`: rho 0.97 with backlog 12 gives exactly `Full 97% · 12 waiting` (tinted bad); rho 0.3 with backlog 0 gives exactly `OK 30%` (tinted ok, no queue mention). Proves AC2 + AC3.
- `test_metrics_use_only_drawable_characters` in `tests/game/test_hud.gd`: for each health state (ok/warn/bad via rho 0.3/0.8/0.97), calls `show_metrics` with backlog 12 and `"booting": [60]` and asserts `ThemeDB.fallback_font.has_char` for every character of the label text. Proves AC1.
- `factory test tests/game/test_hud.gd`: PASS. `factory gate --item 88 --task 1`: PASS (lint, test).
## Follow-ups
- None. The ⚠ nit from the old verify report (warn state never asserted) is now covered by the drawable-characters test, which exercises all three states.
