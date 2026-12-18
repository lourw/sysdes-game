## Goal
Document the App Server req/s assumption in `docs/07-aws-calibration.md` (AC1 requires it in that doc) and record `app_server.S/M/L.capacity` entries in `data/calibration.json`, derived from it. App throughput has no universal number — docs/07:45 says the deliverable is a **documented assumption**. Use the offline pattern T1 established and that was accepted (commit e27a7cb): every number is either cited to an in-repo doc or carried with a named source URL and `"unverified": true`.

## Rescope context — do NOT block
This build sandbox has no web access. The previous attempt returned `blocked` because this packet demanded opening live URLs. That requirement is removed: **completing the task offline with `unverified`-flagged entries is the accepted, expected outcome** (T1 did exactly this and passed). Never return "blocked: no web access". If web access happens to exist, use it and drop the flags.

Rule for numbers: allowed only if (a) already documented in `docs/` (cite doc + line), or (b) simple arithmetic on such numbers, or (c) accompanied by a named source URL and `"unverified": true` with an "UNVERIFIED: web access unavailable in the authoring environment" note.

## Read first (only these; use the line ranges)
- `docs/07-aws-calibration.md:40-49`: the Capacity & latency method table (the App Server req/s row at :45 literally asks for "a documented assumption ... ~X req/s per vCPU") and the fun-wins rule at :49.
- `docs/03-simulation-model.md:349-357`: the placeholder table — App S/M/L = 300 / 700 / 1,500 req/s. These are in-repo documented numbers; your values adopt them.
- `data/calibration.json:6-26`: the existing `app_server.S/M/L` price entries (instance types t3.small / m6i.large / m6i.2xlarge, also docs/07:15).
- `data/calibration.json:142-150`: T1's `cache.S.capacity` entry — copy this shape exactly, including `note` phrasing and `"unverified": true`.
- `tests/test_calibration.gd:54-77`: the schema every entry must satisfy.

## Do
1. In `docs/07-aws-calibration.md`, insert a `### App req/s assumption` subsection directly after the method table (after :47, before the fun-wins rule at :49). Keep it under 8 lines. It must state:
   - The assumption: a typical JSON API serves **~150–350 req/s per vCPU** (a documented assumption per the table row above it).
   - The adopted working capacities: App S/M/L = 300 / 700 / 1,500 req/s, matching the 03 §9 placeholders, i.e. ~150 / 350 / ~190 req/s/vCPU on t3.small (2 vCPU, treated conservatively at sustained CPU — burstable), m6i.large (2 vCPU), m6i.2xlarge (8 vCPU).
   - That per-endpoint `work` multipliers keep it honest.
   - That the vCPU counts and the req/s band await a published-benchmark pin (intended sources: `https://www.techempower.com/benchmarks/`, `https://aws.amazon.com/ec2/instance-types/`), flagged pending owner verification — the build sandbox had no web access.
2. Add 3 entries to `entries` in `data/calibration.json`, each interleaved right after its price entry (like `cache.S.capacity` sits after `cache.S`); key names are fixed — T3's test reads them:

| key | value | `"unit"` | `"aws"` |
|---|---|---|---|
| `app_server.S.capacity` | 300 | `req/s` | EC2 t3.small, typical JSON API throughput |
| `app_server.M.capacity` | 700 | `req/s` | EC2 m6i.large, typical JSON API throughput |
| `app_server.L.capacity` | 1500 | `req/s` | EC2 m6i.2xlarge, typical JSON API throughput |

   Each entry: `value`, `unit`, `aws`, `source` (`https://www.techempower.com/benchmarks/`), `retrieved` (today, `YYYY-MM-DD`), `note` (the assumed req/s-per-vCPU band, the vCPU counts used, the burstable-t3.small treatment, and "UNVERIFIED: web access unavailable in the authoring environment, vCPU counts and req/s band pending owner verification"), `"unverified": true`.

## Verify
- `factory test tests/test_calibration.gd` passes (schema-checks every entry).
- Report the assumption (band, adopted values, intended sources) and the 3-entry table, flagging all three as needing the owner's web-pass re-verification.

## Constraints
- Expected size: ~25 changed lines in `data/calibration.json` + ~8 in `docs/07-aws-calibration.md`. If much bigger, stop and report.
- Valid JSON (commas!), 4-space indent. Doc keeps the surrounding file's style.
- Don't touch: `sim/`, `game/`, tests, other docs.

## Out of scope
- Cache/DB capacities and latencies (T1). Provisioning times and the ordering test (T3).
- Replacing docs/03 §9 placeholders or wiring anything into `sim/` — later item.
- The owner-side web pass that lifts the `unverified` flags — not a factory task; report it.
