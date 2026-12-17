Verdict: PASS

## AC check
- AC3: ✅ Launch, speed buttons, "+ server" and Retry are each tested with
  real mouse input via PlayerInput.click_control; wiring is done by
  PlayerInput.drag. No emit or handler call in the test file (rg clean).
  Each assertion is causally tied to the click:
  - test_clicking_launch_starts_the_run: m.state only becomes "run" via
    _on_launch_pressed (game/main.gd:47-51); the test also asserts the
    drag created the edge (test_run_input.gd:60) before clicking.
  - test_clicking_4x_speeds_up_the_run: _clock.speed 4.0 then 1.0; only
    the button handlers set it (game/run/run_view.gd:21-22,63-64).
  - test_clicking_add_server_queues_it: clicks the run-view AddServer
    (created only by set_running(true), game/build/component_node.gd:61-70,
    so find_child cannot hit a hidden build-view button) and asserts the
    sim's action_log gets exactly one add_app
    (game/run/run_view.gd:105-107, sim/simulator.gd:46).
  - test_clicking_retry_returns_to_build: real 3-tick run to "result",
    then Retry click -> "build"; only _on_retry_pressed does that
    (game/main.gd:68-71).

## Tests
- `factory test tests/game/test_run_input.gd` -> PASS (fresh, 5s)
- `factory gate --item 95 --task 3` -> PASS lint, PASS test (cached on
  the identical clean tree at 85d870d)

## Findings
- [nit] `tests/game/test_run_input.gd:110`: wait loops are bounded by
  frame count (100), not time. The 3-tick run takes ~0.6s at 1x (5
  ticks/s), so above ~170fps the loop would expire before "result".
  Fine at observed ~60fps; a wait_seconds bound would be robust.
- [nit] Packet expected ~80 changed lines; file is 118 (+1 .uid). Over
  but not "much bigger"; extras are doc comments and the documented
  _hide_gut_panel workaround (test_run_input.gd:18-23).

## Notes
- Commit touches only tests/game/test_run_input.gd (+.uid); sim/ and
  addons/ untouched; no game/ fix needed; no debug code.
- add_component/_place setup matches the T1/T2 pattern; every AC3 action
  is real input.
