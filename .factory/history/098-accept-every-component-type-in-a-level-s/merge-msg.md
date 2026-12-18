Validate level palettes against ComponentRegistry.TYPES instead of a
hard-coded four-entry list, so levels may use all nine registered
component types (replica, cache, cdn, queue, worker included).

Non-string and unregistered entries are still rejected by name; the
error message is unchanged. Adds a regression test asserting a palette
of all nine registered types validates cleanly.
