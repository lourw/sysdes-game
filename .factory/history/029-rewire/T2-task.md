## Goal
Add a public `Simulator.apply_config_changes` that applies an accepted config-deploy change set (edge rewiring + node config such as the cache `pattern`) to the live design in one atomic step: either everything lands or nothing does. This is the mutation half of AC1; the rollout timing is T3, validation helpers come from T1.

## Action/change-set shape (fixed by T1's packet)
adds `[["app","cache"],["cache","db"]]`, removes `[["app","db"]]`, set_config `{"cache": {"pattern": "read-through"}}`.

## Read first (only these; use the line ranges)
- `sim/simulator.gd:170-194`: `move_servers` / `mu_of` / `apply_release` — the public "Operation calls this, invariant stays here" mutator pattern to follow.
- `sim/simulator.gd` `_config_change_reason` (added by T1): call it first to make the apply atomic.
- `sim/simulator.gd:222-228`: `step()` recomputes topo order when `design.version` changes — your edge changes ride that, add nothing there.
- `sim/components/cache_sim.gd:12-28` and `79-95`: `pattern` is a plain var read live; `"read-through"` vs anything else is the only distinction.
- `sim/design.gd:28-53`: `add_edge` bumps `version` on success; `remove_edge` on a real edge too.
- `tests/sim/test_rolling_deploy.gd:1-23`: LEVEL const + design-builder test style to copy.

## Do
- In `sim/simulator.gd` add:
  `func apply_config_changes(add_edges: Array, remove_edges: Array, set_config: Dictionary) -> String`
  1. `var why: String = _config_change_reason(add_edges, remove_edges)`; if non-"" return it — nothing touched (this is what makes it atomic; the reason was already checked at queue time, this guards the live race).
  2. Apply removals (`_design.remove_edge(str(r[0]), str(r[1]))`), then additions (`_design.add_edge`), on the real design — reasons cannot happen after step 1.
  3. For each `nid, kv` in `set_config`: merge `kv` into `(_design.nodes[nid]["config"] as Dictionary)`, then if `_sims[nid] is CacheSim` and `kv` has `"pattern"`, set `( _sims[nid] as CacheSim).pattern = str(kv["pattern"])` (a Simulator type check here follows the `_find_primary` / `_make_operation` precedent).
  4. Return "".
- Docstring: public, called by the config-deploy Operation when the last instance rolls over.

## Verify
- New file `tests/sim/test_config_changes.gd` (hand-computed; graph client→app(S,2)→db plus unwired cache S; copy LEVEL from `tests/sim/test_rolling_deploy.gd:5-9`):
  - `test_apply_rewire_lands`: step() once; apply the full change set → returns ""; next `step()`'s snapshot: `edges.has("app>cache")` and `edges.has("cache>db")` true, `edges.has("app>db")` false (idle edges never appear in `Snapshot.edges` — see `sim/simulator.gd:316`), and `(sim.component("cache") as CacheSim).pattern == "read-through"`. Traffic still ends in db: the tick's snapshot has cache forwarding (assert `float(snap.edges["cache>db"]) > 0.0`).
  - `test_apply_is_atomic`: `apply_config_changes([["db","client"]], [["app","db"]], {"cache": {"pattern": "read-through"}})` → returns `"Cycle"`; next snapshot still shows `"app>db"`, no `"db>client"`, and the cache pattern is still `"cache-aside"` — nothing partial applied.
- `factory test tests/sim/test_config_changes.gd`, then `make test` + `make lint` (or `factory gate`).

## Constraints
- Expected size: ~20 changed lines in `sim/simulator.gd` + ~45-line new test file. Much bigger → stop and report.
- Static types everywhere; `sim/` purity; no new `class_name`.
- Do not touch: `game/`, `sim/design.gd`, `CacheSim` internals (only its public `pattern` var), the tick loop.

## Out of scope
- The `ConfigDeploy` Operation, rollout timing, `_make_operation` dispatch, docs table row (all T3). UI.
