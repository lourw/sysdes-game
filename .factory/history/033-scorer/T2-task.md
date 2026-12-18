## Goal
Add star awards to `Scorer.evaluate` (created by T1): ★1 pass, ★2 cash ≥ the level's target, ★3 never in debt plus (survived the bonus chaos event or zero SLO window breaches). Rules text: docs/02-core-loop.md §Stars — already in the docs, so no doc change.

## Read first (only these; use the line ranges)
- `sim/scorer.gd` (whole file, from T1): `evaluate` already walks 10-tick p99 windows; reuse that loop instead of re-walking.
- `sim/snapshot.gd:14-18`: `cash`, and `was_in_debt` — true once the run has EVER been in debt; it caps stars.
- `docs/02-core-loop.md:93-98`: the three star rules verbatim.
- `docs/03-simulation-model.md:339-352`: economy — end of run `cash < 0` fails; mid-run debt sets `was_in_debt` and caps at ★★.
- `tests/sim/test_scorer.gd` (from T1): extend it; reuse its snapshot-builder helper.

## Do
- `evaluate` now returns `{"passed": bool, "stars": int, "reason": String}`: `stars` is 0 when not passed; 1..3 when passed.
- DECIDED (record these, they are the open data choices):
  - `cash_target` lives at `targets.cash_target` (same dict as `p99_ms`/`error_rate`), dollars, default **0** → with no target set, a passed run still earns ★2, matching docs/02 "★ … cash ≥ $0".
  - "Survived the bonus chaos event" = the level dict has a truthy `bonus_event` key (the chaos-event spec, docs/03:256, hasn't landed a data shape yet) AND the run passed. No event-generation code here.
  - "Breached no SLO window" = zero failed p99 windows counting **each** failed window (a window failed inside the Chaos grace is still a breach).
- Star ladder, computed only when passed: `stars = 1`; `stars = 2` if final cash ≥ `cash_target`; `stars = 3` if also `was_in_debt == false` across every snapshot AND (`bonus_event` present OR failed-window count == 0).
- Track the failed-window count in T1's existing p99 loop; if the loop currently returns early on the first failing window, keep the first-failure reason but finish counting breaches before returning (or compute breaches in a small helper both use).
- Reason strings unchanged; `game/main.gd` reads only `passed`/`reason`, so no `game/` change.

## Verify
- Extend `tests/sim/test_scorer.gd` (hand-built snapshots, targets `{"p99_ms": 150, "error_rate": 0.01}`):
  - `test_stars_zero_when_failed`: a p99-breached run → `stars == 0`.
  - `test_stars_default_two`: clean 30-snapshot run, cash 5, no `cash_target` in targets → `stars == 2` (default target 0).
  - `test_stars_one_below_cash_target`: clean run, cash 10, `cash_target: 50` → `stars == 1`.
  - `test_stars_two_at_cash_target`: clean run, cash exactly 50.0, `cash_target: 50` → `stars == 2` (rule is ≥).
  - `test_stars_three`: clean run, cash 60, `cash_target: 50`, `was_in_debt` never true → `stars == 3`.
  - `test_debt_caps_two`: same as `test_stars_three` but one snapshot has `was_in_debt = true` → `stars == 2`.
  - `test_bonus_buys_breach`: one p99-failing window (grace 1 so the run passes), cash ≥ target, never in debt, level has `bonus_event: "chaos"` → `stars == 3`.
  - `test_breach_without_bonus_caps_two`: same failing window, no `bonus_event` key → `stars == 2`.
- `factory test tests/sim/test_scorer.gd`, then the full `factory gate`.

## Constraints
- Expected size: ~15 changed lines in `sim/scorer.gd`, ~60 new test lines. Much bigger → stop and report.
- `sim/` stays pure, static types everywhere, no randomness.
- Do not touch `game/`, `data/`, or the error-rate/cash check semantics.

## Out of scope
- No `cash_target`/`bonus_event` keys added to `data/levels/*.json` (balancing is a later item).
- No bonus chaos event generation from the seed; no star display in the result UI; no SLA penalties (docs/02 "Later-chapter").
