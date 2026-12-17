_on_connection_request declared a 5th _type argument that Godot never
sends, so real port drags failed the call before design.add_edge ran
and the wire vanished. Match the handler to the 4-argument signal and
update the 12 hand-emitted connection_request calls in the tests to
pass the same 4 arguments. Adds a regression test that drags between
two ports with real mouse events and asserts the edge in the design
and the wire on the canvas.
