extends GutTest

## Schema check for data/calibration.json, the single store for every AWS
## price (docs/07). Every entry must carry value, unit, source and retrieved
## so no number ships without a citation. Extra keys (aws, note, unverified)
## are allowed. With the empty skeleton both tests pass; the loop test turns
## real once T2-T4 record prices.

const CALIBRATION_PATH := "res://data/calibration.json"

const _DIGITS := "0123456789"
const _DAYS_IN_MONTH: Array[int] = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]


## True if s is a real calendar date as "yyyy-mm-dd". Written by hand because
## this engine has no String.is_valid_date(), and Time.get_unix_time_from_-
## datetime_string() logs engine errors on bad input, which GUT reports as
## "unexpected errors" instead of pointing at the offending entry.
static func _is_retrieved_date(s: String) -> bool:
	if s.length() != 10 or s[4] != "-" or s[7] != "-":
		return false
	var y_s: String = s.substr(0, 4)
	var m_s: String = s.substr(5, 2)
	var d_s: String = s.substr(8, 2)
	for part: String in [y_s, m_s, d_s]:
		for ch: String in part:
			if _DIGITS.find(ch) == -1:
				return false
	var y: int = int(y_s)
	var m: int = int(m_s)
	var d: int = int(d_s)
	if y < 1 or m < 1 or m > 12 or d < 1:
		return false
	var max_day: int = _DAYS_IN_MONTH[m - 1]
	if m == 2 and y % 4 == 0 and (y % 100 != 0 or y % 400 == 0):
		max_day = 29
	return d <= max_day


func _calibration() -> Dictionary:
	var f := FileAccess.open(CALIBRATION_PATH, FileAccess.READ)
	assert_not_null(f, "calibration file loads from %s" % CALIBRATION_PATH)
	var doc: Dictionary = JSON.parse_string(f.get_as_text())
	assert_true(typeof(doc) == TYPE_DICTIONARY, "calibration file parses to a Dictionary")
	return doc


func test_file_parses() -> void:
	var doc: Dictionary = _calibration()
	assert_eq(str(doc["region"]), "us-east-1")
	assert_true(typeof(doc["entries"]) == TYPE_DICTIONARY, "entries is a Dictionary")


func test_every_entry_is_sourced() -> void:
	var entries: Dictionary = _calibration()["entries"]
	for key: String in entries:
		var raw: Variant = entries[key]
		assert_true(typeof(raw) == TYPE_DICTIONARY, "%s: entry is a Dictionary" % key)
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var entry: Dictionary = raw
		assert_true(entry.has("value"), "%s: has value" % key)
		var value_type: int = typeof(entry.get("value"))
		assert_true(value_type == TYPE_INT or value_type == TYPE_FLOAT,
			"%s: value is a number" % key)
		assert_gt(float(entry.get("value", 0.0)), 0.0, "%s: value is > 0" % key)
		assert_true(entry.has("unit"), "%s: has unit" % key)
		assert_true(typeof(entry.get("unit")) == TYPE_STRING
			and not str(entry.get("unit")).is_empty(),
			"%s: unit is a non-empty String" % key)
		assert_true(entry.has("source"), "%s: has source" % key)
		assert_true(typeof(entry.get("source")) == TYPE_STRING
			and str(entry.get("source")).begins_with("https://"),
			"%s: source is an https:// URL" % key)
		assert_true(entry.has("retrieved"), "%s: has retrieved" % key)
		assert_true(_is_retrieved_date(str(entry.get("retrieved"))),
			"%s: retrieved is a yyyy-mm-dd date" % key)


## AC1 guard for item 037: every MVP row of the docs/07 mapping table must
## have a priced entry in data/calibration.json. Non-MVP rows (Object
## Storage, WAF, Autoscaling, Monitoring) are deliberately absent.
func test_every_mvp_row_priced() -> void:
	var entries: Dictionary = _calibration()["entries"]
	assert_true(entries.has("app_server.S"), "app_server.S: priced")
	assert_true(entries.has("app_server.M"), "app_server.M: priced")
	assert_true(entries.has("app_server.L"), "app_server.L: priced")
	assert_true(entries.has("worker.S"), "worker.S: priced")
	assert_true(entries.has("worker.M"), "worker.M: priced")
	assert_true(entries.has("worker.L"), "worker.L: priced")
	assert_true(entries.has("load_balancer.base"), "load_balancer.base: priced")
	assert_true(entries.has("db_primary.S"), "db_primary.S: priced")
	assert_true(entries.has("db_primary.M"), "db_primary.M: priced")
	assert_true(entries.has("db_primary.L"), "db_primary.L: priced")
	assert_true(entries.has("db_primary.storage"), "db_primary.storage: priced")
	assert_true(entries.has("db_standby"), "db_standby: priced")
	assert_true(entries.has("read_replica"), "read_replica: priced")
	assert_true(entries.has("cache.S"), "cache.S: priced")
	assert_true(entries.has("cache.M"), "cache.M: priced")
	assert_true(entries.has("cache.L"), "cache.L: priced")
	assert_true(entries.has("queue.requests"), "queue.requests: priced")
	assert_true(entries.has("cdn.transfer"), "cdn.transfer: priced")
	assert_true(entries.has("cdn.requests"), "cdn.requests: priced")


## AC2 (item 038): the recorded numbers keep the real-world ordering —
## a cache is faster than the DB it fronts, on both latency and capacity.
func test_cache_faster_than_db() -> void:
	var entries: Dictionary = _calibration()["entries"]
	assert_true(entries.has("cache.latency"), "cache.latency: recorded")
	assert_true(entries.has("db_primary.latency"), "db_primary.latency: recorded")
	assert_true(entries.has("cache.S.capacity"), "cache.S.capacity: recorded")
	assert_true(entries.has("db_primary.S.capacity"), "db_primary.S.capacity: recorded")
	assert_lt(float(entries["cache.latency"]["value"]),
		float(entries["db_primary.latency"]["value"]),
		"cache latency is faster than DB latency")
	assert_gt(float(entries["cache.S.capacity"]["value"]),
		float(entries["db_primary.S.capacity"]["value"]),
		"cache capacity beats DB capacity")


## AC2 (item 038): provisioning times keep the docs/07:47 order —
## cache < app < replica (compressed for fun, order is the invariant).
func test_provisioning_order() -> void:
	var entries: Dictionary = _calibration()["entries"]
	assert_true(entries.has("provisioning.cache"), "provisioning.cache: recorded")
	assert_true(entries.has("provisioning.app"), "provisioning.app: recorded")
	assert_true(entries.has("provisioning.replica"), "provisioning.replica: recorded")
	var cache_ticks: float = float(entries["provisioning.cache"]["value"])
	var app_ticks: float = float(entries["provisioning.app"]["value"])
	var replica_ticks: float = float(entries["provisioning.replica"]["value"])
	assert_lt(cache_ticks, app_ticks, "cache provisions faster than app")
	assert_lt(app_ticks, replica_ticks, "app provisions faster than replica")
