# 02 — Core Loop & Mechanics

## Game, not simulator

A simulator answers *"what happens if…?"* A game asks *"can you pull this off?"* That difference drives every mechanic in this doc:

| Simulator | Our game |
|---|---|
| Open canvas, every component available | Levels with a goal, constraints and a limited component palette |
| Unlimited resources | **Limited starting cash, earned as you go.** Money is the main constraint. |
| Design once, then watch | **Operate live.** Upgrade, deploy and fail over *while* traffic flows. |
| Run it and look at the graphs | Pass/fail plus a star score that rewards doing *more with less* |
| Static traffic | Distinct **level types**, each with its own traffic shape and twist |
| No progression | A campaign of client levels that introduces concepts one at a time |

## Core loop

You don't just design a system. **You run it live**, like an on-call engineer at a growing startup.

```
 ┌─► 1. BRIEF ──► 2. LAUNCH BUILD ──► 3. OPERATE (live) ───────────► 4. DEBRIEF ─┐
 │   scenario,    small starting      traffic grows, money comes in,  stars, what │
 │   targets,     cash: build an      events hit. Pause, then buy,    broke & why │
 │   seed cash    MVP architecture    upgrade, roll out, fail over    replay      │
 └──────────────────────────────── retry / optimize ◄─────────────────────────────┘
```

1. **Brief.** The client explains their app in a chat. The brief includes the **API endpoints** ("GET /feed, POST /photo"), the targets (p99 latency, error rate), the **starting cash**, and **raw business numbers**: daily active users, actions per user, peak factor. Turning those into req/s is part of the game (back-of-envelope estimation, like a design interview). How much traffic forecast is shown **varies by level**.
2. **Launch build.** **Untimed.** Starting cash is *tight*. It only covers a modest architecture that can handle launch-day traffic, not the peak.
3. **Operate.** The run plays in real time with speed controls (pause / 0.5× / 1× / 2× / 4× and **fast-forward**). Traffic grows, and **revenue comes in from successfully served requests**. The player spends it on upgrades *while the system is live*. Changes aren't instant: they have to be **rolled out** realistically ([§ Live changes & rollouts](#live-changes--rollouts)). Events (spikes, crashes, bad deploys) force reactions like failovers.
4. **Debrief.** Pass or fail, stars, a cash-flow graph, a timeline of incidents and your actions, and the cause chain for the worst moment. After passing, the **reference "expert" solution** unlocks so you can compare it with your design.

### Run pacing: avoiding dead time

- **The forecast timeline** turns quiet periods into prep time: "The sale starts in 90s. Scale now or save cash?" How much is shown depends on the level:
  - **Early levels:** the full curve.
  - **Later levels:** a fuzzy curve with uncertainty bands, or only the client's words ("big launch around minute 3").
- **Fast-forward:** when you're ready for the next phase, skip ahead. It drops back to 1× automatically when an alert fires ([06 Alerts](./06-player-experience.md#alerts--on-call-pages)).

### Failing

A failed level means a **restart from the brief** with the player's design kept on the canvas in build mode, so they can fix what broke and launch again. Live changes made during the run (extra servers, new wires) are not kept; Retry works the same after a pass. Levels are short (2–5 min early on), so restarting is cheap, and rethinking the opening build is part of learning.

### Level design rule

