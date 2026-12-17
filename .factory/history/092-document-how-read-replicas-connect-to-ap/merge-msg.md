Spelling out replica wiring was missing: players could assume replicas
absorb reads on their own. The docs now say an app must be wired to
each replica it reads from, and that an unwired replica serves nothing
while still costing money. Replication from the primary is documented
as automatic, never hand-wired, request-free, and drawn as a dashed
line. Pins the new wording with a docs test.
