Status: done
Gate: PASS (lint, test)
## Changed
- `sim/router.gd`: added `CLASSES` const (typed `Array[String]` so it can be returned from an `Array[String]` method — the packet's untyped `:=` form fails Godot's runtime array-type check in `LbSim.forward_classes`) and static `unroutable(classes, downs)` returning the classes whose `targets()` is empty, in input order.
- `sim/components/component_sim.gd`: added `forward_classes() -> Array[String]` returning `[]` (sinks forward nothing).
- `sim/components/client_sim.gd`: override returns `["api"]` (fan-out happens at the App).
- `sim/components/lb_sim.gd`: override returns `Router.CLASSES`.
- `sim/components/app_sim.gd`: override returns `["api", "read", "write", "job"]` (App absorbs `static`, docs/03:222).
- `sim/simulator.gd`: in the forwarding loop, after `_design.downstream(id)` and before the empty-downs `continue`, forwarding nodes record `res["unroutable"] = Router.unroutable(fwd, downs_types)` built from `str(_design.nodes[d]["type"])`. Scalar error counting (both sites) untouched; no type-string literals added, so `test_simulator_has_no_type_checks` still passes.
- `tests/sim/test_router.gd`, `tests/sim/test_simulator.gd`: new tests (see below).
## Tests
- `test_unroutable_lists_classes_with_no_target` in `tests/sim/test_router.gd`: `unroutable(["api","read","write","job"], {"rep0":"replica"})` is `["api","write","job"]`.
- `test_unroutable_classes_recorded_on_nodes` in `tests/sim/test_simulator.gd`: client -> app -> rep0, seed 12345, one step: app's `unroutable` is `["api","write","job"]` (only read accepted), client's is `[]` (api reaches the App), rep0 (sink) has no `unroutable` key.
- `test_lb_without_downstream_is_all_unroutable` in `tests/sim/test_simulator.gd`: client -> lb with no downstream: lb's `unroutable` is all of `Router.CLASSES` in order.
- Both focused files pass; full `factory gate --item 15 --task 3` passes (lint + test).
## Follow-ups
- The packet's `assert_array_eq(...)` calls don't exist in the vendored GUT (no `assert_array*` asserts); used `assert_eq` like the existing router tests — same deep array comparison.
- Feeding unroutable classes into `error_rate`/cash stays out of scope per packet (later item); scalar zero-downstream counting unchanged.