**Many viable designs, one optimal.** Every level must be passable with several different architectures, and 3 stars require the efficient one. The headless balancing script ([03 §12](./03-simulation-model.md#12-code-shape-gdscript)) checks both.

## Economy

Money is the core constraint. You **earn** it by keeping the system healthy and **spend** it to grow the system ahead of demand.

| | How it works |
|---|---|
| **Starting cash** | Set per level. Pays for the launch build. |
| **Revenue** | Comes from the client's **business model** (below), driven by *successful user actions*, not raw requests. **Errors earn nothing, and slow responses lose conversions.** |
| **Running costs** | Every component burns its monthly cost, prorated per tick. Usage costs (CDN GB, queue messages) are charged as they happen. |
| **One-off costs** | Some actions cost extra *while they happen*. A blue-green deploy runs two fleets, and a DB resize briefly pays for both instances. |
| **Debt** | Cash **can go negative** mid-run. When it does, the **boss chews you out** (a dialogue popup) and the run is capped at ★★. **If you finish the level in debt, you fail it.** Over-building early hurts you as surely as under-building. |
| **Removing things** | Running costs stop on the next tick. No refunds. |
| **No churn** | Bad latency doesn't reduce future traffic. It costs you through SLO targets and lost revenue from errors. |

### Business models

You're the consultant, but the cash is the client's infrastructure budget: it grows when *their* business does well. Each client has a real business model:

| Model | Earns from | Paid | Example client |
|---|---|---|---|
| **Ads** | Page/feed views served (≈ ad impressions) | Continuously | Purrfect Pics (cat photos) |
| **E-commerce** | Completed orders (`POST /order` succeeded) × average order value | Continuously | Namaste Goats (goat-yoga bookings) |
| **Subscription** | Active subscribers × monthly fee | **At billing intervals** (e.g. every sim "week") | Sourdough Subscription |
| **Marketplace** | A % fee on each completed transaction | Continuously | PetCoin (crypto-for-pets) |
| **API platform** | Billable API calls | At billing intervals | Later chapters |

- Only the endpoints that matter to the model earn money. For a shop, browsing earns nothing directly, but **a failed checkout is a lost sale**. That teaches which paths are critical.
- **Interval payouts** create cash-flow planning: a subscription business can be profitable but short on cash right before payday.
- For subscriptions, each successful `subscribe` action adds one subscriber, and a payout covers one billing interval's share of the monthly fee (subscribers × monthly fee × interval / ticks per month).

### Latency hurts conversion

Real data shows slower pages convert worse. Above a per-client **latency threshold**, a share of users **abandon** the action even though the request succeeded:

```
conversion = 1.0                               if p95 ≤ threshold
           = max(floor, 1 − k × (p95 − threshold)) otherwise
```

This is **not churn**: future traffic is unchanged. Slow just means less money *now*. It ties latency directly to the money players care about.

The tension this creates:
- **Early game:** you can't afford headroom. You build lean and watch the metrics.
- **Mid game:** money is flowing. *Do you scale now, before the forecast spike, or save cash in case something breaks?*
- **Late game:** big upgrades (sharding, multi-region) are expensive and slow to roll out. They need to be started *before* you need them.

### Stars

- ★ Pass: all SLO targets met, and you finish with cash ≥ $0
- ★★ … and finish with cash ≥ the level's target, i.e. you ran *efficiently*
- ★★★ … and you were **never in debt**, and you either survived the bonus chaos event or breached no SLO window at all

### Later-chapter economy twists

- **Usage-based costs:** a spike costs money as well as latency.
- **Autoscaling:** saves money in quiet periods, but lags behind sudden spikes.
- **SLA penalties:** clients charge you for each minute you're in breach. Not in the MVP.
- **Data storage growth:** the DB fills up over the run. You have to add storage, archive old data or shard before it's full, or writes start failing.
- **Security incidents:** missed patches can lead to a breach event (a big cash hit and an angry boss). A WAF component arrives alongside the Bad Actors levels.
- **Compliance constraints:** client rules such as "EU user data stays in the EU region" or "must survive a zone outage". A design that breaks the rule fails the level.

## Live changes & rollouts

Making changes to a production system safely is a skill in its own right, and the game teaches it. **Every change takes time, and each rollout strategy has its own tradeoff.**

### Provisioning times (sim seconds, to tune)

| Action | Time | What's happening meanwhile |
|---|---|---|
| Add an app server | 60s | Boots, then the LB health check takes it into rotation |
| Add a cache | 30s | Comes up **cold**, so its hit rate starts at 0% and climbs |
| Add a read replica | 120s+ | Copies data from the primary, adding extra load on the primary while it syncs |
| Resize a DB (vertical) | — | **Can't be done in place.** Needs a failover (below). |
| Add a queue + workers | 45s | Writes must be re-routed afterward (a config deploy) |
| Shard the DB | 300s+ | Background data migration. Both old and new are live, at double cost. |

### Deploy strategies (for app or config changes)

| Strategy | Speed | Cost | Risk |
|---|---|---|---|
| **Big bang** | Instant | None | If the release is bad, **100%** of traffic fails |
| **Rolling** (batch of N) | Medium | None | Capacity dips by one batch while it rolls. Bad on a hot system. |
| **Blue-green** | Fast switch | **2× fleet cost** during the deploy | Instant rollback. It's the safest, but expensive. |
| **Canary** (5% → 25% → 100%) | Slowest | Small | A bad release only hits the canary %, and the player can auto-halt it |

A node runs one rollout (deploy or config deploy) at a time: another is refused while one is queued or running there.

Some releases are **bad**. This is **always scripted** by the level designer, never random, so replays and level guides stay predictable. The player can roll back, which is itself a deploy using the same strategies.

### Why players deploy

| Reason | Example | Choice |
|---|---|---|
| **Performance releases** | "v2.1 cuts CPU per request by 30%" | Optional. A real gain, but possibly a bad release. |
| **Security patches** | "CVE in the HTTP library. Patch within 2 minutes." | **Forced, with a deadline.** Missing it triggers an incident event. Picking the strategy under pressure is the game. |
| **Infrastructure upgrades** | Add a queue in front of the DB, move reads to a cache | The player's own idea. Rewiring is a **config deploy** that goes through a rollout strategy, not an instant change. |

### Failover

- A **DB Primary** can have a **standby**, which costs about as much as a second DB.
- The standby is the node's `standby` boolean; setting it doubles that DB Primary's monthly cost.
- **Automatic failover:** when the primary crashes, the standby is promoted after ~30s. Writes fail during the gap.
- In the sim the failover is one automatic operation: it promotes the standby ~30 s (30 ticks) after the crash and ends the crash window at that promotion, so writes recover even if the event's window would have run longer.
- **No standby:** the primary has to be restored from backup (minutes of write downtime), or a read replica can be **promoted manually**, which loses the writes that hadn't replicated yet (a data-loss penalty).
- In the sim, without a standby the write downtime lasts the crash window's duration — the window *is* the restore from backup — while automatic failover ends that window at promotion.
- **Planned failover** is also how you *upgrade* a DB: provision a bigger standby, let it sync, fail over, then retire the old one. That means a short write blip and double cost while it happens.
- App servers behind an LB "fail over" naturally: the health check removes them after the detection delay.

### Pausing

- **Pause is for inspecting only.** While paused you can read metrics, open the inspector and plan, but **every action needs the clock running**. This keeps the on-call pressure real.
- To keep that fair for learners, use **slow speed (0.5×)** instead of pausing when you need to act carefully.
- An optional **"On-call" mode** for experienced players disables pause entirely.

## Level types

Each type teaches a different concept through the *shape* of its traffic. The campaign mixes them, and later levels combine them.

| Type | Traffic shape | Teaches | Example scenario |
|---|---|---|---|
| **Steady Growth** | Traffic climbs gradually over the run | Horizontal scaling, LBs, finding the first bottleneck | "Your blog is slowly getting popular" |
| **Flash Spike** | Flat, then a sudden 5–20× burst | Queues, buffering, rate limiting, autoscale lag | Concert ticket drop, launch day |
| **Read-Heavy** | 95%+ reads | Caching, read replicas, CDNs | Social feed, news site |
| **Write-Heavy** | Mostly writes, sustained | Write queues, batching, sharding | IoT telemetry, logging pipeline |
| **Hot Key** | Traffic concentrated on a few keys | Cache stampedes, key partitioning, sharding limits | A celebrity's post goes viral |
| **Global** | Users spread across regions | Latency, CDNs, multi-region tradeoffs | Worldwide game launch |
| **Chaos** | Normal traffic, but components fail mid-run | Redundancy, failover, no single point of failure | "An availability zone just went down" |
| **Daily Cycle** | Day/night waves | Autoscaling vs. fixed capacity, cost tuning | Food delivery at lunch and dinner peaks |
| **Bad Actors** | Legit traffic mixed with bot/abuse floods | Rate limiting, WAF, isolation | Credential-stuffing attack during a sale |

## Components (starting palette)

Each level offers a designed subset. The campaign order introduces these tiers gradually.

- **Tier 1:** Client, App Server, Database
- **Tier 2:** Load Balancer, Cache
- **Tier 3:** Read Replica, Queue + Worker, CDN
- **Tier 4:** Rate Limiter, WAF, DB Shard, Autoscaling Group, Multi-region, Object Storage
- **Tier 5:** Separate services (split the monolith), alerting

Every component has a capacity (req/s), a base latency, a cost, and how it fails (it degrades gradually, crashes, or drops requests). The numbers are calibrated from AWS ([07](./07-aws-calibration.md)).

### Wiring

Components have **typed ports**, so you can only draw connections that make sense. A Cache can't connect to a Client, for example.

```
                 ┌── static (HTML/JS/img) ──► [CDN] ──miss──► [Object Storage]
[Users] ──HTTP──►│
                 └── API calls ──► [LB] ──► [App ×3] ──┬──► [Cache]          (cache-aside: App talks
                                                       ├──► [DB Primary]      to both Cache and DB)
                                                       └──► [Queue] ──► [Workers] ──► [DB]
```

- **Cache patterns are a per-cache setting.**
  - **Cache-aside** (the default, and how Redis is usually used): the App connects to both the Cache and the DB. A cache crash means more DB load, not errors.
  - **Read-through**: App → Cache → DB, with the cache in the path. Simpler to draw, but a cache crash breaks reads unless you rewire.
  - A level teaches the difference.
- **Read replicas:** the App connects to the primary for writes and to each replica for reads. Replication itself is automatic (a dashed line on the canvas), never a wire you draw.
- **Backend:** early levels use one **App Server (monolith)**. A later chapter lets you **split it into services** (Auth, Feed, Payments…), each scaled and deployed separately, with service-to-service calls.
- **Frontend:** page loads include **static assets**. Without a CDN, your App servers waste capacity serving files. In later levels, the client's app is **SSR or SPA**, and that changes the traffic shape:
  - **SSR** (server-side rendering): heavy App work per page view.
  - **SPA** (single-page app): light pages, but many API calls.

## Story & campaign structure

**You're a software architect at a consultancy.** Each level is a different **client**, and clients are **absurd but plausible**: a cat-photo social network, a goat-yoga booking app, a crypto-for-pets exchange. They're silly businesses with real traffic patterns. Characters and tone are described in [06 Story](./06-player-experience.md#story--characters).

- **Tutorial: the consultancy's own website.** The boss's blog keeps falling over. It's guided by the coworker, low-stakes, and self-aware.
- **Chapter 1 clients:**
  1. **Sourdough Subscription**: Grandma's bread-of-the-month club. Subscription model. *Steady Growth* teaches LB + horizontal scaling and finding the first bottleneck.
  2. **Purrfect Pics**: a cat-photo social network. Ads model. *Read-Heavy* teaches caching (cache-aside) and read replicas.
  3. **Namaste Goats**: goat-yoga class booking. E-commerce model. A *Flash Spike* when classes open teaches queues and blue-green/canary deploys.
  4. **PetCoin**: a crypto-for-pets exchange. Marketplace fees. *Chaos* (the DB crashes mid-run) teaches a standby and automatic failover. This is the chapter's "boss level".
- **Chapters mix several concepts.** They aren't one concept each. Higher chapters introduce more advanced concepts and mechanics. The number of chapters for v1.0 will be decided after chapter 1 is playtested.
- Each chapter ends with a **"boss level"**: a big, demanding client that combines types (e.g. Read-Heavy + Flash Spike + a mid-run cache failure) on tight cash.
- **Level length:** early levels take **2–5 minutes** at 1×. Later, more complex levels take **5–10 minutes**.
- **Nothing carries over** between levels. Each client is standalone, and the level designer picks which components are available. The campaign order still introduces concepts gradually.
- **Hint mode:** on by default in chapter 1 (it highlights bottlenecks and suggests what to look at), and toggleable afterward. Hints come from the friendly coworker ([06](./06-player-experience.md#story--characters)).
- **Sandbox mode** comes after the campaign MVP: any traffic profile, any cash.

## MVP live ops

Add/remove nodes, **Rolling**, **Blue-green** and **Canary** deploys, and **automatic DB failover**. Manual replica promotion, DB resize and sharding migrations come later.

All of this section's questions have been resolved. See [Decisions log](./open-questions.md).
