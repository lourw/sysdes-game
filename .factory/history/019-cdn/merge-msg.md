Add a CDN edge tier that absorbs ~95% of static requests at ~10 ms and
forwards the 5% misses to the origin App (docs/03 §5 CDN row, §3 rule 5).
Without a CDN the App keeps absorbing and serving static on its own
capacity, so the node stays optional. The CDN meters gb_served per tick
(edge hits x avg asset size) into the snapshot for future per-GB billing.

Adds a generic report() hook in ComponentSim, merged into snap.nodes by
the simulator's tick loop, so metered components can extend the snapshot
without touching to_dict().
