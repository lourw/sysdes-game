Add BlueGreenDeploy: a second pool is billed at full running cost while the
old pool keeps serving (2x fleet, capacity never dips), the release lands
with a one-tick 100% traffic switch, and the old pool retires after a bake
window. Rollback switches traffic back in one tick and stops green billing;
it is log-only after retire and refund-safe on cancel. Adds Release.undo()
to reverse a landed release exactly.
