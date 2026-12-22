class_name DropTable
extends Resource
## Weighted loot table. Rolls zero or one drop.

## Chance (0 to 1) that anything drops at all.
@export_range(0.0, 1.0) var drop_chance: float = 0.5
@export var entries: Array[DropEntry] = []

const SCATTER_RADIUS: float = 12.0


## Returns zero or one `{ "scene": PackedScene, "amount": int }`.
## Pass a seeded RandomNumberGenerator for reproducible results.
func roll(rng: RandomNumberGenerator = null) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()

	var total_weight: float = 0.0
	for entry: DropEntry in entries:
		if entry != null and entry.pickup_scene != null and entry.weight > 0.0:
			total_weight += entry.weight
	if total_weight <= 0.0 or rng.randf() >= drop_chance:
		return result

	var pick: float = rng.randf() * total_weight
	for entry: DropEntry in entries:
		if entry == null or entry.pickup_scene == null or entry.weight <= 0.0:
			continue
		pick -= entry.weight
		if pick < 0.0:
			var low: int = mini(entry.min_amount, entry.max_amount)
			var high: int = maxi(entry.min_amount, entry.max_amount)
			result.append({"scene": entry.pickup_scene, "amount": rng.randi_range(low, high)})
			return result
	return result


## Rolls and adds the resulting pickups to `parent` near `position` (global).
## Safe to call from physics callbacks: nodes are added at the end of the frame.
func spawn(parent: Node, position: Vector2, rng: RandomNumberGenerator = null) -> void:
	if parent == null:
		return
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	for drop: Dictionary in roll(rng):
		var pickup: Node = (drop["scene"] as PackedScene).instantiate()
		if "amount" in pickup:
			pickup.set("amount", drop["amount"])
		var scatter: Vector2 = Vector2.from_angle(rng.randf() * TAU) * rng.randf() * SCATTER_RADIUS
		var pickup_pos: Vector2 = position + scatter
		if pickup is Node2D:
			var parent_2d: Node2D = parent as Node2D
			(pickup as Node2D).position = parent_2d.to_local(pickup_pos) if parent_2d != null else pickup_pos
		parent.add_child.call_deferred(pickup)
