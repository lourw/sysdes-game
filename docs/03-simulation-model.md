# 03 — Simulation Model

**Status:** Draft. The numbers are starting points for tuning, not final balance.

This doc defines *how the game decides what happens* when a design meets traffic. The constraints come from earlier docs:

- **Honest abstractions** ([01](./01-game-goal.md)): simplify, but never teach something wrong.
- **Flows, not individual requests** ([04](./04-tech-stack.md#performance-plan-godot)): rates move through the graph, cheap enough for GDScript in a browser.
- **Deterministic and headless** ([04](./04-tech-stack.md#architecture-the-same-whatever-the-stack)): same design + level + seed → identical result. No scene or node dependencies.

---

## 1. Time

| Concept | Value | Notes |
|---|---|---|
| Tick (`dt`) | **1 simulated second** | Fixed. Never tied to frame time. |
| Run length | 300–900 ticks (5–15 sim minutes) | Set per level |
| Playback | ~5–10 sim seconds per real second | Adjustable: 1×/2×/4×, plus scrubbing |

**The sim steps live, one tick at a time.** Players act *during* the run ([02 Live changes](./02-core-loop.md#live-changes--rollouts)), so we can't precompute it. That's fine, because a tick costs well under a millisecond.

- The run view calls `simulator.step()` at the playback rate and renders the resulting `Snapshot`.
- **Player actions** are applied **at the start of the next tick**, never mid-tick. Actions are only accepted while the clock is running. Pause is inspect-only ([02](./02-core-loop.md#pausing)).
- Every action is appended to an **action log** `[(tick, action)]`.
- **Determinism is preserved:** `design + level + seed + action log` → an identical run. The debrief replay just re-simulates using the log, which gives full scrubbing and rewind *after* the run. Action logs are tiny, so shared links and "watch my run" replays are cheap.

---

## 2. Traffic

Traffic is described the way real apps are: as **API endpoints**. Inside the sim, endpoints expand into a few **request classes** that components understand. That keeps the flow math simple ([§4](#4-the-node-model-shared-by-every-component)) while the brief reads like a real spec.

### Endpoints (what levels define)

Each client defines its endpoints, what share of traffic each gets, what each one *does*, and what it's worth:

```json
"endpoints": [
  { "name": "GET /feed",    "share": 0.70, "action": "ad_view", "work": [ { "op": "read",  "entity": "posts", "count": 3 } ] },
  { "name": "POST /photo",  "share": 0.05, "work": [ { "op": "write", "entity": "photos", "count": 1 },
              { "op": "enqueue", "job": "thumbnail" } ] },
  { "name": "page load",    "share": 0.25, "work": [ { "op": "static", "assets": 12, "kb": 80 } ] }
]
```

- **`work`** is what the App Server must do per request. `GET /feed` costs 3 reads, so 1,000 req/s of feed is 3,000 reads/s downstream. **That fan-out is a real lesson:** the DB sees much more traffic than the endpoint count suggests.
- **Business numbers in the brief:** levels can state traffic as *DAU × actions per user × peak factor* instead of req/s, and the player does the estimate ([02 Brief](./02-core-loop.md#core-loop)). The sim always uses req/s internally.
- **SSR vs SPA** (later levels): this is just a different endpoint set. An SSR page load means heavy App `work` per view. An SPA page load is light static assets plus several API endpoints.
- **Services** (later chapter): each endpoint is owned by a service, and `work` can include calls to other services (`{ "op": "call", "service": "auth" }`).

### Request classes (what components see)

| Class | Comes from | Handled by |
|---|---|---|
| `api` | Every endpoint request (inbound, before fan-out) | LB, Rate Limiter, WAF, App Server |
| `read` | `work` reads | Cache, Replica, DB |
| `write` | `work` writes | DB primary, Shard Router |
| `job` | `work` enqueues | Queue → Workers (whose own `work` then writes) |
| `static` | Page assets | CDN → Object Storage, or App Server if there's no CDN |
| `bot` | Abusive traffic (Bad Actors levels) | Looks like `api` unless a Rate Limiter or WAF catches it |

The **App Server is where fan-out happens**: it takes in `api` flows per endpoint and emits `read`/`write`/`job` flows according to each endpoint's `work`. Per-endpoint latency and errors are tracked through tracers ([§6](#6-latency-p99-and-tracers)), so the debrief can say *"POST /photo p99 was 2.1s"*.

### Key buckets (for hot keys, caching and sharding)

`read` and `write` traffic is spread across **K = 16 key buckets** following a Zipf-like popularity curve. Bucket 0 is the hottest. Each endpoint (or the whole level) sets the skew:

- `skew = 0`: uniform. Caching helps a little, sharding balances perfectly.
- `skew = 1`: typical web traffic. A small cache absorbs most reads.
- `skew = 2+`: Hot Key levels. One bucket dominates, and that bucket's shard melts.

### A `Flow`

```gdscript
class_name Flow
var rates: Dictionary  # class -> PackedFloat32Array of size K (req/s per bucket)
                       # "api" is keyed per endpoint; "static" uses a single bucket
```

All operations on a flow (scale, split, filter by class or bucket, sum) cost O(classes × K), about 100 floats.

### Traffic curves

Levels define each client's total rate over time as **keyframes plus noise**. The endpoint `share`s split it:

```json
{ "region": "us", "skew": 1.0,
  "curve": [[0, 1000], [120, 1000], [125, 8000], [200, 8000], [260, 1500]],
  "noise": 0.05,
  "forecast": "full" }   // "full" | "fuzzy" | "words" | "none" (varies by level)
```

The rate is linearly interpolated between keyframes, then multiplied by `1 + noise × seeded_gaussian()`. Level types ([02](./02-core-loop.md#level-types)) are mostly just different curves, endpoint mixes and skews.

---

## 3. The graph

- The design is a **directed acyclic graph** of components. Edges point in the direction requests travel. Responses are implicit, because latency gets summed back along the path.
- Build mode rejects cycles and shows a warning for unreachable nodes. Only one DB Primary can be wired: it is the single write primary, and a wire to a second primary is refused.
- Replication from the one primary to every replica is **automatic**. It isn't an edge in the design, so it carries no requests and can't be wired by hand. The canvas shows it as a dashed line.
- Each tick processes nodes in **topological order**: each node receives the sum of its inbound flows, processes them, and emits outbound flows.

### Routing rules

A node forwards each class only to downstream nodes that **accept** that class. If several accept it, the following priorities apply:

1. `api`: Rate Limiter / WAF → LB → App Server
2. `read`: depends on the **cache pattern**:
   - **Cache-aside** (the default): the App sends all reads to the Cache, then sends the **miss fraction** (using the Cache's hit rate) straight to Read Replica → DB Primary / Shard Router. The App must be wired to both. This stays a DAG with no cycles: the "come back on miss" step is modeled as the App splitting by hit rate.
   - **Read-through**: the App sends reads to the Cache, and the Cache forwards misses to *its own* downstream.
   - Without a cache: Read Replica → DB Primary / Shard Router.
3. `write`: DB Primary / Shard Router
4. `job`: Queue → Workers
5. `static`: CDN → Object Storage, or the App Server if there's no CDN
6. If there are several of the *same* type (e.g. 3 replicas): split **evenly** across the healthy ones. This never applies to primaries: there is only the one.

If a class has no accepting downstream, its requests become **errors** (`unroutable`). That gives clear feedback like "your writes have nowhere to go."

Implemented in `sim/router.gd`: the highest-priority tier present takes all the traffic (classes are never split across different types), and an "accepts all" type not named in the class's chain (e.g. App for `read`) is used only when no chain type is present, so `lb -> app` forwarding keeps working.

### How components interact

Every component implements the same small contract, so the simulator never needs special cases for pairs like "App + Cache":

```gdscript
class_name ComponentSim
func accepts(cls: String) -> bool                 # which request classes it takes
func process(inbound: Flow, t: int) -> Dictionary  # downstream_id -> Flow it sends there
func local_latency() -> float                      # service + wait at this node (this tick)
func max_concurrency() -> int                      # in-flight requests it can hold (0 = unlimited)
```

The current implementation in `sim/components/component_sim.gd` is the scalar-rate subset of this contract (`model`, `base_latency`, `monthly_cost`, `is_source`, `source_rate`, `is_sink`, `edge_multiplier`); `accepts` and `process` arrive with request classes. `max_concurrency` is implemented: the node prop `max_concurrency` sets it (0 = unlimited; a nonzero App default would rewrite the saturation numbers pinned by `tests/sim/test_simulator.gd`, so it awaits an owner decision), and the effective-capacity formula below is applied in `sim/simulator.gd` using the previous tick's response time.

Components interact through three channels:

**1. Requests flow forward (rates).** The forward pass runs in topological order. Each node sends `process()` output along its edges. The split is decided by the node: a cache sends hits nowhere and misses to its downstream, an LB divides evenly, a queue limits its output to the consumer's capacity. *Upstream decides how much traffic goes where. Downstream decides how fast it gets handled.*

**2. Latency flows backward (responses).** The backward pass runs in reverse topological order. Each node's **response time** = its own latency + the traffic-weighted average response time of what it called downstream. Requests the node absorbs itself (cache and CDN hits) never reach a downstream, so they count as zero downstream time. The client then sees the full sum. Tracers ([§6](#6-latency-p99-and-tracers)) sample the same paths for p99.

**3. Backpressure couples them (concurrency).** This is the interaction that makes failures *cascade*, and it's the most important lesson in the game. In real systems, an app server that waits on a slow DB keeps a thread or connection busy the whole time. By **Little's Law**, the number of requests in flight at a node = `λ × response_time`. So:

```
in_flight          = λ × response_time(previous tick)     # includes time waiting on downstream
effective_capacity = C × min(1, max_concurrency / in_flight_per_instance_at_C)
```

In other words: **if the DB slows down, the app servers in front of it run out of threads and slow down too, even though their CPUs are idle.** We use the *previous tick's* downstream response time, so one forward pass plus one backward pass per tick is enough. A one-second lag is invisible to players and avoids having to solve a circular dependency.

Components that **break** this coupling are exactly the ones the game wants to teach:

| Component | How it breaks the chain |
|---|---|
| **Queue** | Acks right away, so the caller's response time doesn't include the DB. Backpressure stops at the queue and shows up as *lag* instead. (implemented: `decouples_callers()`) |
| **Cache** | Hits never touch downstream, so only the miss fraction is coupled |
| **Timeouts** (client and app setting) | Cap how long a slow downstream can hold a thread. Requests fail fast instead of piling up. |
| **Circuit breaker** (later chapter) | Stops calling a failing downstream once errors pass a threshold, and returns errors immediately |

**Failure propagation:** a crashed node fails *its own* traffic directly. Upstream nodes are affected only through the three channels above: errors flow back as error rates, latency flows back as response time, and saturation flows back through concurrency. No hard-coded "cascade" rules are needed, because cascades emerge from the model.

**Retries (later chapter):** clients and apps can be set to retry on errors. Retried requests are added to the *next tick's* inbound rate (`λ += retry_rate × errors`). A struggling DB can then get flooded with 2–3× its load, which produces a **retry storm**. Exponential backoff and retry budgets become settings the player can configure.

#### Per-tick order

```
1. actions.apply(t)                        # player actions queued since last tick (§7b)
2. operations.advance(t)                   # in-progress rollouts/provisioning/failovers move forward
3. traffic.emit(t)                         # client flows for this tick
4. events.apply(t)                         # crashes, degrades, etc.
5. forward pass  (topological order)       # rates, backlogs, drops, effective capacity
6. backward pass (reverse topo order)      # response times, error rates
7. tracers.sample(t)                       # p50/p99, dots
8. economy.settle(t)                       # revenue in, running costs out, debt check
9. snapshot.record(t)
```

The graph can change between ticks (nodes added, edges rewired), so the topological order is recomputed **only when the graph changes**, not every tick.

---

## 4. The node model (shared by every component)

Every processing component is a **pool of `c` identical servers**, each with service rate `μ` (req/s per server). Capacity is `C = c × μ`.

Each tick, given the incoming rate `λ`:

```
ρ          = λ / C                                  # utilization
service    = 1 / μ                                  # base processing time per request
backlog   += (λ − C) × dt,  clamped to [0, max_queue]
overflow   = amount clamped off the top of the queue → errors ("dropped")

if backlog == 0 and ρ < 1:                          # stable: queueing formula
    wait = service × ρ^(√(2(c+1)) − 1) / (c × (1 − ρ))   # Sakasegawa approx. of M/M/c
else:                                               # overloaded: drain time
    wait = backlog / C

latency    = service + wait                         # mean time spent in this node
throughput = min(λ + backlog_drained, C)            # what continues downstream
```

Why these formulas:

- **The Sakasegawa approximation** is a well-known closed-form approximation of M/M/c queues. It gives the real-world shape players should *feel*: latency is flat at 50% utilization, noticeably worse at 80%, and explodes near 100%. More servers in a pool (`c`) absorb bursts better than one big server with the same total capacity, and that's true in reality too.
- **The backlog** captures what the formula can't, which is overload over time. A spike builds a queue that takes a while to drain *after* the spike ends.
- We clamp `ρ` to `0.99` inside the formula to avoid dividing by zero. The backlog path takes over above that.

**Timeouts:** each client has a timeout (default 2s). Requests whose end-to-end latency exceeds it count as **errors (`timeout`)**. They still consumed capacity on the way, which is realistic: timeouts don't relieve load.

Each node records the following per tick: `λ, ρ, backlog, latency, dropped, healthy, servers`.

---

## 5. Components

Base numbers for the MVP are in [§9](#9-starting-numbers).

| Component | Accepts | Behavior |
|---|---|---|
| **Client** | — | Source. Emits its traffic curve. Records end-to-end latency and errors. |
| **Load Balancer** | all | Very high capacity, ~1ms. Splits **evenly** across healthy downstream nodes. Health checks remove a failed node after a **detection delay** (default 5s), and traffic sent to it before then errors out. |
| **App Server** | all | Pool of instances (size S/M/L sets `μ`). Forwards by the routing rules. Serves `static` itself if there's no CDN, which is slow and costly. |
| **Cache** | `read` | Setting: **cache-aside** (default) or **read-through** (see routing rules in §3). Has a **size** in key buckets it can hold. **Hit rate** = popularity mass of the cached buckets × `warmth`. Hits return with ~1ms. Misses are forwarded downstream. Starts **cold** (`warmth = 0`) and warms as misses fill it (`warmth += fill_rate × misses`). A cache crash resets warmth to 0, which causes a **thundering herd** on the DB. With read-through, a *crashed* cache also blocks reads until it's rewired or restored. With cache-aside, the App falls back to the DB. |
| **DB Primary** | `read`, `write` | A **SQL** database that takes **all writes**, so write capacity grows only with a bigger size. Writes cost **3×** a read in capacity units. Has **storage** (GB) that grows with writes (later chapters). At 100% full, writes fail. A single point of failure unless a standby is configured. |
| **Read Replica** | `read` | Same as the DB, but reads only. Apps must be wired to each replica they read from; with no app wired to it, a replica serves nothing but still costs money. Shows replication lag in the UI (cosmetic in MVP). |
| **Shard Router** | `read`, `write` | Routes bucket `i` to shard `i mod n`. Under high skew, the shard holding bucket 0 saturates while the others idle. This is the hot-key lesson. |
| **Queue** | `job` | Acks immediately (~2ms to the client), then buffers. Emits up to the **consumer capacity** downstream. Backlog shows as "lag". If it's full, it drops. |
| **Worker Pool** | `job` | Consumes from a Queue and runs the job's `work` (usually DB writes). It's just a node pool. |
| **CDN** | `static` | Per-region edge. A high hit rate (~95%) returns with ~10ms, and misses go to the origin. Costs per GB. Edge hits are billed at an average asset size (default 80 KB, node config `avg_kb`); the MVP origin is the App Server (Object Storage is out of scope). |
| **Rate Limiter** | all | Caps the rate per client. Drops ~95% of `bot` traffic, and over-limit legit traffic is rejected (counts as errors). Teaches that limits protect you but can cut real users. |
| **Autoscaling Group** | (wraps App Server) | Every 30s it checks utilization and adds or removes instances to target 60%. **New instances boot in 60s.** It's cheap in quiet periods and lags behind sudden spikes. |

---

## 6. Latency, p99 and tracers

Mean latency per node is computed by the flow model. For **p99** and visuals, we use **tracers**:

- On each tick, sample **200 tracer requests** from the clients. Each one walks the graph by picking branches *in proportion to the flow split* (cache hit or miss, LB target, etc.).
- A tracer **ends where its request does**: at a CDN or read-through cache with that tick's hit probability (the share of the node's throughput that no edge carries), or at a Queue, whose ack is the response. Work behind those nodes is cost and lag, not response time.
- At each node, the tracer's time = `service + random wait`. The wait is drawn from an exponential distribution with the node's mean `wait` (the standard M/M/c shape).
- Add the network latency of each edge: **1ms** within a region, **80–150ms** across regions (Global levels).
- p50, p95 and p99 per tick come from the 200 tracer totals. Tracers over the timeout count as timeouts.
- The same three percentiles are also reported **per endpoint**: each tracer already
  draws an endpoint from the level's `endpoints` shares, so grouping that tick's
  totals by that draw gives `endpoint_stats` (name -> p50, p95, p99 and `count`).
  Endpoints that drew no tracers in a tick are simply absent.

That's 200 × ~6 hops × 900 ticks ≈ 1M cheap operations per run, which is fine for GDScript. The same tracers drive the **dots on screen**, so what players see matches what's scored.

---

## 7. Failures & events

Levels schedule events. Chaos levels and "bonus chaos" add random ones from the seed.

| Event | Effect |
|---|---|
| `crash(node, duration)` | Capacity 0. LBs route around it after the detection delay. A Cache loses its warmth. |
| `degrade(node, factor, duration)` | Capacity × factor (e.g. 0.3). Simulates a noisy neighbor or GC pauses. |
| `zone_outage(zone, duration)` | Crashes every node in that availability zone |
| `slow_network(edge or region, +ms)` | Adds latency to the edges |
| `bad_deploy(app)` | Errors on X% of requests until rolled back (a player action, or automatic after N seconds) |
| `traffic_surge` | Handled by the traffic curve, not as an event |

In level JSON, an entry in the `events` array looks like
`{"kind": "crash", "node": "db", "at": 5, "duration": 10}`: `at` is the
first affected tick, `duration` the number of affected ticks (1 tick = 1 s),
and `degrade` adds `"factor": 0.3` (0 ≤ factor < 1). The scale applies for
`[at, at + duration)` and reverts on its own.

Levels can also script **security patches**: a top-level `"patches"` array of
`{"name": "cve-http", "deadline": 120, "penalty": 500.0}`. A deploy satisfies
a patch by tagging its release with `"patch": "<name>"`; the patch counts as
met when that release lands. Landing on or before `deadline` (inclusive) is
on time — Operations apply before the check, so a patch landing exactly on
the deadline tick counts as on time. Otherwise the incident fires once, on
the deadline tick: a one-time `cash -= penalty` plus a
`{"name", "tick", "penalty"}` record in `Snapshot.incidents` for the debrief.

Nodes have a **zone** property (A/B/C). Putting redundancy in a single zone survives crashes but not zone outages, which is a lesson in itself.

---

## 7b. Live operations (player actions during a run)

Player actions don't change the graph instantly. They start an **Operation**, a small state machine that advances each tick and changes the graph step by step. This is how "realistic rollouts" fit into the flow model. A run works on a copy of the design it was launched with, so the caller's design object is never mutated (the run's live graph is readable via `Simulator.live_design()`, read-only).

```gdscript
class_name Operation
var kind: String          # "provision", "deploy", "failover", "resize", "migrate"
var phase: String         # e.g. "booting" -> "health_check" -> "in_rotation"
var progress: float       # 0..1
var extra_cost_per_tick: float
func advance(sim: Simulator) -> void   # mutates node states; marks itself done
```

How each operation shows up in the model, using only the mechanics from §3–§7:

| Operation | Effect on the model while it runs |
|---|---|
| **Provision node** | `add_app` adds a server to an existing node; `add_node` first joins a new node to the run's design **unwired** (no edges, empty pool). Either way the new server is `booting` (capacity 0, receives no traffic, **still costs money** from the tick it is ordered). Then `health_check` (the LB detection delay), then in rotation. |
| **Remove node** | Queued action starts a one-tick Operation: the node and its edges leave the graph and its running cost stops from that tick; servers still booting on it are cancelled and un-billed. |
| **New cache** | Boots 30 s with no health check, then the new server joins cold — pool warmth spreads x (n-1)/n — so it adds little at first. Warms via §5. |
| **New read replica** | `syncing` phase for 120 s: adds read load to the primary (`+20% of the primary's capacity (servers x mu)`) until progress reaches 1. Only then does it accept reads. |
| **Rolling deploy** | Each batch: those instances go `draining` (capacity 0) → `booting` → back in. Pool capacity dips by one batch at a time. |
| **Blue-green deploy** | A second pool is provisioned at full cost. At the switch, the LB moves 100% of traffic to it in one tick. Rollback = switch back. |
| **Canary deploy** | The LB split becomes weighted (5% / 25% / 100%) between old and new pools (sim: one mixed pool, per-server mu = (1-w) x mu_old + w x mu_new; each stage lasts one 65-tick window; a player halt_deploy restores the old mu the same tick) |
| **Config deploy** | Edge and cache-pattern changes ride a rollout: rolling dips pool capacity one batch at a time and the changes land when the last batch returns; big bang lands at once. Blue-green/canary are refused at queue — a graph fact cannot split across pools. |
| **Bad release** | The new pool has `error_rate = X%`. How much that hurts depends on the strategy: big bang = all traffic, canary = 5%. |
| **Automatic DB failover** | Primary down → standby `promoting` for ~30s (writes error, reads go to replicas if present) → the standby becomes primary |
| **Manual replica promotion** | Instant-ish, but the writes still in replication lag are lost. Charged as a data-loss penalty (cash + score). |
| **DB resize** | Provision a bigger standby → sync → planned failover (short write blip) → retire the old one. Double cost until done. |

Actions **can** push cash negative. Debt is allowed mid-run, but the first time you go into debt the boss steps in and the run is capped at ★★ ([02 Economy](./02-core-loop.md#economy)).

---

## 8. Economy

Every tick, settle cash ([02 Economy](./02-core-loop.md#economy)):

```
revenue  = business_model.earn(t, successful_actions_by_endpoint, conversion(p95))
           # accrues continuously, or pays out at billing intervals, by model
costs    = Σ running_cost(node) / ticks_per_month       # including booting/syncing nodes
         + usage_costs(t)                               # CDN GB, queue msgs
         + Σ operation.extra_cost_per_tick
cash    += revenue − costs
if cash < 0 and not was_in_debt: boss_event("debt"); was_in_debt = true   # caps run at ★★
# end of run: cash < 0 → level failed
```

`conversion(p95)` ([02 Latency hurts conversion](./02-core-loop.md#latency-hurts-conversion)) reads the level's client fields: `latency_threshold_ms` (ms), `conversion_slope` (fraction of revenue lost per ms of p95 above the threshold) and `conversion_floor` (default 0); absent fields mean conversion 1.0.

The business model (ads / e-commerce / subscription / marketplace / API) and its parameters (order value, fee %, subscribers, latency threshold) come from the level's client definition ([02 Business models](./02-core-loop.md#business-models)). Endpoints are tagged with the business action they complete (e.g. `"action": "order"`).

- **Time scaling:** for the economy, one sim tick stands for more "business time" than one second, so that monthly prices feel right inside a 10-minute run. A per-level `ticks_per_month` keeps the numbers readable ($/month on labels, cash in plain $).
- **Build-mode forecast:** before launch, show "est. burn $/min vs est. revenue $/min at launch traffic" so players can make an informed opening build.
- **Displayed numbers** are scaled so they feel believable without being cloud-pricing trivia.

---

## 9. Starting numbers

> **Placeholders.** These will be replaced by AWS-calibrated values with cited sources. See [07 AWS Calibration](./07-aws-calibration.md).

These are first guesses to tune during playtesting. They only need to be *relatively* right: a cache is much faster than a DB, writes cost more than reads, and so on.

| Component | Capacity (μ per instance) | Base latency | Cost / month |
|---|---|---|---|
| Load Balancer | 50,000 req/s | 1 ms | $20 |
| App Server S / M / L | 300 / 700 / 1,500 req/s | 20 ms | $50 / $100 / $200 |
| Cache S / M / L | 50k req/s; holds 2 / 4 / 8 buckets | 1 ms | $40 / $80 / $160 |
| DB Primary S / M / L | 500 / 1,200 / 3,000 units/s (write = 3 units) | 10 ms | $150 / $300 / $600 |
| Read Replica | same as DB size | 10 ms | same as DB size |
| Queue | 20,000 msg/s, 100k max backlog | 2 ms (ack) | $30 + $0.40 / M msgs |
| Worker | 400 writes/s | — | $40 |
| CDN | effectively unlimited, 95% hit | 10 ms | $0.08 / GB |
| Rate Limiter | 50,000 req/s | 1 ms | $25 |

Cache warming placeholder: `fill_rate` defaults to 0.001 per missed req/s (level key `cache_fill_rate`); tune during playtesting.

CDN default average asset: 80 KB, the docs:43 page-load example; 1 GB = 1e6 KB.

**Sanity check (Steady Growth, level 1):** a blog at 200 → 900 req/s, 90% reads. One App S (300 req/s) saturates at around t=60s. Adding an LB and a 3rd App S holds until ~900 req/s, but then the DB S (500 units) becomes the bottleneck. That's exactly the "find the next bottleneck" lesson. ✔︎

---

## 10. Scoring the run

Targets are evaluated over the full run, using **10-second windows**:

| Target | Pass condition |
|---|---|
| p99 latency | p99 ≤ target in **every** 10s window (Chaos levels allow a recovery grace of N windows) |
| Error rate | Total errors / total requests ≤ target over the whole run |
| Solvency | Cash ≥ $0 at the **end** of the run (debt mid-run is allowed but caps the run at ★★) |

The debrief takes the **first failing window**, finds the node with the highest `ρ` or backlog or the failure at that moment, and walks the path upstream to build the cause chain: *"t=3:02 DB Primary hit 100% → backlog 4,000 → p99 1.8s → 6% timeouts."*

---

## 11. Known simplifications (and why they're OK)

| Simplification | Why it's acceptable |
|---|---|
| Writes don't invalidate cached data (MVP). | The load-reduction lesson is the same. Invalidation can come in a later chapter. |
| LBs split evenly, not least-connections | It's realistic for round-robin, and it teaches that mismatched server sizes cause problems |
| No bandwidth or payload sizes (except CDN GB) | Rare bottleneck for the concepts we teach |
| No consistency or replication-lag effects on correctness | Out of scope. Too subtle to show honestly with flows. |
| Exponential wait distribution | The standard textbook queueing assumption. It gives realistic p99 tails. |

---

## 12. Code shape (GDScript)

```
sim/
  flow.gd            # Flow: per-class, per-bucket rates + ops
  node_model.gd      # Shared pool/queue math (§4)
  components/        # One script per component type (§5), extends ComponentSim
  traffic.gd         # Curves, noise, mixes, skew → Flows
  events.gd          # Event scheduling & effects (§7)
  tracers.gd         # p99 + dot sampling (§6)
  operations/        # Provision, deploy strategies, failover, resize (§7b)
  economy.gd         # Revenue, running + usage costs, debt (§8)
  scorer.gd          # Windows, targets, cause chain (§10)
  simulator.gd       # new(design, level, seed); step(actions) -> Snapshot; run(log) -> RunResult
```

`Simulator.run(action_log)` just loops `step()`, so it stays a pure function that tests call directly. A balancing script can try many designs per level headlessly (`godot --headless`) to check that every level is solvable within budget and that 3 stars is hard but possible.

## MVP subset

To make the first playable version: **Client, Load Balancer, App Server, Cache, DB Primary (+ standby), Read Replica, Queue + Worker.** Level types: Steady Growth, Flash Spike, Read-Heavy, Chaos (single crash). Single region and single zone.

Live ops in the MVP: provision/remove nodes, **Rolling**, **Blue-green** and **Canary** deploys, config deploys (rewiring), and automatic DB failover. Bad releases are scripted per level. The economy covers starting cash, per-client revenue, running costs and debt. No churn, no SLA penalties, no retries, no cache invalidation.

Regions, zones, sharding, CDN, rate limiting and autoscaling come in later chapters.
