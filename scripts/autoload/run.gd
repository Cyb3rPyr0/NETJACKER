extends Node
## Holds the state of the current run. Scrap and items are lost when the run ends.

signal scrap_changed(scrap: int)
signal cybernetics_changed
signal keys_changed(keys: int)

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
var kills: int = 0
var stats := preload("res://scripts/autoload/run_stats.gd").new()
var records := preload("res://scripts/autoload/run_records.gd").new()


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
	if amount > scrap:
		return false
	scrap -= amount
	stats.add("spent", amount)
	scrap_changed.emit(scrap)
	return true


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
	chips.append(data)
	if stats.active:
		records.note_mod(data)
	cybernetics_changed.emit()


func has_chip(id: String) -> bool:
	for owned: Resource in chips:
		if owned != null and str(owned.get("id")) == id:
			return true
	return false


## Clears everything for a fresh run.
func reset() -> void:
	stats.finish()
	records.drop_finds()
	scrap = 0
	scrap_earned = 0
	keys = 0
	cybernetics.clear()
	chips.clear()
	kills = 0
	scrap_changed.emit(scrap)
	keys_changed.emit(keys)
	cybernetics_changed.emit()
