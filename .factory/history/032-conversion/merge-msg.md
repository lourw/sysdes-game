Charge latency to the wallet: revenue now rides the client's conversion
curve (1.0 up to latency_threshold_ms, then linear to conversion_floor),
so slow p95 shows up as missing cash, not just angry users.

Going negative for the first time fires one "debt" boss incident and sets
a sticky was_in_debt flag on the snapshot, capping the run at two stars
per docs/03 §7b. Absent client fields keep the old economics exactly.
