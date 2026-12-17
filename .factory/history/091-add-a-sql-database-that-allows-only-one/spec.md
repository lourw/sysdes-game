## Repro
1. In the build view, add a client, an app and two dbs.
2. Wire client to app, then app to both dbs, and press Launch.

## Expected
One primary (master) database takes all the writes. Reads scale through read replicas, and writes scale only with a bigger primary.

## Actual
Both wires are accepted, and the sim splits reads and writes evenly between the two dbs. That is free write scaling with no sharding or sync cost.

## Suspected area
- `sim/design.gd:25-37`: `add_edge` has no rule about how many databases can be wired
- `sim/simulator.gd` (`step`): splits throughput evenly over all downstream nodes
- `docs/03-simulation-model.md:116`: the "split evenly" rule doesn't exclude primaries

## Acceptance criteria
- **AC1**: a regression test reproduces the bug and passes after the fix: once one db is wired, a wire into any other db is refused with "Only one primary database can take writes", including from a different app server
- **AC2**: after the first db is unwired or deleted, another db can be wired; several apps can still share one db
- **AC3**: the docs say the MVP database is SQL with a single write primary, and that sharding and NoSQL databases come later

## Out of scope
- Read replicas themselves (017, 024) and standby failover (030)
- Sharding, NoSQL databases, and several services with their own databases
- Adding a read replica hint to the message; replicas can't be placed yet

## Assumptions
- Owner's decision on 2026-12-17: the database is SQL, and scaling it horizontally is not a concern for now
- The rule covers the whole design, because all apps in an MVP level belong to one service
- The component type id stays `db`
