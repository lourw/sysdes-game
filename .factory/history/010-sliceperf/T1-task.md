## Goal
Know what one sim tick costs.
## Read first
- `sim/simulator.gd`
- `tests/sim/test_slice_level.gd`: how a run is set up
## Do
- `tests/sim/test_perf.gd` with `test_slice_tick_under_1ms`: run 600 ticks, measure with `Time.get_ticks_usec()`, print the mean, assert < 1000 µs.
## Verify
- The test passes and prints the number.
## Constraints
- ~30 lines, 1 file.
