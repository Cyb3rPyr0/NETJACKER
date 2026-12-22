class_name RoomClearRewards
extends Resource
## Chances for a combat room's first-clear drop: scrap, health, or nothing.
## Weights are relative. A weight of 0 turns that outcome off.

const SCRAP_PICKUP: PackedScene = preload("res://scenes/pickups/scrap_pickup.tscn")
const HALF_HEART_PICKUP: PackedScene = preload("res://scenes/pickups/half_heart_pickup.tscn")
const HEART_PICKUP: PackedScene = preload("res://scenes/pickups/heart_pickup.tscn")

## Chance the room drops nothing.
@export var nothing_weight: float = 4.0
## Chance the room drops scrap.
@export var scrap_weight: float = 4.0
## Chance the room drops a health pickup.
@export var health_weight: float = 2.0
@export var scrap_min: int = 2
@export var scrap_max: int = 4
## When health drops, chance it is a full heart (2 half-hearts) instead of a half heart.
@export_range(0.0, 1.0) var full_heart_chance: float = 0.35


## Rolls one outcome. Returns `{ "kind": "nothing"|"scrap"|"health", "scene": PackedScene, "amount": int }`.
func roll(rng: RandomNumberGenerator = null) -> Dictionary:
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()

	var nothing: float = maxf(nothing_weight, 0.0)
	var scrap: float = maxf(scrap_weight, 0.0)
	var health: float = maxf(health_weight, 0.0)
	var total: float = nothing + scrap + health
	if total <= 0.0:
		return {"kind": "nothing", "scene": null, "amount": 0}

	var pick: float = rng.randf() * total
	if pick < nothing:
		return {"kind": "nothing", "scene": null, "amount": 0}
	pick -= nothing
	if pick < scrap:
		var low: int = mini(scrap_min, scrap_max)
		var high: int = maxi(scrap_min, scrap_max)
		return {"kind": "scrap", "scene": SCRAP_PICKUP, "amount": rng.randi_range(low, high)}

	if rng.randf() < full_heart_chance:
		return {"kind": "health", "scene": HEART_PICKUP, "amount": 2}
	return {"kind": "health", "scene": HALF_HEART_PICKUP, "amount": 1}


## Spawns the rolled pickup on `parent` at a local position. Nothing is added for "nothing".
func spawn(parent: Node, local_position: Vector2, rng: RandomNumberGenerator = null) -> Dictionary:
	var result: Dictionary = roll(rng)
	if parent == null or result.get("scene") == null:
		return result
	var pickup: Node = (result["scene"] as PackedScene).instantiate()
	if "amount" in pickup:
		pickup.set("amount", result["amount"])
	if pickup is Node2D:
		(pickup as Node2D).position = local_position
	parent.add_child.call_deferred(pickup)
	return result
