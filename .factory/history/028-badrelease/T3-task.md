## Goal
Security patches with deadlines (docs/02:139): a level scripts `patches`; a patch is met by landing a release tagged with it before the deadline; a missed deadline triggers the level's incident once — a cash penalty plus a snapshot incident record. Deterministic: pure function of tick and actions, no RNG.

## Read first (only these; use the line ranges)
- `sim/simulator.gd:26-42`: `_init` — where `_events` is built from level data; parse patches the same way.
- `sim/simulator.gd:190-193`: `apply_release` — where a landing release marks its patch done.
- `sim/simulator.gd:360-373`: end of `step()` — economy block; the breach check goes after `_cash` is updated, before `return snap` (`snap.tick` is this tick).
- `sim/release.gd:10-24`: fields + `from_dict` — add a `patch` tag here.
- `sim/snapshot.gd:7-37`: fields + `to_dict` — add `incidents`.
- `sim/level_validator.gd:53`: the `_check_array(data, path, "releases", errs)` pattern.
- `tests/sim/test_big_bang.gd:1-15`: LEVEL + graph test pattern; graph must end in a `db` (project lesson).
- `docs/03-simulation-model.md:254-273`: §7 events — the doc paragraph goes right after this section's JSON explanation.

## Do
- `sim/release.gd`: `var patch: String = ""` (patch this release satisfies) + `_init` param defaulting to `""` + `from_dict` reads `d.get("patch", "") as String`.
- `sim/simulator.gd`:
  - `var _patches: Array = []` — entries `{"name": String, "deadline": int, "penalty": float, "done": bool, "fired": bool}` parsed in `_init` from `_level.get("patches", [])`; skip malformed entries (not a Dictionary, empty name, `deadline < 0`, `penalty < 0`), mirroring Events' leniency.
  - In `apply_release`: after landing, if `release.patch != ""`, set `done = true` on the matching entry.
  - End of `step()`: for each entry not `done` and not `fired` with `snap.tick >= int(entry["deadline"])`: mark `fired`, `_cash -= penalty`, append `{"name": name, "tick": snap.tick, "penalty": penalty}` to `snap.incidents`. Operations apply before this check, so a patch landing exactly on the deadline tick counts as on time — state that in the doc.
- `sim/snapshot.gd`: `var incidents: Array = []` (this tick's fired patch incidents) + include `"incidents"` in `to_dict()`.
- `sim/level_validator.gd`: one line `_check_array(data, path, "patches", errs)` next to the `releases` check.
- `docs/03-simulation-model.md`: after the events JSON paragraph (line ~273) add a short "Security patches" paragraph: top-level `"patches": [{"name": "cve-http", "deadline": 120, "penalty": 500.0}]`; a deploy satisfies a patch via the release's `"patch"` key when the release lands; landing on or before `deadline` (inclusive) is on time, otherwise the incident fires once on the deadline tick — one-time `_cash -= penalty` plus a `Snapshot.incidents` record for the debrief. Docs are the source of truth: behavior and doc must match (docs/02:105:139).
- DECIDED: the incident's effect is the level's `penalty` in cash plus a snapshot record (docs/02:105 "a big cash hit"), not an injected crash window — least surprising, and `Events` stays a pure function of level data.

## Verify
- New `tests/sim/test_patch_deadline.gd`, `extends GutTest`. LEVEL = `{"curve": [[0, 100.0], [300, 100.0]], "read_share": 0.9, "starting_cash": 1000.0, "revenue_per_request": 0.0, "ticks_per_month": 600.0, "patches": [{"name": "cve-http", "deadline": 5, "penalty": 100.0}]}`; graph client → app `{"size": "S"}` → db `{"size": "M"}`. Seed 12345. Burn is constant across ticks (no ops, revenue 0), so hand-compute with deltas instead of component prices.
- Test 1 `test_missed_deadline_fires_incident_once` (AC3): step through tick 6; tick 4 snapshot `incidents` empty; tick 5 snapshot `incidents.size() == 1` with `name == "cve-http"`, `tick == 5`, `penalty ≈ 100.0`; cash delta tick 4→5 equals the tick 5→6 delta minus 100.0 (`assert_almost_eq(..., 0.0001)`); tick 6 `incidents` empty again (fired once).
- Test 2 `test_patch_on_deadline_tick_does_not_fire` (AC3): step 4 ticks; queue `{"kind": "deploy", "node": "app", "strategy": "big_bang", "release": {"name": "hotfix", "patch": "cve-http"}}`; step to tick 8 → every snapshot's `incidents` empty and every cash delta equals the plain burn (compare two post-land deltas).
- `factory test tests/sim/test_patch_deadline.gd` must pass, then the full gate (`factory gate`).

## Constraints
- Expected size: ~20 changed sim lines across 4 files + ~8 doc lines + ~50 test lines. Much bigger → stop and report.
- Deterministic: no RNG anywhere.
- Don't touch: `sim/events.gd`, `sim/operations/*`, `sim/level.gd` (the sim reads the raw level dict, like Events does), `game/`, `data/levels/*.json`.

## Out of scope
- UI: deadline countdowns, alerts, debrief timeline rendering.
- Boss dialogue, star penalty, WAF (docs/02:105 later chapter).
- Patching via non-deploy actions; un-patching on rollback (once landed, the patch stays met).
- Multiple incidents or escalating penalties per patch.
