Add sim/router.gd: per-class PRIORITY/ACCEPTS tables from docs/03 §3 with
accepts(), targets(), split() and route(), so each request class goes only
to accepting downstreams, highest tier first, shared evenly across healthy
nodes of that tier.

Wire unroutable feedback into the snapshot: components declare
forward_classes() and each node records the classes with no accepting
downstream, giving players clear "your writes have nowhere to go" hints.

Tiers for cache/queue/worker/CDN types arrive with those components.
