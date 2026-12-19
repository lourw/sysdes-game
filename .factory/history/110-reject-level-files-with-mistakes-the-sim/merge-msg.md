Validate events, patches and endpoint work, and reject unknown
top-level fields, so malformed level files fail loudly instead of
being silently skipped by Events/Simulator/Endpoints.

Error entries mirror what the sim would drop (bad kind, missing
node/at/duration, degrade factor, patch name/deadline, work op and
count); keys starting with "_" stay allowed as notes. FIELDS must be
extended whenever a ticket adds a level field.
