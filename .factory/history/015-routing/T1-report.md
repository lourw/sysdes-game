Status: done
Gate: PASS (lint, test)
## Changed
- `sim/router.gd`: new pure static `Router` (RefCounted) with `PRIORITY` and `ACCEPTS` consts per docs/03 §3 + component table, `accepts(type_name, cls)` (unknown types accept nothing), and `targets(cls, downs)` returning lowest-rank accepting ids in input order (chain-external accepting types rank after all chain types; empty Array when nothing accepts).
- `tests/sim/test_router.gd`: 9 hand-computed GUT tests covering the packet's accepts/targets cases plus unknown-type.
- `docs/03-simulation-model.md`: 1-paragraph note after §3 rule 6 recording the DECIDED interpretation (highest tier present takes all traffic; accepts-all fallback keeps lb -> app reads working).
- `sim/router.gd.uid`, `tests/sim/test_router.gd.uid`: Godot-generated, committed alongside scripts.
## Tests
- `test_accepts_membership` / `test_accepts_unknown_type_is_false` in `tests/sim/test_router.gd`: per-class acceptance per the component table; unknown type accepts nothing.
- `test_targets_replica_outranks_db`, `test_targets_replica_never_takes_writes`, `test_targets_nowhere_to_go`, `test_targets_lb_outranks_app_for_api`, `test_targets_accepts_all_fallback`, `test_targets_static_to_app`, `test_targets_input_order_inside_tier`: prove AC1 — each class goes only to accepting downstream nodes, in documented priority order, ties in input order.
- `factory test tests/sim/test_router.gd`: PASS. `factory gate --item 15 --task 1`: PASS (lint, test).
## Follow-ups
- Packet said to use `assert_array_eq`, which does not exist in the vendored GUT; used `assert_eq` (element-wise `==`, the style the rest of the repo uses).
- `targets("job", ...)` currently returns accepting lb/app ids (empty priority chain ⇒ all accepting types tie); intended behavior arrives with Queue/Worker tiers in a later task. Even split (T2), `unroutable` recording (T3), and simulator integration untouched per packet.
