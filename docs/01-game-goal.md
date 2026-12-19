# 01 — Game Goal

## One-liner

> Design a system, then watch it survive (or melt) under real traffic.

Players drag infrastructure components onto a canvas and connect them: clients, load balancers, app servers, caches, databases, queues, CDNs. Then they press **Run**. Simulated traffic flows through the design while the game throws spikes, hot keys and outages at it. The player sees exactly where the system bends and where it breaks, then iterates.

## Why this game should exist

People usually learn system design by reading blog posts and watching interview videos. That teaches vocabulary, not intuition. You can know that "caches reduce DB load" without ever *feeling* what happens when the cache hit rate drops from 95% to 60% during a cold start.

This game turns those tradeoffs into something you can see and experiment with:

- **Cause → effect is visible.** Requests animate through the graph. Queues fill up. Nodes turn red when they saturate.
- **Failure is cheap and informative.** A crash isn't a "wrong answer". It's a replay showing which component broke first and why.
- **Tradeoffs are real.** Every component costs money. Over-provisioning everything wins on uptime and loses on cost.

## Primary goal

**Build intuition for how real systems behave under load by letting players experiment safely.**

When a player finishes the game, they should be able to explain, from experience:

1. Why a single database becomes the bottleneck, and the main ways to relieve it (caching, read replicas, sharding).
2. What load balancers and horizontal scaling buy you, and what they don't.
3. How queues absorb spikes, and what happens when consumers can't keep up (backpressure, growing lag).
4. Why redundancy and failover matter when a component dies.
5. The cost vs. latency vs. reliability triangle: you can't max out all three.

## Target player

- **Who:** Engineers who are early in their career, or preparing for system design interviews.
- **What they know:** Basic web concepts (HTTP, servers, databases). They may have heard terms like "sharding" without ever using them.
- **What they want:** To get better at system design without reading another 40-page doc. They'll accept some challenge, but every failure needs to teach them something.
- **Session length:** 2–5 minutes for early levels, 5–10 for later ones. Playable on a lunch break.

## Story

You're a **software architect at a consultancy**, sent to a new **client** each level: different businesses, themes and traffic. Your **boss** briefs you, watches your numbers, and chastises you when you go into debt, cause outages or miss a security patch. See [02 Story](./02-core-loop.md#story--campaign-structure).

## Player experience pillars

These are the tests for every feature idea. If a feature doesn't serve at least one, cut it.

1. **Learn by breaking things.** Failure should be fast, visual and explained. The fun is in the "oh, *that's* why" moment.
2. **Simple to place, deep to master.** A level can be cleared with a handful of components. Optimizing for score (cost, p99 latency) rewards real understanding.
3. **Honest abstractions.** The simulation simplifies, but it must never teach something *wrong*. If caching wouldn't help in reality, it shouldn't help in the game.
4. **Instant feedback.** Edit → Run → Result in seconds. No long waits and no setup.

## Win / lose conditions (initial sketch)

Each level is a scenario with a traffic profile and requirements. For example: *"Photo-sharing app. 10k req/s reads, 500 req/s writes, a 5× spike at minute 3. Keep p99 latency < 200ms and error rate < 1%, on a budget of $2,000/month."*

- **Money is the constraint.** You start with limited cash, earn revenue from requests served successfully, and spend it on live upgrades. Finishing a level in debt means you fail it. See [02 Economy](./02-core-loop.md#economy).
- **Pass:** All requirements hold for the whole simulated run.
- **Score:** Stars for passing with cash to spare and for surviving bonus chaos events. See [02 Stars](./02-core-loop.md#stars).
- **Fail:** A requirement is breached. The game shows a timeline of what went wrong, and where, then the level restarts from the brief with the player's design kept on the canvas.
- **Many viable designs, one optimal.** Several architectures can pass a level. 3 stars require the efficient one.

## Non-goals (for now)

Saying no early keeps scope sane:

- **Not a real infrastructure simulator.** No real cloud APIs, no Terraform, no packet-level networking.
- **Not a multiplayer game.** Single-player first. Leaderboards or sharing designs may come later.
- **Not a full course.** Short tips and explanations, yes. Long-form lessons, no. Link out for depth.
- **No vendor-specific names.** It's "Cache", not "ElastiCache". Concepts over brands. **But the numbers are AWS-calibrated:** prices, capacities and latencies come from real AWS services, so what players learn about cost and scale carries over. The codex says "like ElastiCache on AWS". See [07 AWS Calibration](./07-aws-calibration.md).
- **No managed vs. self-hosted choice.** Every component behaves as a managed service.
- **Not a commercial product.** It's a free passion project.

## Guiding rule for design conflicts

**Fun wins, but the game never teaches something wrong.** Simplifying and exaggerating are fine (faster boot times, compressed months), as long as the *direction* of every effect matches reality.

## Success criteria for the project

- A player with no help can clear the first 3 levels and correctly explain why their design worked.
- Playtesters say "I finally get why X matters" about at least one concept.
- The game runs smoothly in a browser with no install.

## Open questions

These feed into the next docs:

All resolved:

- **Realism:** queueing-theory math, AWS-calibrated numbers. *(→ [03](./03-simulation-model.md), [07](./07-aws-calibration.md))*
- **Structure:** campaign first, sandbox later. Each level is standalone. *(→ [02](./02-core-loop.md))*
- **Visual style:** a clean diagram plus juice. *(→ [06](./06-player-experience.md))*
- **Sharing designs:** later. Comparison is against yourself and the reference solution for now. *(→ [06](./06-player-experience.md))*
