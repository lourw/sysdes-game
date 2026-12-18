A node now runs one rollout at a time: a second deploy or config deploy is
refused with a reason while one is queued or live there, and a rollback is
blocked mid-roll except for blue-green, which switches back itself. This
fixes two deploys on one node double-dipping the server pool negative.
queue_action now validates kind, node and strategy for every action, so
actions the simulator cannot run are refused at queue time and never reach
action_log, keeping replays deterministic. Unknown-node actions are no
longer logged; docs/02 records the single-rollout rule.
