Represent a design as a typed DAG in sim/design.gd: nodes carry type,
size, count, config and position; edges point the way requests travel.
add_edge refuses unknown nodes, self-loops, duplicates and cycles with
a reason, and topo_order() is deterministic (Kahn's, ties by insertion
order) so the sim can iterate nodes in a stable order.

Add to_dict/from_dict/duplicate_design so designs persist and copy
safely, including through JSON (count cast back to int).
