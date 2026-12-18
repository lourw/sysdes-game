Simulator._init now keeps its own deep copy of the design
(duplicate_design), so removes and config deploys mutate the run's
graph, never the caller's object. This fixes runs replaying
differently when the same design object was reused.

Adds Simulator.live_design() (read-only) for mid-run graph access,
a sentence in docs/03 §7b, and regression tests covering the
unchanged-caller invariant and identical replays incl. the first
tick after a remove.
