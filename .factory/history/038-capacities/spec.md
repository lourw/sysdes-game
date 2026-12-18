## Problem
Capacities need the same treatment as prices. App throughput has no universal number, so its assumption must be written down.

## Acceptance criteria
- **AC1**: Cache and DB capacities cite a source, and the App req/s assumption is documented in docs/07-aws-calibration.md
- **AC2**: A test checks the real-world ordering: cache faster than DB, and provisioning time cache < app < replica

## Constraints and references
- docs/07-aws-calibration.md:36-54
- Needs web access. Same no-memory rule as prices
