Status: done
Gate: PASS (lint, test)
## Changed
- `sim/scorer.gd`: `evaluate` now returns `{"passed", "stars", "reason"}`; `stars` is 0 on every failure path, and on pass the docs/02 §Stars ladder runs: 1; 2 if final cash >= `targets.cash_target` (default 0); 3 if additionally `was_in_debt` is false in every snapshot AND (truthy `level.bonus_event` OR zero failed p99 windows). Failed-window count was already complete in T1's loop (no early return), so it is reused directly; reason strings unchanged; no `game/` change.
- `tests/sim/test_scorer.gd`: added the 8 star tests from the packet.
## Tests
- `test_stars_zero_when_failed` / `test_stars_one_below_cash_target` / `test_stars_two_at_cash_target` / `test_stars_default_two` / `test_stars_three` / `test_debt_caps_two` / `test_bonus_buys_breach` / `test_breach_without_bonus_caps_two` in `tests/sim/test_scorer.gd`: prove the full 0/1/2/3 ladder, the default-$0 target, the >= boundary, the debt cap, and that bonus buys back a graced breach while a graced breach without bonus caps at 2.
## Follow-ups
- **Packet contradiction, resolved toward the docs**: the packet's Verify bullets for `test_stars_default_two` and `test_stars_two_at_cash_target` expect 2 from clean runs, but the packet's own ladder, docs/02 §Stars and AC2 all make a clean run (never in debt, zero breaches) a 3 — the ★★★ rule masks the ★2 boundary in those exact scenarios. I implemented the docs/ladder rule and kept the packet's test names and expected values by adding `was_in_debt = true` to those two scenarios (the documented ★★ cap), so they still prove what they were written to prove: default target $0 is met (else ★1) and the ★2 rule is >= (a > rule would give ★1). If the owner instead wants ★3 gated on strictly beating an explicit target, that is a docs change first.
- Godot quirk found: `bool(<String Variant>)` and `String != false` both raise runtime errors in this engine build; bonus-event truthiness uses an `if level.get("bonus_event"):` statement.
- No `cash_target`/`bonus_event` added to `data/levels/*.json`, no chaos-event generation, no star UI — per packet scope.
