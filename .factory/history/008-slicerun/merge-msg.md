Drive the simulation from a SimClock (5 ticks/s at 1x, 20 at 4x) so playback
is frame-rate independent, and stop cleanly at the level's length.
Draw all traffic dots through a single MultiMeshInstance2D capped at 3,000,
with density proportional to edge rate.
Tint nodes by utilization via a shared Health helper and show cash, p99,
error rate and tick in the run HUD.
