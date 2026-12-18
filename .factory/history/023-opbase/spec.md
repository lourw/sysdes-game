## Problem
Live changes take time. Provisioning, deploys and failovers need one base that advances each tick, costs money and can be cancelled.

## Acceptance criteria
- **AC1**: An action queued during a tick starts an Operation at the next tick and is written to the action log
- **AC2**: A provisioned node costs money while booting and takes traffic only after its health check
- **AC3**: Removing a node stops its cost on the next tick

## Constraints and references
- docs/03-simulation-model.md:262-290
- docs/02-core-loop.md:108-121
- Replaces the slice's add_app
