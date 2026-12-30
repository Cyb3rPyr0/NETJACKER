class_name DropTable
extends Resource
## Weighted loot table. Rolls zero or one drop.

## Chance (0 to 1) that anything drops at all.
@export_range(0.0, 1.0) var drop_chance: float = 0.5
@export var entries: Array[DropEntry] = []

## Returns zero or one `{ "kind": String, "amount": int }`.
## Pass a seeded RandomNumberGenerator for reproducible results.
func roll(rng: RandomNumberGenerator = null) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()

	var total_weight: float = 0.0
	for entry: DropEntry in entries:
		if entry != null and entry.kind != "" and entry.weight > 0.0:
			total_weight += entry.weight
	if total_weight <= 0.0 or rng.randf() >= drop_chance:
		return result

	var pick: float = rng.randf() * total_weight
	for entry: DropEntry in entries:
		if entry == null or entry.kind == "" or entry.weight <= 0.0:
			continue
		pick -= entry.weight
		if pick < 0.0:
			var low: int = mini(entry.min_amount, entry.max_amount)
			var high: int = maxi(entry.min_amount, entry.max_amount)
			result.append({"kind": entry.kind, "amount": rng.randi_range(low, high)})
			return result
	return result
