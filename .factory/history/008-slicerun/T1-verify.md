Verdict: PASS

## AC check
- AC1: ✅ `tests/game/test_sim_clock.gd::test_rate_is_frame_rate_independent` (60×1/60 s and 10×0.1 s both total 5 ticks at 1×) and `test_4x_gives_20_ticks` (60×1/60 s at 4× totals 20). Not tautological: a frame-driven clock returns 60/10 instead of 5/5, and an implementation that drops the remainder returns 0 for the 0.1 s case (checked numerically). `test_cap_is_20_ticks_per_call` covers the 20-per-call cap (`sim_clock.gd:19`, mini with MAX_TICKS_PER_CALL).

## Evidence
- Packet items all present: `SimClock extends RefCounted` with `TICKS_PER_SECOND := 5.0`, `speed`, remainder-keeping `advance` (`game/run/sim_clock.gd:8-21`); `RunView` with `start()`, `_process` stepping, `snapshot_ready`, 1×/4× buttons wired in `_ready` (`game/run/run_view.tscn:23-29`), stops at `length` (`run_view.gd:35-38`).
- `tests/game/test_run_view.gd` (fix commit) proves stops-at-length: exactly 3 snapshots for length 3, `is_processing()` false after, and a post-stop `_process` adds nothing — the pre-fix code fails this via direct `_process` calls.
- Focused tests: `factory test tests/game/test_sim_clock.gd` PASS; `factory test tests/game/test_run_view.gd` PASS; `factory gate --item 8 --task 1` PASS (lint + test).
- Constraint ~80 lines, no drawing: ✅ (~65 lines across the three files). No debug leftovers; static types throughout; no `randf`/`randi`.

## Findings (FAIL only if at least one is blocking)
- [nit] `game/run/run_view.gd:39`: a multi-tick frame emits only the last snapshot (earlier ones in the same `_process` call are stepped but never emitted). Fine for rendering-latest playback and uncontradicted by the packet, but worth a comment so a later task doesn't read it as a lost-snapshot bug.

No blocking findings.
