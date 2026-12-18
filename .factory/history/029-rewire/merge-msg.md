Config deploys now ride a rollout: queued config_deploy actions carry an
edge + cache-pattern change set that lands atomically when the last batch
rolls back in (rolling) or at once (big bang), never mid-roll.

queue_action validates config_deploy against the design up front and
returns the refusal reason; refused actions never reach action_log, so
replays stay deterministic. Blue-green/canary are refused: a graph fact
cannot split across two pools.

Docs: docs/03 §7 gains the Config deploy row.
