# 05 — MVP Scope & Milestones

**Status:** Ready to build. This is the agent's work plan: the milestones run in order, and every task has acceptance criteria.

## MVP definition

**The MVP is "Chapter 1, playable in a desktop browser":** the tutorial plus 4 client levels, with the full core loop (brief → launch build → live ops → debrief), running from a local web build.

### In scope

| Area | Included |
|---|---|
| **Levels** | Tutorial (consultancy website), Sourdough Subscription, Purrfect Pics, Namaste Goats, PetCoin |
| **Components** | Client, Load Balancer, App Server (S/M/L), Cache (cache-aside + read-through), DB Primary (+ standby), Read Replica, Queue, Worker Pool, CDN (static assets only) |
| **Traffic** | Endpoints with `work` fan-out, key buckets/skew, keyframe curves + noise, forecast modes |
| **Sim** | Flow model, M/M/c node math, backlog, backpressure (Little's Law), tracers for p99, crash/degrade events |
| **Live ops** | Provision/remove, Rolling, Blue-green, Canary, config deploys (rewiring), automatic DB failover, scripted bad releases, security patch with a deadline |
| **Economy** | Business models: subscription, ads, e-commerce, marketplace. Conversion loss from latency, debt rules, stars. |
| **UI** | Graph editor (typed ports, undo/redo, copy/paste, templates, auto-layout, clear canvas), right-click quick actions, inspector, HUD, forecast timeline, speeds (pause-inspect / 0.5× / 1× / 2× / 4× / fast-forward), alerts, autosave of the current design |
| **Story & teaching** | Boss + coworker + client chat popups, coworker intros, codex (MVP entries), hint mode, debrief with cause chain + replay, reference solution after passing, 2–3 achievements per level |
| **Presentation** | Clean diagram + juice, colorblind-safe health states |
| **Numbers** | AWS-calibrated (from [07](./07-aws-calibration.md)) |

### Out of scope (later)

Sandbox mode, zones/regions, sharding, NoSQL databases, rate limiter/WAF, autoscaling, services split, SSR/SPA choice, retries/circuit breakers, storage growth, security breaches, compliance rules, SLA penalties, manual replica promotion, DB resize, API-platform business model, audio, leaderboards, share links, level editor, accessibility beyond colorblind states, mobile.

## Milestones

```
M0 Setup ─► M1 Vertical slice ─► M2 Sim core ─► M3 Calibration ─► M4 Build mode
                 ★ playtest 1                                          │
   M8 Polish & web ◄─ M7 Chapter 1 content ◄─ M6 Story & debrief ◄─ M5 Run mode & live ops
     ★ release to friends     ★ playtest 3                              ★ playtest 2
```

★ = **owner checkpoint**: a playable build, plus a short changelog with screenshots/GIFs. The agent merges freely between checkpoints.

---

### M0 — Project setup

| Task | Acceptance criteria |
|---|---|
| Godot project | The latest stable Godot 4.x project at the repo root, using the Compatibility renderer. It opens without errors. |
| Folder layout | `sim/` (pure logic, no Node/scene dependencies), `game/` (scenes, UI), `data/` (levels, calibration), `tests/`, `docs/` |
| GUT + headless runner | `godot --headless -s addons/gut/gut_cmdln.gd` runs all tests and exits non-zero on failure. A `make test` (or script) wraps it. |
| Lint rule: sim purity | A test or script fails if any file in `sim/` references `Node`, `SceneTree` or `get_tree` |
| Web export preset | A single-threaded web export builds to `build/web/` and runs from a local static server |
| `CLAUDE.md` | Points the agent to `docs/`, the test command, the sim-purity rule, and "docs are the source of truth" |

### M1 — Vertical slice (de-risk) ★ Playtest 1

A crude but complete version of the Sourdough level, proving the engine choice and the fun.

| Task | Acceptance criteria |
|---|---|
| Minimal sim | Client → LB → App ×N → DB. It computes rates, utilization and latency per tick. Unit tests cover saturation (`ρ ≥ 1` → backlog grows). |
| Minimal editor | Place those 4 component types with `GraphEdit`, wire them, and add/remove App instances |
| Minimal run view | Runs on the build canvas: dots along edges via **one `MultiMeshInstance2D`**, nodes colored by utilization, cash + p99 on screen, 1×/4× speed |
| Live action | Add an App server mid-run, with a boot delay |
| Perf check | In Chrome, the web build holds 60fps with 2,000 dots, and a sim tick takes < 1ms (both logged) |
| Owner checkpoint | A build plus notes: "does this feel like it could be fun?" Go/no-go on Godot. |

### M2 — Sim core (headless, fully tested)

Implements [03 Simulation Model](./03-simulation-model.md) for the MVP components.

| Task | Acceptance criteria |
|---|---|
| `Flow` + traffic | Endpoints expand to classes with the correct fan-out. Zipf buckets sum to 1. Curve interpolation + seeded noise are deterministic. |
| Node model | Sakasegawa wait, backlog, drops and timeouts match hand-computed fixtures (±1%) |
| Routing | Priority rules, even splits, `unroutable` errors. Cache-aside splits misses at the App, read-through forwards from the Cache. |
| Components | Each MVP component has tests for normal operation, saturation and crash |
| Interaction | Forward + backward pass. A test shows backpressure: a slow DB raises App latency and lowers App effective capacity with an idle CPU. A test shows a Queue breaks the coupling. |
| Tracers | p50/p99 from 200 tracers/tick. Per-endpoint p99 available. |
| Events | Crash/degrade with LB detection delay. A cache crash resets warmth. |
| Operations | Provision, rolling, blue-green, canary, config deploy, auto failover: each is a state machine with tests for capacity over time and cost over time |
| Economy | 4 business models, interval payouts, the conversion curve, debt rules |
| Scorer | 10s windows, pass/fail, stars, and a cause chain for the first failing window |
| Determinism | The same design + level + seed + action log produce byte-identical snapshots (test) |
| Perf budget | A 900-tick run with 30 nodes completes in < 300ms headless (test) |

### M3 — AWS calibration

| Task | Acceptance criteria |
|---|---|
| Research | Every row of the [07](./07-aws-calibration.md) mapping has us-east-1 prices with `source` + `retrieved` date |
| Capacities | Redis/RDS figures cited. The App req/s assumption is documented. |
| `data/calibration.json` | Loaded by the sim. The placeholders in 03 §9 are replaced. |
| Sanity | The Steady Growth sanity check from 03 §9 still shows "App saturates first, then the DB" with the real numbers |

### M4 — Build mode

| Task | Acceptance criteria |
|---|---|
| Palette | Shows only the level's allowed components, with name, $/mo and a tooltip |
| Typed ports | Invalid connections are rejected with a reason. Cycles are rejected. |
| Inspector + quick actions | Click → inspector (size, count, cache pattern, standby). Right-click → quick actions. |
| Cost meter | Live $/mo vs starting cash, and a burn vs estimated revenue forecast |
| Undo/redo | All build-mode edits, at least 50 steps |
| Copy/paste + templates | Duplicate a selection. Save/load a named template to `user://`. |
| Auto-layout | One click produces a left-to-right layered layout with no overlaps |
| Brief screen | Client chat, endpoints, business numbers (DAU etc.), targets, and the forecast shown per the level's mode |

### M5 — Run mode & live ops ★ Playtest 2

| Task | Acceptance criteria |
|---|---|
| Live stepping | The sim steps at the playback rate. Actions apply at the next tick and are added to the action log. |
| Speeds | Pause is inspect-only (actions disabled while paused), plus 0.5× / 1× / 2× / 4× / fast-forward |
| Visuals | Dot density per edge, utilization bar + queue depth on nodes, health states with icons (colorblind-safe), juice (pulse, shake, crash particles) |
| HUD | p99 vs target, error rate, cash + burn, the payout countdown for interval models, the forecast timeline with a "now" marker |
| Live ops UI | Every MVP operation can be started from the quick actions, shows progress on the node, and can be cancelled or rolled back where that applies |
| Alerts | Default alerts per level, and user-defined thresholds. On firing: a pager visual, fast-forward drops to 1×, the node pulses. |
| Owner checkpoint | Sourdough + Purrfect Pics are playable end to end, without story polish |

### M6 — Story, teaching & debrief

| Task | Acceptance criteria |
|---|---|
| Chat system | Slack-style popups from boss/coworker/client, driven by level data triggers (time, event, metric threshold, debt). Skippable. |
| Coworker intros | Fire the first time each component appears in a level |
| Codex | An entry for each MVP component and concept, including "like X on AWS". Unlocked on first encounter, persisted. |
| Hint mode | On by default in the tutorial and chapter 1. Highlights the current bottleneck node with a coworker line. Toggle in settings. |
| Debrief | Pass/fail, stars, cash-flow graph, incident + action timeline, cause chain, and replay with scrubbing (re-simulated from the action log) |
| Reference solution | Unlocks after passing. Side by side with the player's design and scores. |
| Achievements | 2–3 per level, defined in level data, persisted |
| Progress | Stars, achievements and codex saved to `user://` |

### M7 — Chapter 1 content ★ Playtest 3

| Task | Acceptance criteria |
|---|---|
| Level data | Tutorial + 4 levels as data files: client, business model, endpoints, curves, events, scripted bad releases, security patch, dialogue, achievements, reference solution |
| Tutorial | Teaches: place, wire, launch, **read metrics** (the coworker demonstrates cause and effect), scale, a deploy |
| Balancing script | Headless. For each level: the reference solution gets 3★. At least 2 structurally different designs pass. A naive design fails. Starting cash can't afford the peak architecture up front. |
| Level length | Tutorial + Sourdough take 2–5 min at 1×, the others ≤ 10 min |
| Boss voice | Every boss line is ≤ 2 sentences and sarcastic, and never the only source of important info |
| Owner checkpoint | The whole chapter playable. The owner plays it cold and gives feedback. |

### M8 — Polish & web build (release to friends)

| Task | Acceptance criteria |
|---|---|
| Playtest fixes | All owner feedback from playtest 3 resolved or ticketed |
| Loading | A progress bar during engine download. Time to interactive is recorded. |
| Perf | 60fps in Chrome and Firefox on a mid-range laptop during the heaviest level |
| Stability | No errors in the browser console during a full chapter playthrough |
| Build | `build/web/` is served locally with a one-line command. A zip is ready to share with friends. |

---

## Definition of done (every task)

- Docs updated if behavior differs from them (the docs are the source of truth)
- GUT tests pass headless, and every new sim behavior has a test
- No `sim/` purity violations
- Merged to the main branch with a descriptive commit

## Risks & mitigations

| Risk | Mitigation |
|---|---|
| Godot web export feels slow or heavy | M1 measures it early. A go/no-go is made at playtest 1. |
| The sim is "correct" but not fun | Vertical slice first. The owner plays before the full sim is built. |
| Level balance is fragile | Headless balancing script in M7. Calibration data lives in one file. |
| `GraphEdit` limitations (styling, ports) | Evaluate in M1. Fall back to a custom `Control`-based graph if needed. |
| The economy is confusing (4 models) | Chapter 1 introduces one model per level, and the coworker explains each |
| Scope creep from the "later" list | Anything not in this doc's *In scope* table needs an owner decision |
