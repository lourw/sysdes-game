Design.add_edge now refuses a wire into a second db node with
"Only one primary database can take writes", so the MVP has exactly
one SQL write primary. Unwiring or deleting the primary frees the
slot, and several app servers can still share the one db.

Docs updated: DB Primary is a SQL database taking all writes, and
NoSQL databases join sharding in the out-of-scope list.
