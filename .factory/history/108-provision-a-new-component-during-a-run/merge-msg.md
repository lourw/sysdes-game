Add a queue-time add_node action that joins a new component to the live
run unwired (no edges, empty pool), billed from the tick the order
applies and serving only after its boot, reusing the add_app Operation
path. Refuses duplicate ids (queued adds included), unknown or source
types, and a second writable primary, each with a reason. Removing the
node while it boots cancels the op and stops its cost.

Docs: 03-simulation-model "Provision node" now splits add_app/add_node.
