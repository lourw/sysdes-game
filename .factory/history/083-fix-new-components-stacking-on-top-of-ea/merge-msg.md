Place new components via position_offset instead of position: GraphEdit
lays out GraphNode children from position_offset, so every added
component landed at the default offset and stacked on the last one.

Also widen the vertical step from 100 px to 140 px so a stack of
components (app nodes are 111 px tall) never overlaps. Adds a
regression test that adds client/lb/app/db and asserts no two
rectangles overlap and each node sits at its design position.
