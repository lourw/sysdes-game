Add a "Clear" button to the canvas toolbar that wipes the design back to
the starting state: a single fresh, unwired client_1 on the canvas and in
the Design. A confirmation dialog guards against stray clicks; cancelling
leaves the design untouched. The button hides with the rest of the build
controls during a run and on the result screen.

Adds BuildView.clear_canvas() (locked-safe) plus real-click tests for
confirm, cancel and visibility, and teaches click_control to hit controls
inside embedded dialogs. Docs updated (05, 06).
