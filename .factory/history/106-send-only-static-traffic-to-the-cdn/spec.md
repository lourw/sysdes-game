## Problem
The client splits all traffic evenly between a CDN and an App. Measured: with no static endpoint at all, a CDN still takes half of the API traffic and absorbs 95% of it. The misses then count as API requests and cause DB reads. A CDN would be a cheat that makes any level easy, and Purrfect Pics is built around it.
## Acceptance criteria
- **AC1**: A regression test reproduces the bug and passes after the fix: a CDN wired beside an App gets exactly the level's static requests, and none when the level has no static endpoint
- **AC2**: Static requests that reach the App use its capacity but cause no reads, writes or jobs
## Out of scope
- `assets` and `kb` in billing; Object Storage
## Assumptions
- An endpoint whose work is only `static` is static traffic, one CDN request per endpoint request. Levels without endpoints have no static share and keep today's behavior.
