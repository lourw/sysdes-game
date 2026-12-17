# 00 — Prior Art

Existing projects close to our concept. These came from a quick web search on 2026-12-16. Nobody has played them yet, and their status and licensing haven't been checked.

| Project | What it is | Notes |
|---|---|---|
| [SystemDesignSim](https://github.com/javanhut/SystemDesignSim) | Desktop GUI game (Go + Fyne). You build and scale infrastructure: LBs, caches, DBs, CDNs. | The closest match. Levels are scored on latency, uptime, error rate and budget. Desktop only. |
| [Server Survival](https://raw.githubusercontent.com/pshenok/server-survival/main/README.md) | 3D game where you play a "Cloud Architect". Services degrade under load, and malicious traffic arrives in waves. | Leans toward tower defense: repair mechanics and attack waves. |
| [System Design Simulator](https://system-design-simulator-blond.vercel.app/) | Browser canvas: drag, wire, simulate. | Already proves the "drag, wire, simulate" idea works in a browser. |
| [Load Balancing Blitz](https://medium.com/google-cloud/load-balancing-blitz-introduction-0bfe6ef55997) | Google Cloud demo. You hand-route traffic and compete against a real LB. | Narrow: covers only load balancing. |
| [AlgoMaster animations](https://algomaster.io/animations/system-design) | Animated explainers. | Teaching material, not a game. Useful as a visual reference. |

## How we can stand out

The basic idea is already taken. Whether we're worth building depends on how well we execute.

**Decided:** We're closest to System Design Simulator. We set ourselves apart by being a *game rather than a simulator*. That means distinct level types with different traffic shapes, a hard budget in every level, star scoring and campaign progression. See [02 Core Loop](./02-core-loop.md).

Other ideas we can build on:

- **Explained failure.** After every run, a replay timeline shows what broke first and why ("DB hit 100% CPU at t=3:02 → queue backed up → p99 blew past 200ms"). This is our "learn by breaking things" pillar.
- **Honest, tunable simulation.** Behavior follows queueing theory, so the lessons carry over to real systems.
- **Designed progression.** A curated campaign where each level teaches one concept, instead of an open sandbox.
- **Browser-native and shareable.** Designs can be shared via URL, and "beat my design" challenges become possible.

## To do

- [ ] Play SystemDesignSim and System Design Simulator for ~30 minutes each. Note what works and what feels confusing.
- [ ] Search Steam and itch.io for "infrastructure tycoon" or "server management" games.
