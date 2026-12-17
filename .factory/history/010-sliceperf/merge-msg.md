Add a perf guard and a perf mode so frame budget regressions surface early.

- tests/sim/test_perf.gd: headless benchmark of 600 slice ticks, fails if
  mean tick time exceeds 1 ms (measured 33.4 us).
- PerfProbe + `--perf` / web `?perf=1`: forces exactly 2,000 dots on the
  DotLayer (largest-remainder apportionment) and prints avg/worst frame
  time every 5 s in the console and a corner label.
- DotLayer gains force_dots and visible_dots(); normal rate-scaled dot
  path is unchanged. Docs: perf-mode steps in 04-tech-stack.md.
