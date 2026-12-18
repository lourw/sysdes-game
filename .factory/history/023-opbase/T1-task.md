## Goal
Introduce the live-operations pipeline from docs/03-simulation-model.md §7b: an `Operation` base class plus a per-tick advance loop in `Simulator`, and move the existing `add_app` boot behavior into a `ProvisionOperation` with **zero behavior change**. AC1: an action queued during a tick starts an Operation at the next tick and is written to the action log.

## Read first (only these; use the line ranges)
- `docs/03-simulation-model.md:277-290`: the Operation sketch (kind, phase, progress, extra_cost_per_tick, `advance(sim)`). Your base class matches it and adds `node`, `done`, `start(sim)`, `boot_remaining(sim)`.
- `sim/simulator.gd:7-11` (`APP_BOOT_TICKS`, `action_log`, `_pending`, `_boots`), `:44-77` (`queue_action`/`_apply_actions`/`_advance_boots` — the code you replace), `:80-92` (top of `step()`, where `_advance_boots()` is called and `_tick` increments), `:196-200` (economy burn line).
- `tests/sim/test_simulator.gd:10-17` (`_one_app` helper to copy), `:127-161` (the two `add_app` tests that must pass **unchanged** — they are your regression proof).
- `tests/sim/test_simulator.gd:190-197`: `test_simulator_has_no_type_checks` forbids these exact quoted strings in simulator.gd: `"client"` `"lb"` `"app"` `"db"` `SINKS` `_mu(` `_cost(` `_base(`. `"add_app"` and `"provision"` are fine.

## Do
1. New `sim/operations/operation.gd`:
   ```gdscript
   class_name Operation
   extends RefCounted
   ## Live operation base (docs/03 §7b): started by a player action, advanced
   ## once per tick; costs money, mutates node state, marks itself done.

   var kind: String = ""
   var node: String = ""        # target node id
   var phase: String = ""
   var progress: float = 0.0    # 0..1 (docs/03:285)
   var extra_cost_per_tick: float = 0.0
   var done: bool = false

   func start(_sim: Simulator) -> void:
   	## Called once when the action is applied; charge costs here.
   	pass

   func advance(_sim: Simulator) -> void:
   	## Called once per tick while not done. Base does nothing.
   	done = true

   func boot_remaining(_sim: Simulator) -> int:
   	## Ticks until this op's node carries traffic; -1 = never.
   	return -1

   func on_cancelled(_sim: Simulator) -> void:
   	## Called if the target node vanishes; un-bill anything charged here.
   	pass
   ```
2. New `sim/operations/provision_operation.gd` — the current add_app behavior, relocated:
   ```gdscript
   class_name ProvisionOperation
   extends Operation
   ## Adds one server to an existing node's pool (docs/03 §7b "Provision
   ## node", docs/02:116): boots, pays while booting, joins the pool.

   const BOOT_TICKS := 60  # provisioning time, docs/02-core-loop.md

   var _done_at := 0

   func _init(node_id: String) -> void:
   	kind = "provision"
   	node = node_id
   	phase = "booting"

   func start(sim: Simulator) -> void:
   	_done_at = sim.tick + BOOT_TICKS
   	sim.add_running_cost(node)  # pays while booting (docs/03 §7b)

   func advance(sim: Simulator) -> void:
   	progress = clampf(1.0 - float(_done_at - sim.tick) / float(BOOT_TICKS), 0.0, 1.0)
   	if sim.tick >= _done_at:
   		sim.add_server(node)
   		phase = "in_rotation"
   		done = true

   func boot_remaining(_sim: Simulator) -> int:
   	return _done_at - _sim.tick
   ```
   (Health check phase is T2's job — do not add it.)
3. `sim/simulator.gd`:
   - Rename `_tick` → public `var tick: int = 0` (7 sites: `:21,51,59,69,74,91,92`). Operations need the clock; `Operation.advance(sim)` per docs/03:287 takes only `sim`. Keep doc-comment style.
   - Add `var operations: Array = []  # live Operations (docs/03 §7b)` next to `action_log`.
   - Replace `_apply_actions()` body: log every pending action as today (`action_log.append([tick, action])`), then `var op: Operation = _make_operation(action)`; if non-null `op.start(self)` and `operations.append(op)`. Unknown kinds / unknown nodes stay log-only, exactly like `:52-56` today.
   - Add `func _make_operation(action: Dictionary) -> Operation:` — for kind `"add_app"` return `ProvisionOperation.new(id)` if `_sims.has(id)` else `null`; `null` for everything else.
   - Add `func add_running_cost(id: String) -> void:` (`_monthly += float(_sims[id].monthly_cost)`) and `func add_server(id: String) -> void:` (`_sims[id].model.servers += 1`). Both public: Operation implementations call them so simulator invariants stay in simulator.gd.
   - Replace `_advance_boots()` with `_advance_operations() -> Dictionary`: iterate `operations`; per op call `op.advance(self)`; if `op.done` drop it; else `var left: int = op.boot_remaining(self)`, if `left >= 0` append to the returned `boots[op.node]` array, keep in `still`. Assign `operations = still`. Same output shape as today (`id -> [ticks_left, ...]`).
   - In `step()`, call `_advance_operations()` where `_advance_boots()` was (`:89`). Delete `_boots`, `APP_BOOT_TICKS`, `_advance_boots`.
   - Economy (`:198`): burn `Σ op.extra_cost_per_tick` over `operations` in addition to `_monthly / tpm` (all are 0.0 today; consumes the docs field).
4. New `tests/sim/test_operations.gd` (copy `_one_app` and style from test_simulator.gd).

## Verify
- Add `test_queued_action_starts_operation_next_tick`: fresh sim, `queue_action({"kind": "add_app", "node": "app"})`; assert `sim.operations.size() == 0` before stepping; after one `sim.step()`: `sim.operations.size() == 1`, `op.kind == "provision"`, `op.phase == "booting"`, `sim.action_log.size() == 1` and `int(sim.action_log[0][0]) == 0`.
- Add `test_operation_advances_and_exits_when_done`: queue before tick 0; ticks 0..59 keep the op alive with `boot_remaining` counting 60→1; at tick 60 `sim.step()` the op is gone from `sim.operations`, `sim.step()` again and `s.nodes["app"]["rho"] == 400.0 / 600.0` (400 req/s LEVEL, 2 servers).
- `factory test tests/sim/test_operations.gd`, then `factory test tests/sim/test_simulator.gd` (all existing boot/cost/replay tests unchanged and green), then `factory gate`.

## Constraints
- Expected size: ~115 changed lines across 4 files + 2 new .gd.uid files (commit the .uid files Godot generates). Much of it is relocation of `:49-77`; if net-new logic grows much past that, stop and report.
- Behavior must be identical: `tests/sim/test_simulator.gd:127-161` and the replay test pass without edits.
- `sim/` stays pure RefCounted, static types everywhere, no `randf`/`randi`.

## Out of scope
- Health-check phase (T2), remove operation (T3), renaming the `"add_app"` action string, exposing operations on `Snapshot`, UI changes, a cancel action, any docs edit (docs already prescribe this shape).
