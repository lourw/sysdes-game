## Problem
The editor, the simulator, saved templates and reference solutions all exchange a design. They need one shared format that does not depend on the UI.

## Acceptance criteria
- **AC1**: Adding an edge that makes a cycle, duplicates an edge, or names an unknown node is refused with a reason
- **AC2**: `topo_order()` puts every node after all nodes that feed it, and is the same on every call
- **AC3**: A design survives `to_dict` / `from_dict` unchanged, including through JSON

## Constraints and references
- Out: port type rules (milestone 4), UI
