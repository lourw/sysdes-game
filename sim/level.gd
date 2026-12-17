class_name Level
extends RefCounted

## Typed view of a level JSON file (data/levels/*.json).
##
## Field set follows the level schema in docs/03-simulation-model.md §2
## (traffic curve keyframes, noise, forecast modes) and docs/05-mvp-scope.md:135.
## Parsing only: validation lives elsewhere.


# Required-shaped fields.
var id: String = ""
var name: String = ""
var length: int = 0
var curve: Array = []
var targets: Dictionary = {}

# Optional scalars (defaults mirror what the sim reads today).
var noise: float = 0.0
var read_share: float = 1.0
var starting_cash: float = 0.0
var revenue_per_request: float = 0.0
var ticks_per_month: float = INF

# New schema fields, typed by shape.
var client: Dictionary = {}
var business_model: String = ""
var endpoints: Array = []
var events: Array = []
var releases: Array = []
var palette: Array = []
var forecast: String = ""


static func from_dict(data: Dictionary) -> Level:
	var lv := Level.new()
	lv.id = str(data.get("id", ""))
	lv.name = str(data.get("name", ""))
	lv.length = int(data.get("length", 0))
	lv.curve = data.get("curve", [])
	lv.targets = data.get("targets", {})
	lv.noise = float(data.get("noise", 0.0))
	lv.read_share = float(data.get("read_share", 1.0))
	lv.starting_cash = float(data.get("starting_cash", 0.0))
	lv.revenue_per_request = float(data.get("revenue_per_request", 0.0))
	lv.ticks_per_month = float(data.get("ticks_per_month", INF))
	lv.client = data.get("client", {})
	lv.business_model = str(data.get("business_model", ""))
	lv.endpoints = data.get("endpoints", [])
	lv.events = data.get("events", [])
	lv.releases = data.get("releases", [])
	lv.palette = data.get("palette", [])
	lv.forecast = str(data.get("forecast", ""))
	return lv


static func load_file(path: String) -> Level:
	var f := FileAccess.open(path, FileAccess.READ)
	return from_dict(JSON.parse_string(f.get_as_text()))
