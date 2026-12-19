Requests whose work class no wired downstream accepts (writes with no
DB, jobs with no queue, reads with nothing that serves reads) silently
vanished instead of failing. AppSim.unserved_fraction now maps the App's
downstreams to the classes they accept, RequestMix.needing gives the
share of endpoints needing what's missing, and Simulator.step counts
that fraction of throughput as errors, feeding the run error rate and
the backward pass so the client sees it too.

Relays (read-through cache, lb, cdn) keep the even-split legacy path.
Regression tests: app->replica writes and app->db jobs each error at
their endpoint share.
