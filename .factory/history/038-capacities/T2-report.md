Status: done
Gate: PASS (lint, test)
## Changed
- `docs/07-aws-calibration.md`: +4 lines. New `### App req/s assumption` subsection inserted directly after the Capacity & latency method table, before the fun-wins rule. States the assumption (~150–350 req/s per vCPU for a typical JSON API, the "documented assumption" the table row at :45 asks for); adopted working capacities App S/M/L = 300 / 700 / 1,500 req/s matching the docs/03 §9 placeholders, i.e. ~150 / 350 / ~190 req/s/vCPU on t3.small (2 vCPU, treated conservatively at sustained CPU — burstable), m6i.large (2 vCPU), m6i.2xlarge (8 vCPU); per-endpoint `work` multipliers keep it honest; vCPU counts and req/s band await a published-benchmark pin (intended sources techempower.com/benchmarks and aws.amazon.com/ec2/instance-types), flagged pending owner verification (no web access in the sandbox).
- `data/calibration.json`: +27 lines. Three entries interleaved right after their price entries, same shape as T1's `cache.*.capacity` entries:
  | key | value | unit | aws | source | retrieved | unverified |
  |---|---|---|---|---|---|---|
  | `app_server.S.capacity` | 300 | req/s | EC2 t3.small, typical JSON API throughput | https://www.techempower.com/benchmarks/ | 2026-12-18 | true |
  | `app_server.M.capacity` | 700 | req/s | EC2 m6i.large, typical JSON API throughput | https://www.techempower.com/benchmarks/ | 2026-12-18 | true |
  | `app_server.L.capacity` | 1500 | req/s | EC2 m6i.2xlarge, typical JSON API throughput | https://www.techempower.com/benchmarks/ | 2026-12-18 | true |
  Each `note` carries the assumed req/s-per-vCPU band, the vCPU counts used (2/2/8), the burstable-t3.small conservative treatment, and the exact "UNVERIFIED: web access unavailable in the authoring environment, vCPU counts and req/s band pending owner verification" sentence.
- No changes to `sim/`, `game/`, tests, or other docs.
## Tests
- `tests/test_calibration.gd` (focused `factory test`): PASS — schema-checks every entry including the 3 new ones (value > 0, non-empty unit, https source, yyyy-mm-dd retrieved).
- `factory gate --item 38 --task 2`: PASS (lint, test).
## Follow-ups
- **Owner web pass (not a factory task)**: open https://www.techempower.com/benchmarks/ and https://aws.amazon.com/ec2/instance-types/ to pin the ~150–350 req/s/vCPU band and confirm the 2/2/8 vCPU counts, then remove `"unverified": true` from `app_server.{S,M,L}.capacity`. All three entries need this re-verification. Same pass should also lift T1's flags and tick docs/07 "To do" line for capacity benchmarks.
- Replacing the docs/03 §9 placeholders with the calibrated numbers and wiring capacities into `sim/` stays a later item per packet.
