extends RefCounted
## Finished runs kept between sessions: the latest few, the ones the player saved and the ones on show.
## Also keeps the gear the armoury lets the player try on.

signal changed

const PATH := "user://records.cfg"
const RECENT := 10
const SAVED := 10
const SHOWN := 5
const PISTOL := "res://data/weapons/pistol.tres"
## What the weapons bench sells, and its price in netcoin.
const BENCH: Dictionary = {
	"res://data/weapons/mac10.tres": 30,
	"res://data/weapons/katana.tres": 40,
	"res://data/weapons/ak47.tres": 50,
}
## Basic body mods the assembly table sells, two per slot, and their price in data.
const MODS: Dictionary = {
	"res://data/parts/hard_hat.tres": 20,
	"res://data/parts/relay_mast.tres": 20,
	"res://data/parts/marksman_head.tres": 20,
	"res://data/parts/broker_head.tres": 20,
	"res://data/parts/capacitor_chest.tres": 20,
	"res://data/parts/medic_vest.tres": 20,
	"res://data/parts/brawler_arms.tres": 20,
	"res://data/parts/loader_arms.tres": 20,
	"res://data/parts/nimble_hands.tres": 20,
	"res://data/parts/salvager_claws.tres": 20,
	"res://data/parts/runner_legs.tres": 20,
	"res://data/parts/spring_legs.tres": 20,
	"res://data/parts/glide_skates.tres": 20,
	"res://data/parts/shock_boots.tres": 20,
}
## Data a boss drops, and the extra for each floor behind it.
const BOSS_DATA := 10
const BOSS_DATA_STEP := 5
## Netcoin a cleared challenge room pays, and the extra for each floor behind it.
const CHALLENGE_COIN := 15
const CHALLENGE_COIN_STEP := 5
const MONTHS: Array[String] = ["JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"]

## Run number -> record.
var runs: Dictionary = {}
## Run numbers, newest first.
var recent: Array[int] = []
var saved: Array[int] = []
## One run number per showcase pad, or 0.
var shown: Array[int] = []
var _next := 1
## Armoury catalog: weapon path -> kills, and every mod path ever installed.
var kills: Dictionary = {}
var mods: Array[String] = []
## Found during the run in progress. Kept only if the run is finished.
var _run_kills: Dictionary = {}
var _run_mods: Array[String] = []
## Permanent currencies: data buys body mods and netcoin buys weapons.
var data := 0
var netcoin := 0
## Set once the player has been told what each currency is.
var met_data := false
var met_netcoin := false
## Set once the tutorial has been played or skipped.
var tutorial_done := false
## Weapons bought and the one each run starts with.
var bought: Array[String] = []
var loadout := PISTOL
## Body mods bought at the assembly table, and slot -> the one each run starts with.
var owned_mods: Array[String] = []
var fitted: Dictionary = {}
## Chosen colours: "body" or "weapon" -> {channel: "rrggbb"}.
var paint: Dictionary = {"body": {}, "weapon": {}}

func _init() -> void:
	reload()

## Reads the saved progress again, dropping anything changed in memory.
func reload() -> void:
	runs.clear()
	recent.clear()
	saved.clear()
	shown.resize(SHOWN)
	shown.fill(0)
	kills.clear()
	mods.clear()
	bought.clear()
	owned_mods.clear()
	fitted.clear()
	paint = {"body": {}, "weapon": {}}
	data = 0
	netcoin = 0
	met_data = false
	met_netcoin = false
	tutorial_done = false
	loadout = PISTOL
	_next = 1
	drop_finds()
	var cfg := ConfigFile.new()
	if cfg.load(PATH) != OK:
		return
	var stored = cfg.get_value("records", "runs", {})
	if stored is Dictionary:
		for id in stored:
			if id is int and stored[id] is Dictionary:
				runs[id] = stored[id]
				_next = maxi(_next, id + 1)
	_next = maxi(_next, int(cfg.get_value("records", "next", 1)))
	recent = _known(cfg.get_value("records", "recent", []), RECENT)
	saved = _known(cfg.get_value("records", "saved", []), SAVED)
	var pads = cfg.get_value("records", "shown", [])
	if pads is Array:
		for i in mini(pads.size(), SHOWN):
			if pads[i] is int and runs.has(pads[i]) and not shown.has(pads[i]):
				shown[i] = pads[i]
	var tally = cfg.get_value("armoury", "kills", {})
	if tally is Dictionary:
		for path in tally:
			kills[str(path)] = int(tally[path])
	for path in cfg.get_value("armoury", "mods", []):
		mods.append(str(path))
	data = maxi(int(cfg.get_value("bench", "data", 0)), 0)
	met_data = bool(cfg.get_value("bench", "met_data", false))
	netcoin = maxi(int(cfg.get_value("bench", "netcoin", 0)), 0)
	met_netcoin = bool(cfg.get_value("bench", "met_netcoin", false))
	tutorial_done = bool(cfg.get_value("play", "tutorial_done", false))
	for path in cfg.get_value("bench", "bought", []):
		if BENCH.has(str(path)) and not bought.has(str(path)):
			bought.append(str(path))
	var chosen := str(cfg.get_value("bench", "loadout", PISTOL))
	loadout = chosen if owns(chosen) else PISTOL
	for path in cfg.get_value("assembly", "owned", []):
		if MODS.has(str(path)) and not owned_mods.has(str(path)):
			owned_mods.append(str(path))
	var worn = cfg.get_value("assembly", "fitted", {})
	if worn is Dictionary:
		for slot in worn:
			var path := str(worn[slot])
			if owned_mods.has(path) and item(path) != null and str(item(path).get("part_slot")) == str(slot):
				fitted[str(slot)] = path
	for what: String in paint:
		var picked = cfg.get_value("paint", what, {})
		if picked is Dictionary:
			for channel in picked:
				if Color.html_is_valid(str(picked[channel])):
					paint[what][str(channel)] = str(picked[channel])

