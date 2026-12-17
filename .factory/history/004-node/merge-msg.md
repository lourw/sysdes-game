Model a server pool as a NodeModel: below saturation, wait follows the
Sakasegawa M/M/c approximation; at or above it, a backlog accumulates by
(rate - capacity) * dt and drains once the rate falls, with requests past
max_queue counted as dropped. Hand-computed fixtures pin every branch,
including zero capacity, so levels can compose pools from data alone.
