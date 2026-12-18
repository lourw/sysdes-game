# 04 — Medium & Tech Stack

**Status:** Decided: **Godot 4 (GDScript), web export** (Option C). See [Decision](#decision) and [Performance plan](#performance-plan-godot) at the bottom.

## What the tech needs to support

These requirements come from [01 Game Goal](./01-game-goal.md) and [02 Core Loop](./02-core-loop.md):

| Need | Why | Implication |
|---|---|---|
| **Node-graph editing** | Build mode is drag, drop, wire up and configure components | We need pan/zoom, connectable ports and selection. Building these from scratch is a lot of work. |
| **Lots of UI** | Briefs, config panels, budget meter, debrief charts, level select | Forms, panels and text layout should be cheap to build |
| **Animated traffic** | Run mode shows requests flowing, queues filling, nodes glowing | Hundreds to thousands of moving sprites at 60fps |
| **Deterministic simulation** | Scores must be fair and replays exact. Levels must be balanced. | The sim must be independent from rendering, seeded, and runnable headless |
| **Browser, instant load** | Share with a link, play on a lunch break | Small bundle, fast first load, static hosting |
| **Shareable designs** | Sandbox "beat my design" | Serialize a design to a URL |

The key observation is that **this game is roughly 70% tool UI (build mode) and 30% animation (run mode)**. That's very different from an action game, and it's the main thing that should drive the choice.

## Architecture (the same whatever the stack)

Keep three layers strictly separate:

```
┌──────────────┐   design (JSON)   ┌──────────────┐   sim snapshots   ┌──────────────┐
│  BUILD UI    │ ────────────────► │  SIM ENGINE  │ ────────────────► │  RUN VIEW    │
│ graph editor │                   │ pure logic,  │   (per tick)      │ animation,   │
│ panels, $$   │ ◄── level data ── │ seeded,      │                   │ debrief      │
└──────────────┘                   │ headless     │                   └──────────────┘
                                   └──────────────┘
```

- **The sim engine is a pure module.** It takes in a design, a level and a seed. It outputs per-tick metrics and events. It has no rendering and no UI imports.
- This gives us unit tests ("a single DB fails at 2k req/s"), a balancing script that auto-solves levels to check budgets, exact replays for the debrief, and the option to move it into a Web Worker later.
- **Levels are data** (JSON/TS files): traffic curves, events, budget, targets, the allowed components. New levels never need new code.

## Options

### A. Web app: TypeScript + React + React Flow + PixiJS ⭐ Recommended

- **Build mode:** [React Flow](https://reactflow.dev) provides pan/zoom, draggable nodes, ports, edges and selection out of the box. It's used by many node-editor products.
- **Run mode:** a [PixiJS](https://pixijs.com) (WebGL) canvas draws the packet animations on top of the graph or in place of it. It handles thousands of sprites easily.
- **UI:** React plus plain CSS or Tailwind for briefs, panels and the budget meter.
- **Pros:** By far the least work for the 70% that's tool UI. Huge ecosystem and documentation. Tiny bundle and instant load. TypeScript knowledge carries over to almost any job.
- **Cons:** "Game feel" (juice, screen shake, particle effects) is up to you. You have to sync two rendering systems: React Flow's DOM for nodes and Pixi's canvas for packets.
- **What you'd learn:** TypeScript, React, graph editors, WebGL rendering, simulation design.

### B. Pure 2D web game framework: Phaser or PixiJS only

- Everything is drawn on one canvas, including the editor.
- **Pros:** One rendering system and full visual control. Feels more like a "game" from day one.
- **Cons:** You'd build the graph editor yourself (drag, connect, hit-testing, pan/zoom) and every UI panel and form on a canvas. That's weeks of work before the game is fun.
- **When to pick it:** if the visual style should be highly stylized (pixel art, characters) and not look like a diagram.

### C. Game engine: Godot 4 (GDScript), exported to the web

- Godot has a built-in `GraphEdit` node editor and a good UI system, plus real game tooling (animation, particles, audio, scenes).
- **Pros:** You learn a real game engine. Game feel comes easy. It's free and open source.
- **Cons:** The web export is a few tens of MB of WebAssembly, so the first load is slower. C# projects can't export to the web, so you'd use GDScript. Web-specific things like share-by-URL and deep links are clunkier. The skills don't carry over as much outside games.
- **When to pick it:** if learning game development itself is a goal, or the game might go to Steam or desktop later.

### D. Rust + WASM (Bevy/macroquad)

- Fast and fun to learn, but the UI and graph-editor tooling is immature. It's the most work for this kind of game. **Not recommended.**

## Comparison

| | A. React + Flow + Pixi | B. Phaser/Pixi only | C. Godot web | D. Rust/WASM |
|---|---|---|---|---|
| Graph editor | ✅ Off the shelf | ❌ Build it | ✅ `GraphEdit` | ❌ Build it |
| UI panels | ✅ Trivial | ⚠️ Painful | ✅ Good | ⚠️ Immature |
| Game feel / juice | ⚠️ Manual | ✅ Good | ✅ Best | ⚠️ Manual |
| Load time / size | ✅ Tiny | ✅ Small | ⚠️ Large | ⚠️ Medium |
| Share via URL | ✅ Native | ✅ Native | ⚠️ Workable | ✅ Native |
| Time to first playable | ✅ Fastest | ⚠️ Slow | ✅ Fast | ❌ Slowest |
| Transferable skills | ✅ Broad | ⚠️ Narrow | ⚠️ Game dev | ⚠️ Niche |

## Recommended stack (Option A)

| Concern | Choice | Notes |
|---|---|---|
| Language | **TypeScript** | Strict mode. Shared types for designs and levels. |
| Build tool | **Vite** | Fast dev server, static output |
| UI | **React** | |
| Graph editor | **React Flow (`@xyflow/react`)** | Custom node types per component |
| Run-mode rendering | **PixiJS** | Overlay canvas for packets and effects |
| State | **Zustand** | Small, simple global store (design, budget, level) |
| Simulation | **Hand-written TS module** | Tick-based, seeded RNG. Moves to a Web Worker if needed. |
| Charts (debrief) | **uPlot** or a small SVG component | Latency/error timelines |
| Tests | **Vitest** | Mostly sim engine tests |
| Share links | **lz-string** | Compress design JSON into the URL hash |
| Hosting | **Cloudflare Pages / GitHub Pages / Vercel** | Static, free tier |
| Persistence (MVP) | **localStorage** | Progress and stars. No backend until leaderboards. |

**No backend for the MVP.** Everything runs client-side. A backend only becomes necessary for leaderboards or accounts.

## A suggested way to de-risk the choice

Before committing, spend a weekend on a **spike**:

1. Use React Flow to place a Client → LB → 2 × App Server → DB graph.
2. Write a ~100-line sim that pushes req/s through it and computes per-node utilization.
3. Animate dots along the edges with Pixi, and color nodes by utilization.

If that feels good to build and to look at, lock in Option A. If the diagram look feels too much like a "tool" and you want a more stylized game, reconsider B or C at that point. Only the rendering layer changes, because the sim engine stays the same.

## Decision

**Godot 4 + GDScript, exported to the web.** We chose it because learning a real game engine is one of the project's goals, and because game feel (animation, particles, audio) comes easier. The architecture rules above still apply: the sim engine stays a pure GDScript module with no node or scene dependencies, and levels stay as data (`.tres` resources or JSON).

| Concern | Choice |
|---|---|
| Engine | Godot 4.x (latest stable), Compatibility renderer for the widest browser support |
| Language | GDScript, with static typing everywhere (`var x: int`) for speed and safety |
| Build mode | `GraphEdit` / `GraphNode` for the editor, `Control` nodes for panels |
| Run mode | `MultiMeshInstance2D` for packet dots, `GPUParticles2D` for effects |
| Sim engine | Pure `RefCounted` classes, seeded `RandomNumberGenerator`, tick-based |
| Tests | **GUT**, run headless from the CLI. Mostly on the sim engine. |
| Save / progress | `user://` storage (IndexedDB on web); the design is autosaved per level, runs in progress are not saved |
| Share links | Later: design + action log → compressed → URL hash (via `JavaScriptBridge` on web) |
| Hosting | **Local only for now.** Probably itch.io (private) once friends playtest. |
| Devices | **Desktop browsers only** (mouse + keyboard) |
| Repo | **Closed source for now.** Desktop/Steam export is "maybe someday", so no work on it now. |
| Export | Single-threaded web export, so no special server headers are needed |

- [x] Choose a stack: **C (Godot)**
- [ ] Weekend spike in Godot: Client → LB → 2 × App → DB in `GraphEdit`, a tick sim, dots on edges, nodes colored by utilization
- [ ] Measure the spike in a browser: frame time with 2,000 dots, sim time per tick
- [x] Record the outcome here

### Outcome of playtest 1 (2026-12-17)

**Go on Godot and `GraphEdit`.** Owner's verdict on the web build:

- **Performance:** "seems fine". This is an impression: no frame time with 2,000 dots was written down, so that box stays open. Item 078 holds the 60fps target.
- **Graph editor:** good. Keep `GraphEdit`, no custom graph control.
- **Fun:** looks fun once components can be connected. A bug made every dragged wire vanish (item 082), so no full run was played in this playtest.

### How to measure in Chrome (perf mode)

Turn perf mode on with `perf=1` in the URL query (web) or `--perf` in the
user args (desktop). It forces 2,000 dots and every 5 seconds prints
`perf: avg X ms, worst Y ms, dots N` to the console and shows the same
line in a corner label (`game/run/perf_probe.gd`).

1. `make web && make serve`, then open http://localhost:8060/?perf=1
2. Build Client → LB → 2 × App → DB and press Launch.
3. Read the corner label (or the DevTools console) every 5 s for avg and
   worst frame time; DevTools → Performance records more detail.
4. Sim time per tick comes from `tests/sim/test_perf.gd` (`make test`).
5. Fill the numbers against the checklist above and tick it.

## Performance plan (Godot)

**The question:** can Godot in a browser handle "millions of events"?

**The answer:** yes, as long as we don't simulate each request as its own object. No engine would run that well in a browser, and the game doesn't need it.

### 1. Simulate flows, not individual requests

Treat traffic as **rates** (req/s) flowing through the graph, the way a fluid model does. On each sim tick:

1. Each client emits a rate according to the level's traffic curve.
2. Rates are pushed through the graph. LBs split them, caches divert hits, queues buffer.
3. For each node, compute `utilization = incoming rate / capacity`.
4. Queueing math gives latency and queue growth. Latency explodes as utilization approaches 100%.
5. When `rate > capacity`, the overflow becomes queue backlog, then errors.

The cost per tick is **O(nodes + edges)**, roughly 50–100 operations. A 2-minute run at 10 ticks/sec is about 1,200 ticks, so the **whole run is well under 1 million operations**. Even slow GDScript handles that in milliseconds, while still representing *millions of requests* as numbers.

### 2. Model distributions as buckets, not per-request

Some mechanics seem to need individual requests, but they don't:

- **Hot keys:** split the key space into ~10–20 popularity buckets (a Zipf distribution), each with its own rate. Caches and shards act per bucket.
- **p99 latency:** keep a small latency histogram per tick (fixed bins), not a list of every request.
- **Errors and timeouts:** track them as rates, e.g. "3% of requests to this node time out".

### 3. Visual dots are samples, not the simulation

- Each dot on screen stands for *N* requests, e.g. "1 dot = 500 req/s", with a cap of about 1,000–3,000 dots.
- Draw them all with **one `MultiMeshInstance2D`** (a single draw call). **Never create one Node per packet.** That's the most common way Godot performance gets ruined.
- Dot density and color show the rate and health. The player reads "a lot of traffic", not exact counts.

### 4. Escape hatches if we need them

- **Live stepping is cheap.** Players act mid-run, so the sim steps one tick at a time (a tick costs well under 1ms). The debrief replay re-simulates from `seed + action log`, which gives scrubbing and rewind after the run. See [03 §1](./03-simulation-model.md#1-time).
- **Tracer requests.** If we want "follow one request" visuals, simulate a small number of individual tracers (e.g. 100) through the flow results. It's cosmetic and cheap.
- **GDExtension (C++/Rust).** It's available if the sim somehow becomes a bottleneck. On the web it requires a special build setup, so we treat it as a last resort.

### Web export caveats to remember

- The first load downloads the engine (several tens of MB, and less when compressed). We'll show a progress bar. itch.io handles this well.
- C# can't export to the web, so we use GDScript only.
- Threaded web export needs cross-origin isolation headers. We'll stay single-threaded, which is fine because the sim is cheap.
- Mobile browsers are best-effort. Desktop browsers are the target.
