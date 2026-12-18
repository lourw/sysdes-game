DB Primaries now take a `standby` boolean: it doubles the node's monthly
cost (about one extra DB) and serves no traffic. A crash on a standby'd
primary starts an automatic FailoverOperation that errors writes for 30
ticks, then promotes the standby and ends the crash window so writes
recover early; a safe revive keeps short windows from double-restoring.
Without a standby the crash window itself is the restore-from-backup:
writes fail until it ends, no operation and no player action involved.

Covers AC1-AC3; docs/02 Failover bullets updated to match the sim.
