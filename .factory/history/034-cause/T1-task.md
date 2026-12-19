## Goal
Create `sim/cause_chain.gd` (class_name `CauseChain`) with the first half of the debrief cause chain (docs/03 §10, line 382): find the first failing p99 window and pick its root node — the failed node with the highest `ρ` or backlog, or the failure at that moment. Pure data in, data out; no text.

## Read first (only these; use the line ranges)
- `docs/03-simulation-model.md:372-383`: §10 scoring + the cause-chain sentence this implements.
- `sim/scorer.gd:13-35` and `:60-63`: the exact first-failing-window scan to mirror (window = `Scorer.WINDOW` ticks, `p99_ms` budget in seconds, `>` breach) and the Dictionary-or-Snapshot `_num` accessor to copy.
- `sim/snapshot.gd:1-43`: snapshot shape — `nodes` is id -> dict with `rho`, `backlog`, `healthy`, `response_time`, `error_rate`; headline `p99`.
- `tests/sim/test_scorer.gd:1-50`: test style to copy — hand-built `Snapshot` objects, `_level()` helper, p99 in seconds (150 ms target => 0.150).

## Do
- New file `sim/cause_chain.gd`: `class_name CauseChain extends RefCounted`, static functions only, one concern: locating the failing window and its root.
- `static func first_failing_window(snapshots: Array, level: Dictionary) -> Dictionary`:
  - Mirror `Scorer.evaluate`'s p99 scan: walk 10-tick windows (`Scorer.WINDOW`), window fails when its peak p99 > `targets.p99_ms / 1000.0`. Ignore `grace_windows` here — the first failing window exists regardless.
  - Return `{}` if no window fails; otherwise `{ "tick": <tick of the snapshot holding the window peak>, "root": <node id>, "p99": <peak s> }`.
  - Root pick, in order: a node with `healthy == false` in that peak snapshot wins; else highest `backlog` (ties: lexicographically smallest id); else highest `rho`; a node with all three at 0/healthy never wins. Read node dicts via `snap.nodes` (Snapshot object or dict — accept both like `_num` does).
- Commit the `sim/cause_chain.gd.uid` Godot generates next to the new script.

## Verify
- Add `tests/sim/test_cause_chain.gd`, style copied from `tests/sim/test_scorer.gd` (hand-built `Snapshot`s with `tick` set, targets `{"p99_ms": 150}`):
  - `test_no_failing_window_returns_empty`: 20 snapshots at p99 0.100 -> `{}`.
  - `test_finds_window_root_and_tick`: 15 snapshots, index 12 p99 0.160; nodes `{"app": {"rho": 0.5, "backlog": 0.0, "healthy": true}, "db": {"rho": 1.4, "backlog": 400.0, "healthy": true}}` -> `root == "db"`, `tick == 12`, `p99 == 0.160` (hand-computed: window 1, ticks 10-19).
  - `test_crash_precedes_high_rho`: same breach, `app` `healthy == false` with `rho` 0.5, `db` healthy `rho` 1.5 `backlog` 900 -> `root == "app"` (the failure at that moment wins).
- `factory test tests/sim/test_cause_chain.gd` must pass, then the full gate (`make test`, `make lint`).

## Constraints
- Expected size: ~60 changed lines across 2 files (new script + test, plus the `.uid`). If it's much bigger, stop and report.
- `sim/` purity (`RefCounted` only, no Node/SceneTree), static types on every var, no `randf`/`randi`.
- Don't touch: `sim/scorer.gd`, `sim/snapshot.gd`, anything in `game/`.

## Out of scope
- Building the chain steps or preferring crash onset — that is T2 in `explain()`.
- Any UI/text rendering; the UI turns the returned Dictionary into text later.
- Error-rate and solvency breaches: only the p99 window scan, per docs:382.
