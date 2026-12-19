The client split traffic evenly across its downstreams, so a CDN wired
beside an App received api traffic and the App ran reads, writes and
jobs for static requests too.

Now each node carries its static share along every edge
(RequestMix.static_share + static_in in the forward loop), the client
routes exactly the level's static fraction to wired CDNs and everything
else past them, and the App scales outbound read/write/job work and its
unserved fraction by (1 - static_fraction): static uses App capacity but
generates no database work.
