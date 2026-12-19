## Problem
`docs/03` section 3 says a class with no accepting component becomes errors ("your writes have nowhere to go"). The sim records the class in the snapshot but counts no errors, unless the node has no outgoing wires at all. An App wired only to a read replica loses every write, and the run still shows 0% errors.
## Acceptance criteria
- **AC1**: A regression test reproduces the bug and passes after the fix: requests that need a class no wired component accepts count as errors, on the App and in the run
## Out of scope
- New warnings in the editor (item 041)
