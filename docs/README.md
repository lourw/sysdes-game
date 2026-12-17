# Planning Docs

Planning documents for the system design game. Read them in order. Each one builds on the decisions made in the one before it.

| # | Doc | Status |
|---|-----|--------|
| 00 | [Prior Art](./00-prior-art.md): similar games that already exist, and how we stand out | Draft |
| 01 | [Game Goal](./01-game-goal.md): what the game is, who it's for, what "fun" means here | Draft |
| 02 | [Core Loop & Mechanics](./02-core-loop.md): game loop, budget system, level types, components | Draft |
| 03 | [Simulation Model](./03-simulation-model.md): traffic, queueing math, components, failures, cost, scoring | Draft |
| 04 | [Medium & Tech Stack](./04-tech-stack.md): stack options, architecture, Godot decision, performance plan | Decided |
| 05 | [MVP Scope & Milestones](./05-mvp-scope.md): chapter 1 scope, milestones M0–M8, acceptance criteria | Ready to build |
| 06 | [Player Experience](./06-player-experience.md): story, characters, teaching, observability, alerts, editor UX | Draft |
| 07 | [AWS Calibration](./07-aws-calibration.md): how prices, capacities and latencies map to AWS | Method only |

Also see the **[Decisions Log](./open-questions.md)**: all 30 planning questions with their answers, plus what's still open.

## How this project is built

An **AI agent does the implementation full-time**. The owner sets product direction and playtests. This means:

- These docs are the **source of truth**. If a decision changes, update the doc first.
- Work should be broken into small tasks with **testable acceptance criteria**. The sim engine especially should be verified by GUT tests run headless.
- Product decisions (feel, story, balance) go to the owner. Technical decisions follow these docs.
- **The agent merges freely.** The owner reviews by **playing a build at each milestone**, and is only pinged for product decisions and milestones.

## Decisions so far

- **Concept:** Players build a distributed system out of components, then the game sends traffic and failures at it. The design is scored on latency, cost and uptime.
- **Audience:** Engineers who are learning system design (juniors, interview candidates).
- **Platform:** Web browser. Nothing to install, and you can share it with a link.
- **Game, not simulator:** The closest existing project is System Design Simulator. We set ourselves apart with game structure: goals, constraints, scoring and progression.
- **Level variety:** There are multiple level types, each with a different traffic shape (spikes, read-heavy, hot keys, chaos, etc.).
- **Story:** You're an architect at a consultancy, with a different client each level and a boss who chastises you.
- **Economy:** Limited starting cash for the launch build. Each client pays its own revenue rates for successfully served requests, and running costs are paid every tick. Debt is allowed mid-run, but finishing in debt fails the level.
- **Live operations:** Players upgrade the system *while it runs*. Changes take time and go through realistic rollouts (rolling, blue-green, canary), and failures need failovers.
- **Component interaction:** Rates flow forward, latency flows backward, and backpressure couples the two via Little's Law. That makes cascading failures emerge on their own. See [03](./03-simulation-model.md#how-components-interact).
- **Engine:** Godot 4 + GDScript, exported to the web. The simulation is flow-based (it models traffic as rates, not individual requests), so performance stays cheap. See [04](./04-tech-stack.md).
- **Traffic as API endpoints:** each client defines endpoints (`GET /feed`, `POST /photo`) with the work they do. Caches can be cache-aside or read-through. A monolith first, then services. SSR/SPA frontends in later levels.
- **Numbers:** calibrated from AWS, with generic component names.
- **Builder:** An AI agent builds full-time, and the owner guides product direction. The repo is closed source for now. Desktop browsers only.
