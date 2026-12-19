Verdict: PASS

## AC check
- AC1: ✅ `test_finds_window_root_and_tick` (tests/sim/test_cause_chain.gd:38) drives a saturated db (backlog 400, rho 1.4), asserts root=="db", tick==12, p99==0.160. The test is falsifiable: dropping peak-index tracking gives tick 10, a lexicographic root pick gives "app". `test_crash_precedes_high_rho` proves the failure-at-that-moment rule beats backlog+rho. Chain *steps* ("ends at the breached target") are T2's explain(); T1 correctly returns only the root/tick/value data.

## Evidence
- Window scan in sim/cause_chain.gd mirrors Scorer.evaluate exactly: same `range(0, size, WINDOW)` boundaries, same strict `>` vs `p99_ms/1000.0`, same `_num` Snapshot-or-dict handling (verified against sim/scorer.gd and sim/snapshot.gd property names).
- grace_windows deliberately ignored with comment, per packet.
- `factory test tests/sim/test_cause_chain.gd` → PASS; `factory gate --item 34 --task 1` → PASS (lint, test).
- Scope clean: only sim/cause_chain.gd(+.uid), tests/sim/test_cause_chain.gd(+.uid); scorer/snapshot/game untouched. No debug code. Both .uid files committed as asked.

## Findings
- [nit] `tests/sim/test_cause_chain.gd:38`: no test separates the backlog rule from the rho rule — in that test db has both the highest backlog and the highest rho, so swapping the two categories' order would still pass. The lexicographically-smallest tie-break is also untested. Packet only required these three tests, so not blocking. Fix: add a node with higher rho but lower backlog than another.
- [nit] `sim/cause_chain.gd:41`: with several unhealthy nodes the code returns the lexicographically smallest; the packet's "failed node with the highest ρ or backlog" is ambiguous here. Fine for T1, but T2 should pin the choice down.
- [nit] ~125 added lines vs the packet's ~60 estimate (comment-heavy, no scope creep); flagging only because the packet asked to report much-larger diffs.
