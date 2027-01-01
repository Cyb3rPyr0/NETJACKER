extends Node
## Holds the state of the current run. Scrap and items are lost when the run ends.

signal scrap_changed(scrap: int)
signal cybernetics_changed
signal keys_changed(keys: int)
signal data_changed

var scrap: int = 0
## Scrap picked up this run, including scrap later spent.
var scrap_earned: int = 0
## Shared RNG for room rewards and item choices. Seed it before a run for repeatable tests.
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
## Cybernetics taken this run. AbilityController reads this list when it is present.
var cybernetics: Array[Resource] = []
## Keys found this run. A cache door spends one.
var keys: int = 0
var chips: Array[Resource] = []
## Chip and body-mod ids taken this run. A replaced body mod stays in this list.
var taken_chips: Dictionary = {}
var kills: int = 0
## Data carried this run. It is kept only when the run ends through a portal home.
var data: int = 0
## Netcoin carried this run, kept the same way as data.
var netcoin: int = 0
## Path of every weapon held this run. None of them drops again.
var held: Dictionary = {}
## Gear already on offer elsewhere on this floor. Filled by the room before it rolls more.
var offered: Dictionary = {}
var stats := preload("res://scripts/autoload/run_stats.gd").new()
var records := preload("res://scripts/autoload/run_records.gd").new()
## Test mode unlocks the armoury, makes currency endless, and saves nothing.
var test_mode := false
## Boss and level picks. Currency stays normal. Nothing is written.
var practice := false


func _ready() -> void:
	rng.randomize()


## Fixes the run seed so reward rolls can be repeated.
func set_run_seed(value: int) -> void:
	rng.seed = value


func add_scrap(amount: int) -> void:
	scrap += amount
	if amount > 0:
		scrap_earned += amount
		stats.add("scrap", amount)
	scrap_changed.emit(scrap)


## Records a cybernetic for this run. Duplicate implants are ignored.
func add_cybernetic(data: Resource) -> void:
	if data == null:
		return
	for owned: Resource in cybernetics:
		if owned == data or (not owned.resource_path.is_empty() and owned.resource_path == data.resource_path):
			return
	cybernetics.append(data)
	if stats.active:
		records.note_mod(data)
	cybernetics_changed.emit()


## Spends scrap if the player can afford it. Returns whether it was spent.
func spend_scrap(amount: int) -> bool:
	if test_mode:
		scrap = maxi(scrap, 9999)
		scrap_changed.emit(scrap)
		return true
	if amount > scrap:
		return false
	scrap -= amount
	stats.add("spent", amount)
	scrap_changed.emit(scrap)
	return true


func add_data(amount: int) -> void:
	data += amount
	data_changed.emit()


## Moves carried data into the permanent store and returns how much.
func bank_data() -> int:
	var kept := data
	data = 0
	if kept > 0:
		records.add_data(kept)
	data_changed.emit()
	return kept


func add_netcoin(amount: int) -> void:
	netcoin += amount
	data_changed.emit()


func bank_netcoin() -> int:
	var kept := netcoin
	netcoin = 0
	if kept > 0:
		records.add_netcoin(kept)
	data_changed.emit()
	return kept


func note_held(weapon: Resource) -> void:
	if weapon != null and stats.active:
		held[weapon.resource_path] = true


## Whether this gear was equipped at any point in the run.
func was_equipped(item: Resource) -> bool:
	if item == null:
		return false
	if item is WeaponData:
		return held.has(item.resource_path)
	if item is ChipData:
		return taken_chips.has((item as ChipData).id) or has_chip((item as ChipData).id)
	for owned: Resource in cybernetics:
		if owned == item or (owned != null and owned.resource_path == item.resource_path):
			return true
	return false


func add_key() -> void:
	keys += 1
	keys_changed.emit(keys)


func spend_key() -> bool:
	if keys <= 0:
		return false
	keys -= 1
	keys_changed.emit(keys)
	return true


func add_chip(data: Resource) -> void:
	if data == null:
		return
	for owned: Resource in chips:
		if owned == data or (not owned.resource_path.is_empty() and owned.resource_path == data.resource_path):
			return
	# One body mod per robot slot. A new part replaces the one already fitted.
	var slot: String = str(data.get("part_slot"))
	if slot != "" and slot != "<null>":
		for owned: Resource in chips.duplicate():
			if owned != null and str(owned.get("part_slot")) == slot:
				drop_chip(owned)
	chips.append(data)
	var id := str(data.get("id"))
	if id != "":
		taken_chips[id] = true
	if stats.active:
		records.note_mod(data)
	cybernetics_changed.emit()


## Drops a chip that a body slot has replaced. The part no longer counts as owned.
func drop_chip(data: Resource) -> void:
	if data == null:
		return
	for i in chips.size():
		var owned: Resource = chips[i]
		if owned == data or (owned != null and not owned.resource_path.is_empty() and owned.resource_path == data.resource_path):
			chips.remove_at(i)
			cybernetics_changed.emit()
			return


func has_chip(id: String) -> bool:
	for owned: Resource in chips:
		if owned != null and str(owned.get("id")) == id:
			return true
	return false


func begin_practice() -> void:
	end_test()
	practice = true


## Drops a boss or level pick and puts the saved progress back.
func end_practice() -> void:
	if not practice:
		return
	practice = false
	records.reload()
	stats.reload()


func begin_test() -> void:
	practice = false
	test_mode = true
	records.data = 9999
	records.netcoin = 9999
	scrap = 9999
	data = 9999
	netcoin = 9999

## Drops test mode and puts the saved progress back.
func end_test() -> void:
	if not test_mode:
		return
	test_mode = false
	records.reload()
	stats.reload()

## Clears everything for a fresh run.
func reset() -> void:
	stats.finish()
	records.drop_finds()
	scrap = 9999 if test_mode else 0
	scrap_earned = 0
	keys = 0
	cybernetics.clear()
	chips.clear()
	taken_chips.clear()
	kills = 0
	data = 9999 if test_mode else 0
	netcoin = 9999 if test_mode else 0
	held.clear()
	offered.clear()
	data_changed.emit()
	scrap_changed.emit(scrap)
	keys_changed.emit(keys)
	cybernetics_changed.emit()
