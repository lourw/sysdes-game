Response time was counting work that requests never saw: the backward pass
weighted downstream time by edge weights alone, so CDN/cache hits paid for
origin latency they skip, and tracers walked past Queue acks into the worker
pool behind them.

- Backward pass divides by max(edge weights, own throughput), so absorbed
  requests count as zero downstream time (wsum still wins for App edges).
- Tracers now end where requests do: at a CDN/cache hit (throughput-gap
  band) and at a Queue, whose ack is the response.

Regression tests with hand-computed numbers for both; docs/03 updated.
