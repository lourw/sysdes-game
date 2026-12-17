Sample client traffic from the level's keyframe curve per tick with optional
seeded gaussian noise (sim/traffic.gd), replacing the simulator's inline curve
call, and add sim/endpoints.gd to expand endpoint work into per-class req/s
fan-out (read/write/job/static) per docs/03 §2.

Noise comes from a RandomNumberGenerator seeded by the run seed, so replays
stay deterministic. 1,000 req/s of an endpoint with 3 reads yields 3,000
reads/s (AC3), verified against the docs example.
