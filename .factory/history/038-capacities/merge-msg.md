Record cache/DB/app capacities, latencies and provisioning times in
data/calibration.json, each entry citing an AWS or benchmark source with
a derivation note, and document the ~150-350 req/s-per-vCPU App throughput
assumption in docs/07-aws-calibration.md.

A new test pins the real-world ordering the fun-wins rule requires:
cache faster than DB on latency and capacity, and provisioning time
cache < app < replica.

Values that could not be opened in the authoring sandbox are marked
"unverified": true for the owner's web pass.
