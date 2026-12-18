Replace the "4.6 × wait along the slowest path" p99 approximation with
200 tracer requests sampled per tick (docs/03 §6): each tracer walks the
graph in proportion to the flow split on a dedicated seed-derived RNG
stream, so traffic streams and replays stay untouched.
p50/p95/p99 are now reported overall and per endpoint (endpoint_stats),
and a single M/M/1 node's p99 lands within 10% of theory.
