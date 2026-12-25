extends Node
## Holds the state of the current run. Scrap and items are lost when the run ends.

signal scrap_changed(scrap: int)
signal cybernetics_changed

var scrap: int = 0
## Scrap picked up this run, including scrap later spent.
var scrap_earned: int = 0
## Shared RNG for room rewards and item choices. Seed it before a run for repeatable tests.
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
## Cybernetics taken this run. AbilityController reads this list when it is present.
var cybernetics: Array[Resource] = []


func _ready() -> void:
	rng.randomize()


## Fixes the run seed so reward rolls can be repeated.
func set_run_seed(value: int) -> void:
	rng.seed = value


func add_scrap(amount: int) -> void:
	scrap += amount
	if amount > 0:
		scrap_earned += amount
	scrap_changed.emit(scrap)


## Records a cybernetic for this run. Duplicate implants are ignored.
func add_cybernetic(data: Resource) -> void:
	if data == null:
		return
	for owned: Resource in cybernetics:
		if owned == data or (not owned.resource_path.is_empty() and owned.resource_path == data.resource_path):
			return
	cybernetics.append(data)
	cybernetics_changed.emit()


## Spends scrap if the player can afford it. Returns whether it was spent.
func spend_scrap(amount: int) -> bool:
	if amount > scrap:
		return false
	scrap -= amount
	scrap_changed.emit(scrap)
	return true


## Clears everything for a fresh run.
func reset() -> void:
	scrap = 0
	scrap_earned = 0
	cybernetics.clear()
	scrap_changed.emit(scrap)
	cybernetics_changed.emit()
