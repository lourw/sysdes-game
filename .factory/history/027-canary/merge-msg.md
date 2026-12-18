Add canary deploy: the LB split steps 5% / 25% / 100% between old and new,
one 65-tick boot window per stage (docs/03:300). One pool: the canary weight
blends the per-server mu, so capacity is the exact weighted old/new split and
landing is bit-identical to big-bang; it rides the existing pool at no cost.

Add halt_deploy: a player halt at any stage restores the pre-deploy mu the
same tick and discards the release (docs/02:130-132); with no live canary on
the node it is a log-only no-op.
