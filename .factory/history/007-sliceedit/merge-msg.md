Add the M1 build screen: a palette of the four component types
(client, lb, app, db) beside a GraphEdit canvas (docs/05-mvp-scope.md).

The Design stays the source of truth: palette buttons, wire drags and
the - N + count stepper all mutate it first, and the canvas only
mirrors the result. Edges go through Design.add_edge, so invalid ones
(e.g. "Cycle") draw no wire and show their reason in a 3s status
label; instance counts clamp to 1..20.

Covered by tests/game/test_build_view.gd (GUT, instantiates the real
scene). .gitignore's build/ rule is anchored to the repo root so the
new game/build/ is tracked.
