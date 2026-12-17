Verdict: PASS

## AC check
- AC3: ✅ test_json_round_trip stringifies, parses, and compares to_dict() output; an explicit typeof==TYPE_INT check (tests/sim/test_design.gd:58) pins the count cast, which dict equality alone (3 == 3.0 in GDScript) would miss. test_duplicate_is_independent mutates nested props and edges on both copy and original in both directions — fails on any shallow copy.

## Findings (FAIL only if at least one is blocking)
- [nit] sim/design.gd:92: only top-level `count` is cast back from JSON floats; ints nested inside a node's `config` dict would reload as floats. Packet scopes the cast to `count` only, so not blocking; revisit if config ever holds ints.
- [nit] sim/design.gd:88-96: from_dict trusts its input (crashes on a non-Dictionary `d` or a malformed edge via e[0]). No validation required by the packet; only reachable from corrupted save data.

## Notes
- factory test tests/sim/test_design.gd: PASS. factory gate --item 5 --task 2: PASS (lint, test).
- to_dict is a deep copy (sim/design.gd:82-83); from_dict preserves node insertion order (topo_order tie-break) and appends edges verbatim, intentionally bypassing add_edge validation for already-validated saved designs. duplicate_design = from_dict(to_dict()), no aliasing either direction.
- Scope: 47 added lines vs ~45 budget; purity and determinism rules hold.