func _known(list, most: int) -> Array[int]:
	var out: Array[int] = []
	if list is Array:
		for id in list:
			if id is int and runs.has(id) and not out.has(id) and out.size() < most:
				out.append(id)
	return out

## Logs a finished run and returns it with its number. What the run found joins the catalog.
func add(record: Dictionary) -> Dictionary:
	if Run.practice:
		drop_finds()
		return record
	record = record.duplicate(true)
	var fresh: Array = []
	for path in _run_kills:
		if not kills.has(path) and path != PISTOL:
			fresh.append(path)
		kills[path] = int(kills.get(path, 0)) + int(_run_kills[path])
	for path in _run_mods:
		if not mods.has(path):
			mods.append(path)
			fresh.append(path)
	drop_finds()
	record["unlocked"] = fresh
	record["id"] = _next
	record["when"] = int(Time.get_unix_time_from_system()) + int(Time.get_time_zone_from_system().bias) * 60
	_next += 1
	runs[record.id] = record
	recent.push_front(record.id)
	if recent.size() > RECENT:
		recent.resize(RECENT)
	_store()
	return record

func find(id: int) -> Dictionary:
	return runs.get(id, {})

func latest() -> Dictionary:
	return find(recent[0]) if not recent.is_empty() else {}

func is_saved(id: int) -> bool:
	return saved.has(id)

func full() -> bool:
	return saved.size() >= SAVED

func keep(id: int) -> bool:
	if not runs.has(id) or (full() and not saved.has(id)):
		return false
	if not saved.has(id):
		saved.append(id)
		saved.sort()
		saved.reverse()
		_store()
	return true

## Drops a saved run, and takes it off show.
func forget(id: int) -> void:
	saved.erase(id)
	var pad := shown.find(id)
	if pad >= 0:
		shown[pad] = 0
	_store()

## The pad a run stands on, or -1.
func pad_of(id: int) -> int:
	return shown.find(id) if id > 0 else -1

func free_pad() -> int:
	return shown.find(0)

## Puts a run on a pad. A run on show is saved too, so it is never lost.
func show_on(id: int, pad: int) -> bool:
	if pad < 0 or pad >= SHOWN or not keep(id):
		return false
	var was := shown.find(id)
	if was >= 0:
		shown[was] = 0
	shown[pad] = id
	_store()
	return true

func clear_pad(pad: int) -> void:
	if pad >= 0 and pad < SHOWN and shown[pad] != 0:
		shown[pad] = 0
		_store()

func _store() -> void:
	if Run.test_mode or Run.practice:
		changed.emit()
		return
	for id in runs.keys():
		if not recent.has(id) and not saved.has(id) and not shown.has(id):
			runs.erase(id)
	var cfg := ConfigFile.new()
	cfg.set_value("records", "next", _next)
	cfg.set_value("records", "runs", runs)
	cfg.set_value("records", "recent", Array(recent))
	cfg.set_value("records", "saved", Array(saved))
	cfg.set_value("records", "shown", Array(shown))
	cfg.set_value("armoury", "kills", kills)
	cfg.set_value("armoury", "mods", Array(mods))
	cfg.set_value("bench", "data", data)
	cfg.set_value("bench", "met_data", met_data)
	cfg.set_value("bench", "netcoin", netcoin)
	cfg.set_value("bench", "met_netcoin", met_netcoin)
	cfg.set_value("play", "tutorial_done", tutorial_done)
	cfg.set_value("bench", "bought", Array(bought))
	cfg.set_value("bench", "loadout", loadout)
	cfg.set_value("assembly", "owned", Array(owned_mods))
	cfg.set_value("assembly", "fitted", fitted)
	for what: String in paint:
		cfg.set_value("paint", what, paint[what])
	cfg.save(PATH)
	changed.emit()

# Armoury catalog

func note_kill(data: Resource) -> void:
	if data != null and data.resource_path != "":
		_run_kills[data.resource_path] = int(_run_kills.get(data.resource_path, 0)) + 1

