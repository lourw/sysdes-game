## Problem
Item 052 lets players place any component mid-run and says the sim already supports it. It doesn't: `add_app` only adds a server to a node that exists. If a node is put into the live design some other way, it serves traffic at once and is never billed (measured: 50 req/s on its first tick, monthly cost unchanged).
## Acceptance criteria
- **AC1**: An `add_node` action adds a component that is billed from the tick it is ordered and has no capacity until its boot time is over
- **AC2**: A duplicate id, an unknown type or a second primary DB is refused with a reason
- **AC3**: Removing the node while it boots stops its cost
## Out of scope
- UI (item 052). Wiring the new node is a config deploy, which exists.
