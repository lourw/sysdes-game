## Goal
Add the remove operation: a queued `{"kind": "remove", "node": id}` action starts an Operation at the next tick that deletes the node from the live design and stops its running cost from that tick. AC3. T1 is merged (Operation base with `start`/`advance`/`on_cancelled`, `_make_operation`, `_advance_operations`).

## Read first (only these; use the line ranges)
- `sim/operations/operation.gd` and `sim/operations/provision_operation.gd` (whole files): base + sibling op; you add a cancel override to provision.
- `sim/simulator.gd`: `var operations`, `_apply_actions`, `_make_operation`, `_advance_operations` (from T1); `step()` `:80-92` — note the topo-recompute check at `:82` runs BEFORE `_advance_operations()` at `:89`; `_init` cost accumulation `:34-38` (a node's monthly is `monthly_cost * count`); members `_monthly`, `_sims`, `_prev_resp`, `add_running_cost`.
- `sim/design.gd:20-25`: `remove_node` deletes touching edges and bumps `version`.
- `tests/sim/test_operations.gd` for style; `tests/sim/test_simulator.gd:147-156` for the cost level/design fixture to copy.
- `docs/03-simulation-model.md:292-296`: the §7b operations table — you add one row.

## Do
1. New `sim/operations/remove_operation.gd`. The removal happens in `start()`, NOT `advance()`: actions apply at the start of the tick, and `step()` recomputes topo order right after `_apply_actions` — removing later (in `_advance_operations`) would leave the stale `_order` referencing an erased `_sims` entry and crash the forward loop.
   ```gdscript
   class_name RemoveOperation
   extends Operation
   ## Removes a node from the live design (docs/03 §7b "Remove node") at
   ## action-apply time, so this tick's graph and costs exclude it. The
   ## Operation exists to log it; it is done immediately.

   func _init(node_id: String) -> void:
   	kind = "remove"
   	node = node_id
   	phase = "removing"

   func start(sim: Simulator) -> void:
   	sim.remove_node_now(node)
   	phase = "done"
   	progress = 1.0
   	done = true
   ```
2. `sim/simulator.gd`:
   - `_make_operation`: accept kind `"remove"` → `RemoveOperation.new(id)` if `_sims.has(id)`, else `null` (unknown node stays log-only, as add_app does today).
   - Change `add_running_cost(id) -> void` to return `float` (the amount charged).
   - Add `func remove_running_cost(amount: float) -> void:` (`_monthly -= amount`).
   - Add `func remove_node_now(id: String) -> void:` — guard `if not _sims.has(id): return`; subtract `float(_sims[id].monthly_cost) * int((_design.nodes[id] as Dictionary).get("count", 1))` from `_monthly`; then `_design.remove_node(id)`, `_sims.erase(id)`, `_prev_resp.erase(id)`. Doc-comment: public because RemoveOperation calls it; invariants stay in simulator.gd.
   - At the top of the loop body in `_advance_operations` add two guards before `op.advance(self)`:
     `if op.done: continue` (drops a remove op completed in `start()`), then `if not _sims.has(op.node): op.on_cancelled(self); continue` (drops a booting provision op whose node vanished; note both can be queued the same tick — `remove_node_now` then runs while the provision op is already in `operations`).
3. `sim/operations/provision_operation.gd`: add `var _charged := 0.0`, set it in `start` from `add_running_cost`'s return, and override `on_cancelled(sim: Simulator) -> void:` with `sim.remove_running_cost(_charged)` — a booting server whose node is removed must stop costing too.
4. `docs/03-simulation-model.md`: after the "Provision node" row (`:294`) add one table row:
   `| **Remove node** | Queued action starts a one-tick Operation: the node and its edges leave the graph and its running cost stops from that tick; servers still booting on it are cancelled and un-billed. |`
   (Docs are the source of truth — the table has no remove row today.)

## Verify
- New `tests/sim/test_remove_operation.gd`. Level `{"curve": [[0, 100.0], [300, 100.0]], "read_share": 0.9, "starting_cash": 1000.0, "revenue_per_request": 0.0, "ticks_per_month": 600.0}`, design client -> app (App S = $50/month → burn 50/600 per tick).
- Add `test_remove_stops_cost_next_tick`: `s0 = sim.step()` → cash ≈ `1000.0 - 50.0/600.0`; then `queue_action({"kind": "remove", "node": "app"})`; `s1 = sim.step()` → `s1.nodes.has("app") == false`, `s1.nodes.has("client") == true`, `sim.operations.is_empty()`, `s1.cash == s0.cash` (±0.0001: zero burn that tick), `sim.action_log.size() == 1` with `int(sim.action_log[0][0]) == 1`; `s2 = sim.step()` → cash still equal.
- Add `test_remove_cancels_booting_provision`: `queue_action({"kind": "add_app", "node": "app"})` before tick 0 → `s0.cash ≈ 1000.0 - 100.0/600.0` (base + booting server); queue remove; `s1 = sim.step()` → app gone, `sim.operations.is_empty()`, `s1.cash == s0.cash` (both $50 charges reversed), `s2.cash == s1.cash`.
- Add `test_remove_unknown_node_is_log_only`: queue `{"kind": "remove", "node": "nope"}`; step → `sim.operations.is_empty()`, design unchanged, `sim.action_log.size() == 1`.
- `factory test tests/sim/test_remove_operation.gd`, `factory test tests/sim/test_operations.gd`, `factory test tests/sim/test_simulator.gd`, then `factory gate`.

## Constraints
- Expected size: ~95 changed lines across 5 files (+1 .gd.uid for the new script; commit it). If much bigger, stop and report.
- No `Snapshot`/`game/` changes: DECIDED sim-only — AC3 is simulator behavior, no remove UI exists, and the player-input test rule fires only when a game-facing action is added.
- Static types; `sim/` pure RefCounted; no forbidden quoted strings in simulator.gd (see `test_simulator.gd:190-197`); `"remove"`/`"provision"` are fine.
- Removal is instant (no drain phase): DECIDED — no AC asks for timed removal, and AC3 requires the cost to stop on the next tick.

## Out of scope
- A remove button / UI affordance, refunds beyond un-billing, timed/drain phases, a player-facing cancel action, deploy/failover ops, autoscaling.
