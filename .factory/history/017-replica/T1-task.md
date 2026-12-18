## Goal
Give `replica` its own component script, `sim/components/replica_sim.gd` (class `ReplicaSim`), with the same tables as the DB (docs/03 §9 "Read Replica | same as DB size") and a `crash()` that zeroes capacity like any server pool. Wire it into the registry.

## Read first (only these; use the line ranges)
- `sim/components/db_sim.gd:1-21`: the class to extend — mu 500/1200/3000, base 0.01, cost 150/300/600, `is_sink()`.
- `sim/components/cache_sim.gd:55-63` (`crash`): crash pattern to copy — set a `crashed` flag and `model.servers = 0`.
- `sim/node_model.gd:21-32` (`step`): with capacity 0 it returns `dropped = rate, throughput = 0` — no extra code needed in ReplicaSim.
- `sim/components/registry.gd:6-15` (`TYPES`): line 11 maps `"replica"` to `db_sim.gd` with comment "same tables today" — that is what you replace.
- `tests/sim/test_components.gd:86-96` (`test_db_component_via_registry`): existing replica assertions to extend.

## Do
- Create `sim/components/replica_sim.gd`:
  ```
  class_name ReplicaSim
  extends DbSim
  ```
  with a doc comment citing docs/03 §5 Read Replica row (same as DB, reads only; read-only is already enforced by `Router.ACCEPTS`) and §9 (same numbers as DB). Body: `var crashed: bool = false` and `func crash() -> void:` setting `crashed = true` and `model.servers = 0`. No table overrides — extending DbSim is the point.
- `sim/components/registry.gd` line 11: point `"replica"` at `preload("res://sim/components/replica_sim.gd")` and drop the "same tables today" comment.
- `sim/components/db_sim.gd` lines 3-5: update the stale comment "replica reuses this script via the registry" to say replica has its own `ReplicaSim` subclass.
- Godot generates `sim/components/replica_sim.gd.uid` on import (`make test` does this); commit it alongside the script.

## Verify
- In `tests/sim/test_components.gd`: extend the replica block of `test_db_component_via_registry` (lines 93-96) — fix the stale comment and add `assert_true(replica is ReplicaSim, ...)`.
- Add `test_replica_crash_zeroes_capacity` in `tests/sim/test_components.gd`: `var r := ReplicaSim.new({"size": "S"}, {})`; before crash `r.model.step(100.0)` has `"dropped" == 0.0`; after `r.crash()`, `step(100.0)` returns `dropped == 100.0` and `throughput == 0.0` (capacity-0 branch, `sim/node_model.gd:23-32`) and `r.crashed == true`.
- `factory test tests/sim/test_components.gd` must pass, then `make lint` and the full gate.

## Constraints
- Expected size: ~25 changed lines across 4 files (+ the generated .uid). If it's much bigger, stop and report.
- `sim/` stays pure: `RefCounted` only, no Node/SceneTree, static types everywhere.
- Don't touch: `sim/components/app_sim.gd`, `sim/router.gd`, `sim/simulator.gd` (routing is T2/T3).

## Out of scope
- Making the App route reads to replicas (T2), all-replicas-down fallback and saturation tests (T3).
- Replication lag / "syncing" phase (docs call the lag cosmetic in MVP; no code today).
- Crash events from level data — `crash()` is only called by tests for now, same as `CacheSim.crash()`.
