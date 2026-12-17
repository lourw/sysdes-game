The status icons (check/warning/cross) are absent from the built-in font,
so they rendered as blanks in the web build, and the "q" backlog prefix was
cryptic. Show the health state as a word (OK/Busy/Full) paired with the
existing color tint, and render the queue as "N waiting" only when non-zero.
Adds a regression test asserting every character show_metrics can produce
exists in ThemeDB.fallback_font; docs/06 accessibility note updated to match.
