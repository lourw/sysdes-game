Add the first end-to-end tick loop: Simulator steps Client -> LB -> App(s) -> DB
using the §9 placeholder capacities, returning a Snapshot with per-node metrics,
per-edge rates, p99, error rate and cash each tick (docs/03-simulation-model.md).

Cash follows the §9 monthly economy (revenue per successful request, costs per
ticks_per_month, may go negative). Actions are queued, logged, and add_app grows
an App with the 60-tick boot while cost starts immediately, so replaying the
action log over the same design, level and seed reproduces byte-identical
snapshots.
