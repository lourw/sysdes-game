Status: done
Gate: PASS (lint, test)
## Changed
- `sim/endpoints.gd`: new `Endpoints` (RefCounted) — `expand(work, rate)` maps each work item's op to a request class (`read`/`write`/`enqueue`→`job`/`static`→`static`) and accumulates `rate * count` (default 1), skipping unknown ops; `expand_all(endpoints, total)` weights each endpoint by `total * share` (no normalization) and merges. Pure static functions, no rng, static types throughout. Doc comment points at docs/03 §2.
- `sim/endpoints.gd.uid`, `tests/sim/test_endpoints.gd.uid`: written by Godot import.
- `tests/sim/test_endpoints.gd`: new GUT tests with the packet's hand-computed numbers.
## Tests
- `test_expand_reads_fan_out` in `tests/sim/test_endpoints.gd`: AC3 — 1,000 req/s × 3 reads = 3,000 reads/s.
- `test_expand_all_docs_example` in `tests/sim/test_endpoints.gd`: docs/03 endpoint example at 1,000 req/s gives exactly `{read: 2100, write: 50, job: 50, static: 250}`, summing to 2,450.
- `test_expand_default_count_is_one` in `tests/sim/test_endpoints.gd`: missing `count` costs 1 request.
- `test_expand_unknown_op_skipped` in `tests/sim/test_endpoints.gd`: `call` op yields `{}`.
Tests were written first and failed against the missing class before implementing.
## Follow-ups
- Slightly over the ~65-line estimate (~87 lines incl. both uid files); mostly doc comments, not a scope drift.
- Used a plain accumulation loop for the sum assertion instead of `Array.reduce` (project doesn't pin a 4.x feature string; avoid version-dependent API).
- Simulator wiring, `api` class tracking, bucket spread, bot traffic and `call` ops left out per packet.
