Cache Design's neighbor lists behind the graph version so
downstream()/upstream() stop scanning all 155+ edges every call:
one rebuild per version bump instead of per lookup (4,100 -> 2,869
us/tick on the 30-node design). Add Design.clear() so reset_canvas
bumps the version and drops the caches; from_dict bumps it after
direct edge appends. Guard the budget with a 30-node perf test
(best of three 300-tick runs, 3 ms/tick ceiling).
