extends RefCounted
## Counts what happens in a run and keeps lifetime totals between sessions. Only a record: it unlocks nothing.

const PATH := "user://stats.cfg"
const COUNTS: Array[String] = [
	"runs", "wins", "deaths", "time", "kills", "elites", "bosses", "rooms", "visited", "clean",
	"scrap", "spent", "weapons", "cybernetics", "props", "shots", "dodges", "pulses", "damage",
]
const RECORDS: Array[String] = ["best_kills", "best_rooms", "best_scrap", "fastest_win"]

var run: Dictionary = {}
var total: Dictionary = {}
var floor_name := ""
var active := false

func _init() -> void:
	var cfg := ConfigFile.new()
	cfg.load(PATH)
	for key in COUNTS + RECORDS:
		total[key] = maxf(float(cfg.get_value("stats", key, 0.0)), 0.0)

func begin(where: String) -> void:
	run.clear()
	floor_name = where
	active = true
	add("runs")
	save()

func add(key: String, amount: float = 1.0) -> void:
	if not active:
		return
	run[key] = float(run.get(key, 0.0)) + amount
	total[key] = float(total.get(key, 0.0)) + amount

func now(key: String) -> float:
	return float(run.get(key, 0.0))

func ever(key: String) -> float:
	return float(total.get(key, 0.0))

## `outcome` is "wins", "deaths", or empty for a run given up.
func finish(outcome: String = "") -> void:
	if not active:
		return
	if outcome != "":
		add(outcome)
	if outcome == "wins" and (ever("fastest_win") <= 0.0 or now("time") < ever("fastest_win")):
		total["fastest_win"] = now("time")
	save()
	active = false

func save() -> void:
	if not active:
		return
	for key in ["kills", "rooms", "scrap"]:
		total["best_" + key] = maxf(ever("best_" + key), now(key))
	var cfg := ConfigFile.new()
	for key in total:
		cfg.set_value("stats", key, total[key])
	cfg.save(PATH)

static func clock(seconds: float) -> String:
	var s := int(seconds)
	if s >= 3600:
		return "%d:%02d:%02d" % [s / 3600, (s / 60) % 60, s % 60]
	return "%d:%02d" % [s / 60, s % 60]
