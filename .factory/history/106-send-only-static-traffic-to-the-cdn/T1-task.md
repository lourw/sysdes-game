## Goal
Each component knows what fraction of its incoming traffic is static.
## Read first (only these)
- `sim/request_mix.gd`: where level shares are computed
- `sim/components/component_sim.gd`: the contract
- `sim/components/client_sim.gd`: the source
- `sim/simulator.gd` (`step`): the forward loop that fills `incoming`
- `tests/sim/test_request_mix.gd`: style
## Do
- Add `RequestMix.static_share(level) -> float`: shares of endpoints whose work is non-empty and all `static`, divided by the sum of shares; 0.0 without endpoints.
- Add to `ComponentSim`: `var static_fraction: float = 0.0` and `func edge_static_fraction(_to: ComponentSim) -> float`, returning `static_fraction`. `ClientSim` sets `static_fraction` from the level in `_init`. `AppSim` returns 0.0 for its edges.
- In the forward loop keep `static_in` (id to req/s). Before `outbound_shares`, a node that isn't a source gets `static_fraction = static_in / in_rate` (0.0 at no traffic). Each edge adds `rate * edge_static_fraction(target)` to its target.
## Verify
- In `tests/sim/test_request_mix.gd`: `test_static_share` (static endpoint 0.25 and read endpoint 0.75 give 0.25; none gives 0.0), and `test_static_fraction_passes_through_an_lb` (client, lb, App S, DB M at 100 req/s: after one step the app's `static_fraction` is 0.25).
- No existing number may change.
## Constraints
- Expected size: ~45 changed lines plus tests.
