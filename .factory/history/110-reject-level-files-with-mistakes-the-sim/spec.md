## Problem
Levels are data, and five are about to be written. The sim skips malformed events and patches without a word, and the validator only checks that those lists are arrays. A typo such as `"kind": "crsh"` or `"tiks_per_month"` passes every test, and the level just plays wrong.
## Acceptance criteria
- **AC1**: The validator reports every malformed event, patch and endpoint work entry, naming the file and field
- **AC2**: The validator reports unknown top-level fields
## Out of scope
- Dialogue and achievements (their own tickets add their fields)
