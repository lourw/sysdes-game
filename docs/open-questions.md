# Decisions Log & Open Questions

All 30 planning questions were answered on 2026-12-16. The answers have been folded into the relevant docs, and this log is kept for reference.

## Decisions

| # | Question | Decision | Where |
|---|---|---|---|
| 1 | Time flow | Real-time with speed controls and pause | [02](./02-core-loop.md#core-loop) |
| 2 | Level length | 2–5 min early, 5–10 min for complex levels | [02](./02-core-loop.md#story--campaign-structure) |
| 3 | Modes | Campaign first. Sandbox after the MVP. | [02](./02-core-loop.md#story--campaign-structure) |
| 4 | Story | Software architect at a consultancy. A new client and theme each level. A boss who chastises you. | [01](./01-game-goal.md#story), [02](./02-core-loop.md#story--campaign-structure) |
| 5 | Carry-over | Nothing. Each level is standalone. | [02](./02-core-loop.md#story--campaign-structure) |
| 6 | Visual style | Clean diagram + juice (glow, shake, particles) | — |
| 7 | Hint mode | On by default in chapter 1, toggleable after | [02](./02-core-loop.md#story--campaign-structure) |
| 8 | Revenue | Varies per client and request class | [02](./02-core-loop.md#economy) |
| 9 | User churn | None | [02](./02-core-loop.md#economy) |
| 10 | Going broke | Debt allowed mid-run (boss penalty, caps at ★★). Finishing in debt fails the level. | [02](./02-core-loop.md#economy), [03](./03-simulation-model.md#8-economy) |
| 11 | Removing components | Stop paying from the next tick. No refund. | [02](./02-core-loop.md#economy) |
| 12 | SLA penalties | Later chapters only | [02](./02-core-loop.md#later-chapter-economy-twists) |
| 13 | MVP live ops | Add/remove nodes, Rolling, Blue-green, Canary, automatic DB failover | [02](./02-core-loop.md#mvp-live-ops) |
| 14 | Why deploy | Performance releases, security patches (forced, with a deadline), infra upgrades | [02](./02-core-loop.md#why-players-deploy) |
| 15 | Bad releases | Always scripted by the level designer | [02](./02-core-loop.md#deploy-strategies-for-app-or-config-changes) |
| 16 | Rewiring mid-run | Yes, as a config deploy through a rollout strategy | [02](./02-core-loop.md#why-players-deploy) |
| 17 | Pause | Inspect-only. Actions require the clock running. | [02](./02-core-loop.md#pausing) |
| 18 | Cache invalidation | Ignored in the MVP | [03](./03-simulation-model.md#11-known-simplifications-and-why-theyre-ok) |
| 19 | Retries | Later chapter (cascading failures) | [03](./03-simulation-model.md#how-components-interact) |
| 20 | Metrics on canvas | Utilization + queue depth on nodes. Details in an inspector. | — |
| 21 | Zones / regions | Zones in ch. 3–4, regions later | [03](./03-simulation-model.md#mvp-subset) |
| 22 | Godot | Latest stable 4.x, Compatibility renderer | [04](./04-tech-stack.md#decision) |
| 23 | Tests | GUT | [04](./04-tech-stack.md#decision) |
| 24 | Hosting | Local only for now | [04](./04-tech-stack.md#decision) |
| 25 | Devices | Desktop browsers only | [04](./04-tech-stack.md#decision) |
| 26 | Desktop export | Maybe someday. No work now. | [04](./04-tech-stack.md#decision) |
| 27 | First playable | One chapter of client levels with the MVP component set | [05](./05-mvp-scope.md) |
| 28 | Time / staffing | **An agent builds full-time. The owner guides product direction.** | [README](./README.md) |
| 29 | Source | Closed for now | [04](./04-tech-stack.md#decision) |
| 30 | Playtesters | Owner tests at checkpoints (M1, M5, M7), then friends/coworkers at M8 | [05](./05-mvp-scope.md) |

## Round 2 decisions (2026-12-16)

| Topic | Decision | Where |
|---|---|---|
| Quiet time | Visible forecast timeline + fast-forward (drops to 1× on alerts) | [02](./02-core-loop.md#run-pacing-avoiding-dead-time) |
| Forecast visibility | Varies by level: full / fuzzy / words only | [02](./02-core-loop.md#run-pacing-avoiding-dead-time), [03](./03-simulation-model.md#traffic-curves) |
| Failing | Restart from the brief, keeping the design | [02](./02-core-loop.md#failing) |
| Solutions | Many viable, one optimal (needed for 3★) | [02](./02-core-loop.md#level-design-rule) |
| Boss | Sarcastic comic. Only judges, never hints. | [06](./06-player-experience.md#story--characters) |
| Hints | Come from a friendly coworker | [06](./06-player-experience.md#story--characters) |
| Clients | Absurd but plausible | [06](./06-player-experience.md#story--characters) |
| Dialogue | Light: Slack-style chat popups | [06](./06-player-experience.md#story--characters) |
| Teaching | Coworker intro on first use + codex | [06](./06-player-experience.md#teaching) |
| Reference solution | Shown after passing | [06](./06-player-experience.md#teaching) |
| Estimation | Built into the brief (DAU, actions/user, peak factor) | [02](./02-core-loop.md#core-loop) |
| Realism vs fun | Fun wins, but never teach something wrong | [01](./01-game-goal.md#guiding-rule-for-design-conflicts) |
| Cache wiring | Cache-aside or read-through, as a per-cache setting | [02](./02-core-loop.md#wiring), [03](./03-simulation-model.md#routing-rules) |
| Traffic model | API endpoints with per-endpoint `work` (fan-out) | [03](./03-simulation-model.md#2-traffic) |
| Backend | Monolith first, services in a later chapter | [02](./02-core-loop.md#wiring) |
| Frontend | Static assets/CDN early. SSR vs SPA in more complex levels. | [02](./02-core-loop.md#wiring) |
| AWS | AWS-calibrated numbers, generic names | [07](./07-aws-calibration.md) |
| Money display | Real $/month, time-compressed | [07](./07-aws-calibration.md#pricing-method) |
| Capacities | From real benchmarks where data exists | [07](./07-aws-calibration.md#capacity--latency-method) |
| Managed vs self-hosted | Not a choice. Everything is managed. | [01](./01-game-goal.md#non-goals-for-now) |
| Build timer | Untimed | [06](./06-player-experience.md#editor--controls) |
| Editor (MVP) | Undo/redo, copy/paste + templates, auto-layout | [06](./06-player-experience.md#editor--controls) |
| Config UI | Right-click quick actions + inspector | [06](./06-player-experience.md#editor--controls) |
| Onboarding | Tutorial level + contextual tooltips | [06](./06-player-experience.md#editor--controls) |
| Observability | A teaching goal: always visible, and the tutorial teaches reading metrics | [06](./06-player-experience.md#observability-a-teaching-goal) |
| Extra mechanics | Alerts/on-call pages, storage growth, security incidents, compliance, achievements per chapter | [02](./02-core-loop.md#later-chapter-economy-twists), [06](./06-player-experience.md) |
| Not chosen | Postmortems, tech debt, team/people | — |
| Comparison | Self + reference only. Leaderboards later. | [06](./06-player-experience.md#progression-extras) |
| Chapters | Mix multiple concepts. Count decided after chapter 1. | [02](./02-core-loop.md#story--campaign-structure) |
| Level authoring | Data files now, editor later | [05](./05-mvp-scope.md) |
| Audio | None for MVP | [06](./06-player-experience.md#presentation) |
| Accessibility | Colorblind-safe states in MVP, the rest later | [06](./06-player-experience.md#presentation) |
| Review process | A playable build per milestone. The agent merges freely. | [README](./README.md) |
| Business | Free / passion project | [01](./01-game-goal.md#non-goals-for-now) |
| Name | `sysdes-game` for now | — |

## Round 3 decisions (2026-12-16)

| Topic | Decision | Where |
|---|---|---|
| Revenue | A **business model per client** (ads, e-commerce, subscription, marketplace, API). Earned from successful user actions. | [02](./02-core-loop.md#business-models) |
| Latency vs money | Slow responses reduce conversion (not churn) | [02](./02-core-loop.md#latency-hurts-conversion) |
| Cash timing | Mixed by model: continuous or billing-interval payouts | [02](./02-core-loop.md#business-models) |
| Achievements | 2–3 per level (client), optional | [06](./06-player-experience.md#progression-extras) |
| Alert bonus | None. Alerts are just useful. | [06](./06-player-experience.md#alerts--on-call-pages) |
| 0.5× speed | Kept | [02](./02-core-loop.md#pausing) |
| Tutorial | The consultancy's own website (the boss's blog) | [02](./02-core-loop.md#story--campaign-structure) |
| Chapter 1 | Sourdough Subscription → Purrfect Pics → Namaste Goats → PetCoin | [02](./02-core-loop.md#story--campaign-structure) |

## Still open

None right now. New questions get added here as they come up.
