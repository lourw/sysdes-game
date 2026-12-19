Add CauseChain: find the first failing p99 window of a run and explain it
as an ordered root-to-breach chain (docs/03 §10).

The root prefers an unhealthy node at the breach moment, else highest
backlog, then highest rho; explain() emits crash-preferred steps walking
the design's edges downstream and always ends at the breached p99 target.
Pure data in/out, snapshots or their dict form, so JSON replays work.
Gives the debrief UI a ready-made cause chain without touching the sim.
