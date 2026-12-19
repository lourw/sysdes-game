# 06 — Player Experience

Everything about what the player sees, reads and touches: story and characters, teaching, the editor, observability, alerts, progression extras, presentation.

## Story & characters

**You're a software architect at a consultancy**, sent to a new client each level.

| Character | Role | Voice |
|---|---|---|
| **The Boss** | Briefs you, watches your numbers, reacts to debt, outages and missed patches | **Sarcastic comic.** Dry, funny, a little mean. *"Oh good, the database is on fire again. Love that for us."* Never gives hints, only judgment. |
| **The Coworker** | A friendly senior engineer. Explains new components on first use, delivers hint-mode tips, nudges you to look at the right metric. | Warm, practical, a bit nerdy. The "good cop". |
| **Clients** | One per level. Describe their app, endpoints and business numbers. React to outages. | **Absurd but plausible**: a cat-photo social network, a goat-yoga booking app, a crypto-for-pets exchange. Silly premise, real traffic patterns. |

**Presentation: light.** Everything happens in **Slack-style chat popups** in a corner of the screen. They're short and skippable, with no cutscenes or portraits beyond small avatars. The brief is a short chat thread with the client and the boss. The debrief includes the boss's verdict.

### Writing guidelines

- Every boss line should be quotable and short (one sentence, two at most).
- Jokes never hide information. If the boss reacts to debt, the UI also shows the debt clearly.
- Clients speak in business terms ("our users hate waiting"). The coworker translates them into tech ("that's your p99").

## Teaching

| Tool | When |
|---|---|
| **Coworker intro** | The first time a component or concept appears in a level, the coworker explains it in 2–3 chat lines |
| **Codex** | An in-game encyclopedia. One entry per component and concept: what it is, when to use it, tradeoffs, and its real-world equivalent ("like ElastiCache / Redis on AWS"). Entries unlock as you meet them. |
| **Hint mode** | On by default in chapter 1, toggleable afterward. The coworker highlights the current bottleneck. |
| **Reference solution** | Unlocks **after passing** a level. Shown side by side with your design and both scores. |
| **Estimation in the brief** | Briefs give DAU, actions per user and peak factor, so players learn back-of-envelope math by needing it |

## Observability (a teaching goal)

Reading metrics is a core skill the game teaches. It isn't a resource you buy.

- **Always visible on nodes:** a utilization bar, queue depth, and health state.
- **Inspector panel:** per-node graphs (rate, latency, utilization, errors), and per-endpoint p50/p99 for the App and Client.
- **Global HUD:** the p99 vs target line, error rate, cash and burn rate, and the forecast timeline.
- **The tutorial teaches reading metrics.** The coworker walks through cause and effect live: *"Watch the DB utilization… now I'll add read traffic… see p99 bend upward? That's queueing."* Later levels assume you can read a graph.
- The debrief's cause chain uses **the same graphs** as the HUD, so players learn to recognize the patterns.

## Alerts & on-call pages

- Players can **set alert thresholds** on metrics, e.g. "page me if DB utilization > 80% for 10s".
- When an alert fires: a pager sound/visual, fast-forward drops to 1×, and the node pulses.
- **Default alerts** come preconfigured in early levels. Later levels start with none, and setting them up well is part of the skill.
- **Noisy alerts** (firing constantly) annoy the boss: *"Your pager went off 40 times. Are you okay?"*
- **Alerts give no score bonus.** They're simply useful: you react sooner.

## Editor & controls

- **The launch build is untimed.** Think as long as you want.
- **Config UI:** right-click a node for a **quick-actions menu** (add instance, resize, deploy, failover). Click it to open the full **inspector** (all settings and live metrics).
- **MVP editor features:**
  - **Undo/redo** (build mode only, since live actions can't be undone)
  - **Clear canvas** (build mode only, after a confirmation): wipes the canvas back to a single client
  - **Copy/paste**, and **templates/blueprints** (save "my standard web stack" and reuse it)
  - **Auto-layout** to tidy the graph
- **Onboarding:**
  - A **guided tutorial level** with the coworker: place, wire, launch, read metrics, scale.
  - After that, **contextual tooltips** the first time you meet a new UI element.

## Progression extras

- **Achievements per level: 2–3 per client.** Optional challenges for replay value, tied to that client's story, e.g. Namaste Goats: *"Zero errors when retreat bookings open"*, or *"Finish having spent under 50%"*. Achievements are the only thing that persists between levels, apart from stars. They have no effect on gameplay.
- **Comparison:** only your own best score and the reference solution for now. **Leaderboards later.**

## Presentation

- **Visual style:** a clean whiteboard-style diagram plus **juice**: glowing traffic dots, nodes that pulse and shake under load, particle bursts on crashes.
- **Accessibility (MVP):** **colorblind-safe health states**, using words (OK / Busy / Full) as well as color (words for now because the built-in web font has no ✓ / ⚠ / ✕; hatching for degraded). Text scaling, reduced motion, etc. come later.
- **Audio:** none for the MVP. Later: SFX (clicks, pager, alarms) and music that intensifies under load.
- **Platform:** desktop browsers, mouse and keyboard.
