extends RefCounted
## Counts what happens in a run and keeps lifetime totals between sessions. Only a record: it unlocks nothing.
## A run joins the totals when it ends in a win or a death.

const PATH := "user://stats.cfg"
const COUNTS: Array[String] = [
	"runs", "wins", "deaths", "extracts", "data", "netcoin", "time", "kills", "elites", "bosses", "rooms", "visited", "clean",
	"scrap", "spent", "weapons", "cybernetics", "body_mods", "props", "shots", "dodges", "pulses", "damage",
]
const RECORDS: Array[String] = ["best_kills", "best_rooms", "best_scrap", "fastest_win"]

var run: Dictionary = {}
var total: Dictionary = {}
var floor_name := ""
var active := false

func _init() -> void:
	reload()

func reload() -> void:
	run.clear()
	total.clear()
	active = false
	var cfg := ConfigFile.new()
	cfg.load(PATH)
	for key in COUNTS + RECORDS:
		total[key] = maxf(float(cfg.get_value("stats", key, 0.0)), 0.0)

func begin(where: String) -> void:
	run.clear()
	floor_name = where
	active = true
	add("runs")

func add(key: String, amount: float = 1.0) -> void:
	if not active:
		return
	run[key] = float(run.get(key, 0.0)) + amount

func now(key: String) -> float:
	return float(run.get(key, 0.0))

## Lifetime total, counting the run in progress.
func ever(key: String) -> float:
	var kept := float(total.get(key, 0.0))
	if not active:
		return kept
	if key.begins_with("best_"):
		return maxf(kept, now(key.trim_prefix("best_")))
	return kept + now(key)

## `outcome` is "wins", "deaths", "extracts", or empty for a run given up, which leaves no trace.
func finish(outcome: String = "") -> void:
	if not active:
		return
	if outcome == "":
		active = false
		return
	add(outcome)
	for key in ["kills", "rooms", "scrap"]:
		total["best_" + key] = ever("best_" + key)
	if outcome == "wins" and (ever("fastest_win") <= 0.0 or now("time") < ever("fastest_win")):
		total["fastest_win"] = now("time")
	for key in run:
		total[key] = float(total.get(key, 0.0)) + float(run[key])
	active = false
	save()

func save() -> void:
	if Run.test_mode or Run.practice:
		return
	var cfg := ConfigFile.new()
	for key in total:
		cfg.set_value("stats", key, total[key])
	cfg.save(PATH)

static func clock(seconds: float) -> String:
	var s := int(seconds)
	if s >= 3600:
		return "%d:%02d:%02d" % [s / 3600, (s / 60) % 60, s % 60]
	return "%d:%02d" % [s / 60, s % 60]
