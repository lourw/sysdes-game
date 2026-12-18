Replace the slice's flat revenue_per_request cash code with a pure Economy
ledger (docs/03 §8) and pluggable BusinessModels: ads, e-commerce and
marketplace earn continuously from their tagged endpoints on successful
requests only, and subscription pays subscribers x fee only at billing
intervals. Costs now cover every node including booting ones, plus usage
charges for CDN GB and queue messages metered per tick.

This makes the four business models data-driven (level's business_model
key), so the slice runs on subscription payouts with no code change.
