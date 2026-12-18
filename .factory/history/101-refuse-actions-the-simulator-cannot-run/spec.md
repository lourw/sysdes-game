## Problem
`queue_action` only checks config deploys. Anything else is accepted, and bad input is silently logged and ignored. Two rollouts on one node also overwrite each other, because each saves and restores pool values. Measured:
- Two overlapping rolling deploys on a 4-server pool leave it at -1 servers.
- A big-bang release that lands during a canary is wiped out when the canary finishes.
- `queue_action({"kind": "nope"})` returns "" as if accepted.
## Acceptance criteria
- **AC1**: A regression test reproduces the bug and passes after the fix: a second deploy or config deploy on a node is refused with a reason while one is queued or running there
- **AC2**: An unknown action kind, node or deploy strategy is refused with a reason and never reaches `action_log`
## Out of scope
- UI for showing the reason (items 052 and 053)
## Assumptions
- One rollout per node at a time. Queueing rollouts up is not supported.
