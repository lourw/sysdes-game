## Problem
Levels describe endpoints with reads, writes and jobs, but the tick loop never reads them. `Endpoints.expand` and `Router.route` are tested and unused. The App splits one number evenly over whatever it is wired to. Measured at 100 req/s, where 90% of requests do 3 reads and 10% do 1 write and 1 job: the DB should get 270 reads and 10 writes (300 units) and the queue 10 jobs. The sim sends 60 units to the DB and 50 jobs to the queue. Queues, workers and fan-out, which levels are meant to teach, all behave wrongly, and no queued ticket covers it.
## Acceptance criteria
- **AC1**: A regression test reproduces the bug and passes after the fix: the App sends reads, writes and jobs at the rates its level's endpoints define, each only to components that take that class
- **AC2**: A level without endpoints keeps today's numbers from `read_share`
- **AC3**: A worker's writes cost the DB 3 units each, like any other write
## Out of scope
- Static traffic and the CDN (next ticket), key buckets per edge
## Assumptions
- Edges keep one number in the receiver's units. Each class leaves the App for a different component type, so per-class edges aren't needed for this.
