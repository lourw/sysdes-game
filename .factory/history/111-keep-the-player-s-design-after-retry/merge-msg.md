Retry returned to build mode with an empty canvas, throwing away the
design the player just watched fail. Keep the design (nodes, wires,
positions, counts) and instead reset each node to its build-mode look:
drop the health tint and run metrics label and restore the build-mode
server count, so the player can fix what broke and launch again.
Adds clear_metrics() on build_view/component_node, replaces the
reset-on-retry flow tests with real-input regression tests, and updates
docs/01, docs/02 and open-questions to match.
