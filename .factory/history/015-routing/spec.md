## Problem
Reads, writes, jobs and static files go to different components. Players also need clear feedback when a class has nowhere to go.

## Acceptance criteria
- **AC1**: Each class goes only to downstream nodes that accept it, in the documented priority order
- **AC2**: Several healthy nodes of one type share traffic evenly
- **AC3**: A class with no accepting downstream is counted as an `unroutable` error on that node

## Constraints and references
- docs/03-simulation-model.md:104-118
- Writes cost 3 units at the DB
