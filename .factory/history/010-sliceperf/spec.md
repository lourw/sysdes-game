## Problem
The choice of Godot depends on the web build holding 60fps with 2,000 dots. The owner needs measured numbers at playtest 1.

## Acceptance criteria
- **AC1**: A headless benchmark reports the mean tick time for the slice and fails above 1 ms
- **AC2**: Running with `?perf=1` (or `--perf`) shows 2,000 dots and logs average and worst frame time every 5 seconds

## Constraints and references
- Out: optimizing beyond these budgets
- The browser measurement itself is done by the owner at the checkpoint
