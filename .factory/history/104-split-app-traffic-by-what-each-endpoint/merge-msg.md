The App split all traffic evenly across its downstreams, so reads
landed on queues and worker job writes reached the DB uncosted.

App now routes reads, writes and jobs by class at the work per request
its level's endpoints define (new RequestMix; levels without endpoints
fall back to the read_share split and keep today's numbers), and a
worker charges its job's work as 3 DB units per write, like any write.
