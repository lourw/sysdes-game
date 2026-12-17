Dragging a component only moved its GraphNode position_offset, so a run
still drew components from the stale design position.

Connect position_offset_changed in build_view.gd so a drag writes the
node's canvas position back to design.nodes[id]["position"]; the run
layout then reads the player's current layout. Adds a drag regression
test that fails before the fix and passes after.

T1 (fitting a separate run view) was superseded by 089.
