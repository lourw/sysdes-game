Status: done
Gate: PASS (lint, test)
## Changed
- `sim/release.gd`: added `patch: String = ""` field + 4th `_init` param defaulting to `""`; `from_dict` reads `d.get("patch", "") as String`.
- `sim/simulator.gd`: added `_patches: Array`; `_init` parses `_level.get("patches", [])` into `{"name", "deadline", "penalty", "done", "fired"}` entries, skipping malformed ones (not Dictionary, empty name, `deadline < 0`, `penalty < 0`) like Events does. `apply_release` marks the matching entry `done` when a release with a non-empty `patch` lands. End of `step()`, after `_cash` is updated and before `snap.cash` is set (so the snapshot cash includes the penalty): each entry not done/fired with `snap.tick >= deadline` fires once — `_cash -= penalty` plus a `{"name", "tick", "penalty"}` record appended to `snap.incidents`. Operations already ran this tick, so landing exactly on the deadline is on time. Loop var is `pat` — `step()` already declares `var p` (percentiles), and a same-function re-declaration is a GDScript parse error that surfaced only as "Could not resolve class Simulator".
- `sim/snapshot.gd`: added `var incidents: Array = []` + `"incidents"` in `to_dict()`.
- `sim/level_validator.gd`: added `_check_array(data, path, "patches", errs)` next to the `releases` check.
- `docs/03-simulation-model.md`: "Security patches" paragraph after the events-JSON paragraph in §7: level `"patches"` shape, satisfaction via the release's `"patch"` key on landing, inclusive-deadline rule (ops apply before the check), one-time cash penalty + `Snapshot.incidents` record.
- `tests/sim/test_patch_deadline.gd` + `.uid` (new).
## Tests
- `test_missed_deadline_fires_incident_once` in `tests/sim/test_patch_deadline.gd`: no tagged deploy → tick 4 clean, tick 5 carries exactly one incident (`cve-http`, tick 5, penalty 100.0), cash delta 4→5 equals delta 5→6 minus 100.0, tick 6 clean again (fires once). AC3.
- `test_patch_on_deadline_tick_does_not_fire` in `tests/sim/test_patch_deadline.gd`: big-bang deploy tagged `cve-http` lands on tick 4 → no incidents on any snapshot through tick 8 and post-land cash deltas are equal (plain burn). AC3.
- Saw both fail before implementing (missing `incidents`), then pass; full gate `factory gate --item 28 --task 3` PASS (lint, test).
## Follow-ups
- Not dictated by the packet, chosen: a patch entry with a missing `penalty` defaults to 0.0 (valid); a missing `deadline` makes the entry malformed and skipped.
- Rollback does not un-apply a patch (packet: once landed, stays met); unmet-patch UI/countdown left out of scope as instructed.