func note_mod(data: Resource) -> void:
	if data != null and data.resource_path != "" and not _run_mods.has(data.resource_path):
		_run_mods.append(data.resource_path)

func drop_finds() -> void:
	_run_kills.clear()
	_run_mods.clear()

func unlocked(data: Resource) -> bool:
	if Run.test_mode:
		return true
	var path := data.resource_path
	return path == PISTOL or kills.has(path) or mods.has(path) or owned_mods.has(path)

# Weapons bench

static func boss_data(depth: int) -> int:
	return BOSS_DATA + BOSS_DATA_STEP * maxi(depth, 0)

func add_data(amount: int) -> void:
	data += maxi(amount, 0)
	_store()

func meet_data() -> void:
	met_data = true
	_store()

static func challenge_coin(depth: int) -> int:
	return CHALLENGE_COIN + CHALLENGE_COIN_STEP * maxi(depth, 0)

func add_netcoin(amount: int) -> void:
	netcoin += maxi(amount, 0)
	_store()

func finish_tutorial() -> void:
	if not tutorial_done:
		tutorial_done = true
		_store()

func meet_netcoin() -> void:
	met_netcoin = true
	_store()

func owns(path: String) -> bool:
	return path == PISTOL or bought.has(path)

## Buys a weapon for good and makes it the one runs start with.
func buy(path: String) -> bool:
	if not BENCH.has(path) or owns(path) or (not Run.test_mode and netcoin < int(BENCH[path])):
		return false
	if not Run.test_mode:
		netcoin -= int(BENCH[path])
	bought.append(path)
	loadout = path
	_store()
	return true

func choose(path: String) -> bool:
	if not owns(path):
		return false
	loadout = path
	_store()
	return true

func start_weapon() -> Resource:
	return weapon({"weapon": loadout})

# Assembly table

## Buys a body mod for good and fits it.
func buy_mod(path: String) -> bool:
	if not MODS.has(path) or owned_mods.has(path) or (not Run.test_mode and data < int(MODS[path])):
		return false
	if not Run.test_mode:
		data -= int(MODS[path])
	owned_mods.append(path)
	fitted[str(item(path).get("part_slot"))] = path
	_store()
	return true

## Fits an owned mod, or takes it off when it is already fitted.
func toggle_mod(path: String) -> bool:
	if not owned_mods.has(path):
		return false
	var slot := str(item(path).get("part_slot"))
	if fitted.get(slot, "") == path:
		fitted.erase(slot)
	else:
		fitted[slot] = path
	_store()
	return true

## Goes back to the default part in a slot.
func unfit(slot: String) -> void:
	if fitted.erase(slot):
		_store()

func start_mods() -> Array:
	return fitted.values()

## Sets one colour. An empty `hex` goes back to the default. `keep` false leaves saving for later.
func set_paint(what: String, channel: String, hex: String, keep := true) -> void:
	if hex == "":
		paint[what].erase(channel)
	else:
		paint[what][channel] = hex
	if keep:
		_store()

func clear_paint(what: String) -> void:
	paint[what] = {}
	_store()

func save() -> void:
	_store()

# Reading a record

static func item(path: String) -> Resource:
	if not path.begins_with("res://data/") or not ResourceLoader.exists(path):
		return null
	return load(path)

static func weapon(record: Dictionary) -> Resource:
	var data := item(str(record.get("weapon", PISTOL)))
	return data if data is WeaponData else load(PISTOL)

static func weapon_id(record: Dictionary) -> String:
	return weapon(record).resource_path.get_file().get_basename()

static func items(record: Dictionary, key: String) -> Array[Resource]:
	var out: Array[Resource] = []
	for path in record.get(key, []):
		var data := item(str(path))
		if data != null:
			out.append(data)
	return out

static func paths(list: Array) -> Array:
	var out: Array = []
	for data in list:
		if data != null and (data as Resource).resource_path != "":
			out.append((data as Resource).resource_path)
	return out

static func count(record: Dictionary, key: String) -> float:
	return float((record.get("stats", {}) as Dictionary).get(key, 0.0))

static func won(record: Dictionary) -> bool:
	return bool(record.get("won", false))

static func extracted(record: Dictionary) -> bool:
	return bool(record.get("extracted", false))

static func outcome(record: Dictionary) -> String:
	return "VICTORY" if won(record) else ("EXTRACTED" if extracted(record) else "DEFEATED")

static func floor_text(record: Dictionary) -> String:
	return "FLOOR %d/%d" % [(record.get("floors", []) as Array).size(), int(record.get("floor_count", 9))]

static func last_floor(record: Dictionary) -> String:
	var floors: Array = record.get("floors", [])
	return str(floors[-1]) if not floors.is_empty() else ""

static func date(record: Dictionary) -> String:
	var d := Time.get_datetime_dict_from_unix_time(int(record.get("when", 0)))
	return "%d %s %d  %02d:%02d" % [d.day, MONTHS[d.month - 1], d.year, d.hour, d.minute]
