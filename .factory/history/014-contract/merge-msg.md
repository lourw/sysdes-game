Replace the simulator's per-type branches (SINKS, _mu/_cost/_base) with a
ComponentSim contract and a type registry in sim/components/; Client, LB,
App and DB become subclasses carrying the same tables, so the tick loop
dispatches only through the shared interface. Add a backward pass that
fills per-node response_time and error_rate in each snapshot, weighted by
real edge rates. Cache the topological order behind Design.version so it
is recomputed only when the graph actually changes.
