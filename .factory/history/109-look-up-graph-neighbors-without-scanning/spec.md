## Problem
`docs/05` gives a 900-tick run with 30 nodes 300 ms. Measured on the owner's machine, 30 nodes and 155 edges take about 3,700 ms, or 4.1 ms per tick. The only performance test covers 3 nodes, so nothing caught it. Every `downstream()` call scans all edges and builds a new array, several times per node per tick. Tracers take another 1,400 ms. This ticket fixes the lookups and adds a test at the real size; item 035 owns the final budget.
## Acceptance criteria
- **AC1**: `Design.downstream` and `upstream` read a cached neighbor list that is rebuilt only after the graph changes
- **AC2**: A performance test runs the 30-node design and fails above 3 ms per tick
## Out of scope
- Reducing the 200 tracers or changing the 300 ms budget: that needs an owner decision
