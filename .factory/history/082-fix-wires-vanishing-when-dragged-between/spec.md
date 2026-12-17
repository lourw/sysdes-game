## Repro
1. Open the build view. Add an lb next to the client.
2. Drag from the client's right port to the lb's left port and release.

## Expected
The wire stays drawn and the design gains the edge client_1 -> lb_1.

## Actual
The wire disappears and no edge is added, so Launch can never open. Godot logs:
`Error calling from signal 'connection_request' to callable: 'Control(build_view.gd)::_on_connection_request': Method expected 5 argument(s), but called with 4.`
Reproduced headless on Godot 4.7.2 with simulated mouse events.

## Suspected area
- `game/build/build_view.gd:126-133`: the handler takes a fifth `_type` argument that GraphEdit does not send
- `tests/game/test_build_view.gd:37-57`: tests emit the signal by hand with 5 arguments, which hid the bug

## Acceptance criteria
- **AC1**: a regression test reproduces the bug and passes after the fix: it drags between two ports with real mouse events, then finds the edge in the design and one wire on the canvas
- **AC2**: every test that emits `connection_request` by hand passes the same 4 arguments Godot sends

## Out of scope
- Where new components are placed
- Port types and connection rules
