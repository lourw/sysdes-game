## Goal
Record provisioning (create + ready) times for cache, app server and DB replica in `data/calibration.json`, and add the AC2 tests asserting the documented orderings: cache faster than DB, and provisioning cache < app < replica.

## Rescope context — do NOT block
This build sandbox has no web access; an earlier task here returned `blocked` over "open these URLs, never from memory". That wording is removed. The entry **values** below come from the sim code in this repo (no web needed). Follow the accepted offline pattern of T1 (commit e27a7cb): name the source URLs you did not open, put the real-world figure you expect in `note`, and set `"unverified": true`. Never return "blocked: no web access". If web access happens to exist, open the URLs and drop the flags.

## Read first (only these; use the line ranges)
- `docs/07-aws-calibration.md:40-49`: the Boot/provision-times row (:47, "Compressed for fun but kept in the right order: cache < app < replica") and the fun-wins rule (:49) — the ordering is the invariant, the scale may be compressed.
- `sim/components/cache_sim.gd:34-36` (cache boot 30 ticks), `sim/components/component_sim.gd:54-57` (default boot 60 ticks), `sim/operations/replica_sync_operation.gd:10` (`SYNC_TICKS := 120`).
- `tests/test_calibration.gd`: the file you extend; copy its style (the `_calibration()` helper, a message per assert, `test_every_mvp_row_priced` for the has-key idiom).
- `data/calibration.json:103-111` and `:142-150`: the `db_primary.latency` and `cache.S.capacity` entries your test reads, and the entry shape to copy.

## Do
1. Add 3 entries to `entries` in `data/calibration.json` with `"unit": "sim ticks"` (1 tick = 1 simulated second), values **equal to the game's current compressed times** so this records reality rather than inventing numbers — cache `30` (matches `cache_sim.gd:36`), app `60` (matches the `component_sim.gd:56` default), replica `180` (app boot 60 + `SYNC_TICKS` 120):

| key | value | `"aws"` |
|---|---|---|
| `provisioning.cache` | 30 | ElastiCache Redis node creation |
| `provisioning.app` | 60 | EC2 instance launch |
| `provisioning.replica` | 180 | RDS read replica creation + data copy |

   Each entry: `value`, `unit`, `aws`, `source` (one URL per row, from these — record them without opening: `https://docs.aws.amazon.com/AmazonElastiCache/latest/redemg/Create.html`, `https://aws.amazon.com/ec2/faqs/`, `https://docs.aws.amazon.com/AmazonRDS/latest/UserGuide/USER_ReadRepl.html`), `retrieved` (today, `YYYY-MM-DD`), `note` giving the real-world scale in words (EC2 launch ~minutes; ElastiCache and RDS replica creation minutes to tens of minutes, replica longest because of the data copy), that the value is the compressed game time per docs/07:47's fun-wins rule, and "UNVERIFIED: web access unavailable in the authoring environment, URL not opened", plus `"unverified": true` (precedent: T1's capacity entries and the `db_standby` note style).
2. Add two tests to `tests/test_calibration.gd` (static types, one message per assert):
   - `test_cache_faster_than_db`: `cache.latency` < `db_primary.latency` and `cache.S.capacity` > `db_primary.S.capacity` (strict).
   - `test_provisioning_order`: `provisioning.cache` < `provisioning.app` < `provisioning.replica` (strict), reading the three values as floats.
   Assert each key exists first with a clear message (same idiom as `test_every_mvp_row_priced`).

## Verify
- `factory test tests/test_calibration.gd` passes, then the full gate.
- Report a `key | value | real-world scale | source` table of the 3 entries, flagged as needing the owner's web-pass re-verification.

## Constraints
- Expected size: ~24 changed lines in `data/calibration.json` + ~20 in `tests/test_calibration.gd`. If much bigger, stop and report.
- Valid JSON, 4-space indent; static types in the test.

## Out of scope
- Changing `boot_ticks()`/`SYNC_TICKS` or any sim value; wiring calibration into the sim (later item).
- Editing docs/03 §9 or docs/07.
- The owner-side web pass that lifts the `unverified` flags — not a factory task; report it.
