Verdict: PASS

## AC check
- AC2: ✅ `test_unusable_files_read_as_null` covers missing file, corrupt json (`{oops`), non-dict root (`[]`), version 2, node without type, and edge to unknown node — all assert `read()` returns null with no crash. The store half of AC2 is proven; the "opens the starting canvas" half lives in `game/main.gd`, which this packet explicitly forbids touching (later task). Empty (zero-byte) files hit the same `json.parse(...) != OK` branch proven by the `{oops` case.

## Findings (FAIL only if at least one is blocking)
- [nit] `game/design_store.gd:44`: `int(data["version"]) != VERSION` accepts `version: 1.5` since `int(1.5) == 1`; spec says version must *equal* 1. Scenario: hand-edited save with `{"version": 1.5, ...}` loads instead of returning null. Fix: require `typeof(data["version"]) == TYPE_INT or float == float(VERSION)` (e.g. reject non-integral floats).
- [nit] `tests/game/test_design_store.gd:38`: no explicit empty-file (`_write_raw("")`) case despite AC2 naming "empty"; it passes today via the parse-error branch but nothing pins it. Also note a *valid* zero-node save (`{"version":1,"nodes":{},"edges":[]}`) reads back as an empty Design, not null — allowed by the packet's validity rules, but main.gd must treat a node-less design as unusable to satisfy AC2's "one client" wording.
- [nit] Diff is 142 lines vs the ~80 estimate, but content matches the packet exactly (5 spec'd functions + 3 validators, 2 spec'd tests); no scope creep.

Verified: `factory test tests/game/test_design_store.gd` PASS; `factory gate --item 97 --task 1` PASS (lint, test). Diff touches only the 2 new files + `.uid`; `sim/`, `game/main.gd`, `addons/` untouched. `add_edge`'s `""`-on-success contract confirmed at `sim/design.gd:28-45`. Round-trip test is non-tautological: with `sort_keys=true` the key-order assert (`lb_1` before `app_1`, line 30) would fail, as would every null-case assert if validation were dropped.
