## Problem
Flash-spike levels teach buffering. A queue must acknowledge at once, hold backlog, and feed workers at the speed they can manage.

## Acceptance criteria
- **AC1**: A Queue acknowledges in about 2 ms, sends downstream at most the workers' capacity, and shows the rest as lag
- **AC2**: A full queue drops jobs
- **AC3**: Workers run each job's work, such as DB writes

## Constraints and references
- docs/03-simulation-model.md:211-230
