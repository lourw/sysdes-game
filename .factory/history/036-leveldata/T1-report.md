Status: done
Gate: PASS (lint, test)
## Changed
- `sim/level.gd`: new typed `Level` (`class_name Level`, `extends RefCounted`) with statically typed fields and defaults per the packet schema; `from_dict()` does one `data.get(...)` per field with `int()`/`float()` casts; `load_file()` uses `FileAccess.open` + `JSON.parse_string` + `from_dict`, no error handling (T2's job). Doc comment cites docs/03 §2 and docs/05-mvp-scope.md:135.
- `sim/level.gd.uid`: Godot-generated uid, committed alongside the script.
- `tests/sim/test_level.gd`: new tests per packet.
## Tests
- `test_load_file_typed` in `tests/sim/test_level.gd`: proves the shipped `sourdough_slice.json` loads into typed fields (`id`, `length` as int 600, `read_share` 0.9, `curve[0][1]` 200.0, `targets` has `p99_ms`).
- `test_defaults_from_minimal_dict` in `tests/sim/test_level.gd`: proves unset optional fields take defaults (`noise` 0.0, `forecast` "", `palette` empty, `ticks_per_month` INF).
## Follow-ups
- None; validation (T2), wiring into `Simulator`, and JSON edits (T3) left out of scope as directed.
