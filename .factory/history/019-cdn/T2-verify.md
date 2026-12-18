Verdict: PASS

## AC check
- AC2: ✅ `test_app_absorbs_static` locks the rule itself ("static" absent
  from `forward_classes()`, exact list `["api","read","write","job"]`) and
  `test_static_loads_app_capacity` locks the capacity half: client→app(S,
  μ300)→db(M sink), noiseless 400 req/s, `rho ≈ 400/300` exactly (rho is
  computed pre-cap, node_model.gd:36, and backpressure cannot move it),
  `unroutable` lacks "static", `error_rate == 0.0` (all max_queue INF, so
  drops are only possible via unroutable/terminal paths the design avoids).
  Breaking either the absorb rule or the full-in_rate charge fails the
  tests; the routing half is covered by pre-existing
  `test_router.test_targets_static_to_app` (tests/sim/test_router.gd:44).
  Focused run fresh: PASS (bogus-file control FAILs, so the PASS is not
  vacuous). `factory gate --item 19 --task 2`: PASS lint, PASS test.

## Packet fidelity
- Three files at 5248cb4 are byte-identical to bd02061
  (`git diff bd02061 5248cb4 -- <files>` empty).
- app_sim.gd change is comment-only (3-line refresh at
  sim/components/app_sim.gd:105-108); docs/03:224 reference is exact;
  no CDN-awareness branch; return list unchanged.
- Changeset size matches the constraint: 3 files, +43/−2 (in ef8b956).
- T1's files (cdn.gd, registry.gd, router.gd, test_cdn.gd) untouched by
  the T2 commits. No debug code; tabs and static types hold.

## Findings
- [nit] `5248cb4ebbfa` is an empty commit: T2's content landed in
  ef8b956 and a second, empty commit with the same message follows
  (the sha recorded as T2's commit carries no diff). Scenario: none —
  trees are identical and tests are green; history is just untidy.
  Fix: drop the empty commit on rebase/land if the flow allows.
