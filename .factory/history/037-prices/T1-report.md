Status: done
Gate: PASS (lint, test)
## Changed
- `data/calibration.json`: new skeleton exactly as the packet specifies (`region` us-east-1, `currency` USD, `pricing_model` on-demand, empty `entries`); T2-T4 fill entries in.
- `tests/test_calibration.gd`: new GUT test validating the file parses and that every entry carries value/unit/source/retrieved (AC2). Extra keys (aws, note, unverified) are allowed.
- `tests/test_calibration.gd.uid`: Godot-generated uid, committed with the script.
## Tests
- `test_file_parses` in `tests/test_calibration.gd`: file loads from res://, parses to a Dictionary, `region == "us-east-1"`, `entries` is a Dictionary. Passes on the empty skeleton.
- `test_every_entry_is_sourced` in `tests/test_calibration.gd`: AC2 test; vacuously true on the empty skeleton. Verified it bites: temporarily added bogus entries (missing all fields; value 0, empty unit, http:// source, retrieved "2026-02-30") and the test failed with all 13 relevant asserts naming the entry key, then reverted.
## Follow-ups
- Deviation from the packet: this engine build has no `String.is_valid_date()` (parse error), and `Time.get_unix_time_from_datetime_string()` logs engine errors on invalid input, which GUT reports as "unexpected errors" instead of pointing at the offending entry. Replaced with a static `_is_retrieved_date()` helper validating ISO `yyyy-mm-dd` including leap years. If a later task wants a different date format, update the helper.
- `data/calibration.json` uses the packet's 4-space indentation verbatim; `data/levels/*.json` use tabs. Whichever way the repo wants to settle JSON style, this file can follow.
- No prices recorded, no key-existence test, no sim/ wiring — all out of scope per packet (T2-T4).
