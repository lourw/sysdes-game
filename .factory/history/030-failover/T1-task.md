## Goal
A DB Primary node can carry a `standby: true` flag that costs about one extra DB per month (docs/02-core-loop.md §Failover) and serves no traffic. This is the data + cost half of failover; the behavior comes in T2/T3.

## Read first (only these; use the line ranges)
- `sim/components/db_sim.gd:1-21`: the file you change; `monthly_cost` is set in `_init` from the size table.
- `sim/simulator.gd:26-43`: `_init` bills `monthly_cost × count` into `_monthly`; that is the only wiring you need — do not touch it.
- `sim/design.gd:12-17`: `add_node` merges arbitrary props into the node dict, so `{"standby": true}` survives; `sim/design.gd:90-105`: `to_dict`/`from_dict` keep top-level keys, so autosave keeps the flag. Do not touch design.gd.
- `docs/02-core-loop.md:142-148`: "a standby ... costs about as much as a second DB".
- `tests/sim/test_app_static.gd:22-45`: graph + flat-curve level style to copy; `tests/sim/test_remove_operation.gd:1-33`: cash-burn assertion style (`ticks_per_month` makes burn exact).

## Do
- In `DbSim._init` (`sim/components/db_sim.gd:8-12`): after the size-table line, if the node dict has `type == "db"` and `bool(node.get("standby", false))`, double `monthly_cost`. The type guard is required: `ReplicaSim` extends `DbSim` and replicas never have a standby.
- Docs: append one bullet under `### Failover` in `docs/02-core-loop.md` (after the standby bullet, ~line 144): the flag is the node's `standby` boolean and doubles the DB Primary's monthly cost. Same commit as the code.
- Nothing else: no new keys in `config`, no UI/inspector control, no snapshot field.

## Verify
- Add `tests/sim/test_db_standby.gd`, test `test_standby_doubles_db_cost`: graph client→app(M)→db(M), flat level curve (e.g. 100 req/s, `read_share` 0.9, `starting_cash` 1000.0, `revenue_per_request` 0.0, `ticks_per_month` 600.0), seed 12345. Run two `Simulator`s differing only in the db's `standby` flag and `step()` each twice.
  - Hand-computed burn: without standby monthly = 100 (app M) + 300 (db M) → cash drops 400/600 per tick; with standby 100 + 600 → 700/600 per tick; the per-tick difference is exactly 0.5 (`assert_almost_eq`, delta 0.0001).
  - `s.nodes["db"]["mu"] == 1200.0` and `s.nodes["db"]["rho"]` equal between the two runs: the standby adds no capacity and serves no traffic (AC3).
  - Default (no flag) run costs the same as an explicit `standby: false` run.
- `factory test tests/sim/test_db_standby.gd`, then the full gate (`make test`, `make lint`).

## Constraints
- Expected size: ~5 changed lines in `sim/components/db_sim.gd`, ~55-line new test, 1 doc line. If much bigger, stop and report.
- `sim/` stays pure `RefCounted`; static types everywhere (`var has_standby: bool = ...`).
- If you add a `.gd` file, commit Godot's `.uid` file next to it (make targets generate it).

## Out of scope
- Any failover/promotion/restore behavior or Operation (T2, T3).
- Inspector UI, quick actions, planned failover / DB resize (docs say out of MVP).
- Charging the standby separately or at a discount — one flat doubling.
