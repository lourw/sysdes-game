Add tests/helpers/player_input.gd (click, click_control, drag,
press_key via viewport.push_input) and refactor the wire drag
test to use it. Cover every build action (palette add, count
+/-, unplug, delete) and run action (Launch, 1x/4x, + server,
Retry) with real input events, never by emitting signals.

Also accept Godot 4.7's delete_nodes_request node-names argument
in build_view, and add a CLAUDE.md rule requiring a real-input
test for every new player action, enforced by test_docs.
