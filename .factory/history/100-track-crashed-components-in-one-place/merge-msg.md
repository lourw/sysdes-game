Crash was recorded twice: as a `crashed` flag and by zeroing the pool's
server count, so revive() and rolling deploys fought over `servers` and
could restore the wrong count or push it negative. Replicas also never
got the flag, so the App routed reads into crashed replicas.

A crash is now only a flag on ComponentSim; the simulator turns it into
zero capacity and reports healthy=false from it, Operations own the pool
alone, and every component type — replicas included — gets the same
crash edges so App routes reads around crashed replicas.
