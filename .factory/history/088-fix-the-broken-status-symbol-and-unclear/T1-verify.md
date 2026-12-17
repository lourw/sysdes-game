Verdict: PASS

## AC check
- AC1: ✅ `test_metrics_use_only_drawable_characters` (tests/game/test_hud.gd:47) calls `show_metrics` for each health state (rho 0.3/0.8/0.97) with backlog 12 and `booting: [60]`, then asserts `ThemeDB.fallback_font.has_char(c.unicode_at(0))` for every character of the label text. Reverting to `ICONS` would re-introduce ✓ ⚠ ✕, which the built-in font lacks, so the test would fail — a real regression test, not tautological. `factory test tests/game/test_hud.gd` passes; `factory gate --item 88 --task 1` passes (lint + test).
- AC2: ✅ `WORDS := {"ok": "OK", "warn": "Busy", "bad": "Full"}` replaces `ICONS` (game/run/health.gd:14); `show_metrics` sets text to word + percent (game/build/component_node.gd:50) while the node tint comes from `Health.COLORS[st]`. `test_show_metrics_tints_by_state` asserts both the word ("Full 97% · 12 waiting", "OK 30%") and `self_modulate == Health.COLORS[...]`, so word and color are verified together.
- AC3: ✅ "· %d waiting" appended only when `backlog > 0` (component_node.gd:51-53). Test asserts exact string `Full 97% · 12 waiting` with backlog 12 and exact `OK 30%` (no queue mention) with backlog 0 — a leftover unconditional `q%d` or always-appended waiting would fail either assertion.

## Notes
- Scope matches the packet: 4 files, 36 insertions / 13 deletions; `sim/`, `addons/`, `game/run/run_view.gd` untouched. `rg ICONS` finds no stale references. Docs updated at docs/06-player-experience.md:71 with the font rationale, as asked. Static typing used throughout (`var backlog := int(...)`, typed loop vars). No leftover debug code.
- The `·` separator is covered by AC1's glyph sweep (it appears in every iteration's text), so a font regression there would also be caught.
