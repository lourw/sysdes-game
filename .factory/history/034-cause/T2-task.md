## Goal
Add `CauseChain.explain()` to `sim/cause_chain.gd`: from T1's failing window, build the ordered cause chain — root cause first, ending at the breached p99 target — as structured steps with ticks and values (docs/03 §10:382: *"t=3:02 DB Primary hit 100% → backlog 4,000 → p99 1.8s → 6% timeouts"*). Crash is named as the root when it precedes the breach.

## Read first (only these; use the line ranges)
- `sim/cause_chain.gd` (whole file, from T1): reuse `first_failing_window` and its helpers; do not duplicate the window scan.
- `docs/03-simulation-model.md:372-383`: the chain shape. Note: edges point in the direction requests travel (client -> ... -> db), so the chain walks **with** the edge direction from the root toward the traffic source's downstream... precisely: from the root, follow edges `root -> next` (root causes breach downstream). The doc's "walks the path upstream" means from the breach back to the root; the emitted order is root first, breach last.
- `sim/design.gd:7-8`: graph shape — `nodes: Dictionary` (id -> {type, ...}), `edges: Array` of `[from_id, to_id]`. Accept the design as a plain Dictionary of that shape.
- `sim/snapshot.gd:1-43`: `nodes` per-id dicts (`rho`, `backlog`, `healthy`, `error_rate`), headline `p99`/`error_rate`.
- `tests/sim/test_cause_chain.gd` (from T1): extend this file, same helpers and style.

## Do
- `static func explain(snapshots: Array, level: Dictionary, design: Dictionary) -> Dictionary`:
  - `var w: Dictionary = first_failing_window(snapshots, level)`; return `{}` if it is empty.
  - **Root preference (AC2):** if any snapshot at or before `w["tick"]` has `nodes[w["root"]].healthy == false` — i.e. the root's crash window precedes or contains the breach — the chain names the crash as root. Otherwise the root step is the saturation itself.
  - **Path:** start at `w["root"]`; repeatedly follow edges leaving the current node (`edges` entries `[from, to]`); if several, take the one with the highest rate in `snapshots[w["tick"]].edges` under key `"%s>%s" % [from, to]` (0.0 ties -> first in edge order); stop when a node has no outgoing edges. Deterministic, no branching.
  - **Steps** (Array of Dictionaries, in order), each `{"node": id, "tick": t, "kind": k, "value": v}` read at snapshot `w["tick"]`:
    - root first: `kind "crash"` (value 0.0) when the root's crash precedes the breach, else `kind "saturation"` (value = `rho`);
    - one step per node after the root on the path: `kind "backlog"` with value `backlog` when backlog > 0, else `kind "response"` with value `response_time`;
    - final step: `{"node": "", "tick": w["tick"], "kind": "p99", "value": w["p99"]}` — the breached target, so the chain always ends at the breach (AC1).
  - Return `{ "root": w["root"], "tick": w["tick"], "steps": [...] }`.
- Keep everything static, typed, pure.

## Verify
- Extend `tests/sim/test_cause_chain.gd` with hand-computed fixtures (graph `client -> app -> db`, edges `[["client","app"],["app","db"]]`, 15 snapshots, index 12 breaches at p99 0.160):
  - `test_saturated_db_chain` (AC1): db `{"rho": 1.4, "backlog": 400.0, "healthy": true}`, app `{"rho": 0.5, "backlog": 0.0, "healthy": true, "response_time": 0.9}` -> `root == "db"`, `steps[0] == {"node": "db", "tick": 12, "kind": "saturation", "value": 1.4}`, last step `kind == "p99"` with `value == 0.160`, and `steps.size() >= 2`.
  - `test_crash_is_root_when_it_precedes` (AC2): same breach, db `healthy == false` from tick 8 through 12 -> `steps[0]["kind"] == "crash"` and `steps[0]["node"] == "db"`.
  - `test_no_failure_returns_empty`: clean run -> `{}`.
- `factory test tests/sim/test_cause_chain.gd` must pass, then the full gate (`make test`, `make lint`).

## Constraints
- Expected size: ~70 changed lines across 2 files (`sim/cause_chain.gd`, `tests/sim/test_cause_chain.gd`). If it's much bigger, stop and report.
- `sim/` purity, static types everywhere, no randomness.
- Don't touch: `sim/scorer.gd`, `sim/snapshot.gd`, `game/`, T1's `first_failing_window` behavior or its tests.

## Out of scope
- Turning steps into display text or formatting ticks — the UI does that from the returned Dictionaries.
- Error-rate/solvency breach chains, grace windows, or multiple chains: only the first failing p99 window.
- Real-run integration (debrief screen calling `explain`): a later item.
