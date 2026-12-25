class_name FloorGenerator
extends RefCounted
## Builds a random Floor 1 layout on a grid. The first room is combat, the shop sits
## on the only path into the boss, and the reward room is a dead-end side trip.

const FloorLayoutScript = preload("res://scripts/data/floor_layout.gd")
const COMBAT_SCENE: PackedScene = preload("res://scenes/rooms/scrapyard_room.tscn")
const SHOP_SCENE: PackedScene = preload("res://scenes/rooms/scrapyard_shop.tscn")
const ITEM_SCENE: PackedScene = preload("res://scenes/rooms/scrapyard_item.tscn")
const BOSS_SCENE: PackedScene = preload("res://scenes/rooms/scrapyard_boss.tscn")

const DIRECTIONS: Array[Vector2i] = [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]
const MIN_ROOMS: int = 6
const MAX_ROOMS: int = 9
const MAX_ATTEMPTS: int = 40


## Returns a generated FloorLayout. Uses `rng` so a seeded run rebuilds the same floor.
static func generate(rng: RandomNumberGenerator) -> Resource:
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	for _attempt: int in MAX_ATTEMPTS:
		var layout: Resource = _try_generate(rng)
		if layout != null:
			return layout
	return _fallback(rng)


static func _try_generate(rng: RandomNumberGenerator) -> Resource:
	var target: int = rng.randi_range(MIN_ROOMS, MAX_ROOMS)
	var start: Vector2i = Vector2i.ZERO
	var cells: Array[Vector2i] = [start]
	var occupied: Dictionary = {start: true}

	while cells.size() < target:
		var from_cell: Vector2i = cells[rng.randi_range(0, cells.size() - 1)]
		var direction: Vector2i = DIRECTIONS[rng.randi_range(0, DIRECTIONS.size() - 1)]
		var next: Vector2i = from_cell + direction
		if occupied.has(next):
			continue
		occupied[next] = true
		cells.append(next)

	var dead_ends: Array[Vector2i] = []
	for cell: Vector2i in cells:
		if cell == start:
			continue
		if _degree(cell, occupied) == 1:
			dead_ends.append(cell)
	if dead_ends.size() < 2:
		return null

	var boss: Vector2i = _farthest(start, dead_ends)
	var boss_links: Array[Vector2i] = _neighbors(boss, occupied)
	if boss_links.size() != 1:
		return null
	var shop: Vector2i = boss_links[0]
	if shop == start:
		return null

	var reward_choices: Array[Vector2i] = []
	for cell: Vector2i in dead_ends:
		if cell != boss and cell != shop:
			reward_choices.append(cell)
	if reward_choices.is_empty():
		return null
	var reward: Vector2i = reward_choices[rng.randi_range(0, reward_choices.size() - 1)]

	if not _all_reachable(start, occupied):
		return null
	if not _shop_guards_boss(start, shop, boss, occupied):
		return null

	var layout: Resource = FloorLayoutScript.new()
	var layout_cells: Array[Vector2i] = []
	var layout_rooms: Array[PackedScene] = []
	var kinds: Array[String] = []
	var seeds: Array[int] = []
	var shapes: Array[String] = []
	for cell: Vector2i in cells:
		layout_cells.append(cell)
		seeds.append(rng.randi())
		if cell == boss:
			layout_rooms.append(BOSS_SCENE)
			kinds.append("boss")
			shapes.append("wide")
		elif cell == shop:
			layout_rooms.append(SHOP_SCENE)
			kinds.append("shop")
			shapes.append("wide")
		elif cell == reward:
			layout_rooms.append(ITEM_SCENE)
			kinds.append("item")
			shapes.append("wide")
		else:
			layout_rooms.append(COMBAT_SCENE)
			kinds.append("combat")
			shapes.append(_pick_shape(rng, cell == start, _open_dirs(cell, occupied)))
	layout.set("cells", layout_cells)
	layout.set("rooms", layout_rooms)
	layout.set("start_cell", start)
	layout.set("room_kinds", kinds)
	layout.set("room_seeds", seeds)
	layout.set("room_shapes", shapes)
	_assign_specials(rng, layout, start, occupied)
	return layout


## Turns spare combat rooms into a random shop, a challenge, a cache, or a miniboss.
## At least one ordinary fight stays when the floor has room for it.
static func _assign_specials(rng: RandomNumberGenerator, layout: Resource, start: Vector2i, occupied: Dictionary) -> void:
	var cells: Array = layout.get("cells")
	var kinds: Array = layout.get("room_kinds")
	var combat: Array[int] = []
	for i in range(cells.size()):
		if str(kinds[i]) == "combat" and cells[i] != start:
			combat.append(i)
	if combat.size() >= 2 and rng.randf() < 0.5:
		var shop_at: int = combat[rng.randi_range(0, combat.size() - 1)]
		kinds[shop_at] = "shop"
		combat.erase(shop_at)
	var dead: Array[int] = []
	for index in combat:
		if _degree(cells[index], occupied) == 1:
			dead.append(index)
	if not dead.is_empty() and combat.size() >= 2:
		var cache_at: int = dead[rng.randi_range(0, dead.size() - 1)]
		kinds[cache_at] = "cache"
		combat.erase(cache_at)
		dead.erase(cache_at)
	if combat.size() >= 2 and rng.randf() < 0.55:
		var challenge_at: int = combat[rng.randi_range(0, combat.size() - 1)]
		if not dead.is_empty():
			challenge_at = dead[rng.randi_range(0, dead.size() - 1)]
		kinds[challenge_at] = "challenge"
		combat.erase(challenge_at)
		dead.erase(challenge_at)
	if combat.size() >= 2:
		var mini_at: int = combat[rng.randi_range(0, combat.size() - 1)]
		kinds[mini_at] = "miniboss"
		combat.erase(mini_at)
	if combat.size() >= 2 and rng.randf() < 0.45:
		dead.clear()
		for index in combat:
			if _degree(cells[index], occupied) == 1:
				dead.append(index)
		var curse_at: int = combat[rng.randi_range(0, combat.size() - 1)]
		if not dead.is_empty():
			curse_at = dead[rng.randi_range(0, dead.size() - 1)]
		kinds[curse_at] = "curse"
	if not kinds.has("cache"):
		var fights: int = 0
		for kind in kinds:
			if str(kind) in ["combat", "challenge", "miniboss"]:
				fights += 1
		if fights >= 2:
			for i in range(cells.size()):
				if str(kinds[i]) == "combat" and cells[i] != start and _degree(cells[i], occupied) == 1:
					kinds[i] = "cache"
					break
	layout.set("room_kinds", kinds)


static func _fallback(rng: RandomNumberGenerator) -> Resource:
	# A short straight floor that still satisfies shop-before-boss and a reward side trip.
	var cells: Array[Vector2i] = [
		Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, -1), Vector2i(2, 0), Vector2i(3, 0), Vector2i(4, 0)
	]
	var kinds: Array[String] = ["combat", "combat", "item", "combat", "shop", "boss"]
	var scenes: Array[PackedScene] = [
		COMBAT_SCENE, COMBAT_SCENE, ITEM_SCENE, COMBAT_SCENE, SHOP_SCENE, BOSS_SCENE
	]
	var shapes: Array[String] = ["wide", "l", "wide", "t", "wide", "wide"]
	var seeds: Array[int] = []
	for i: int in cells.size():
		seeds.append(rng.randi())
	var layout: Resource = FloorLayoutScript.new()
	layout.set("cells", cells)
	layout.set("rooms", scenes)
	layout.set("start_cell", Vector2i(0, 0))
	layout.set("room_kinds", kinds)
	layout.set("room_seeds", seeds)
	layout.set("room_shapes", shapes)
	return layout


static func _pick_shape(rng: RandomNumberGenerator, is_start: bool, open: Array[Vector2i]) -> String:
	if is_start:
		return "wide" if rng.randf() < 0.55 else "small"
	var options: Array[String] = ["wide", "small", "l", "t", "cut", "block", "plus", "u", "hall", "alcove", "twin", "notch"]
	if open.size() >= 3:
		options = ["wide", "small", "t", "cut", "plus", "alcove", "notch"]
	return options[rng.randi_range(0, options.size() - 1)]


static func _degree(cell: Vector2i, occupied: Dictionary) -> int:
	return _neighbors(cell, occupied).size()


static func _neighbors(cell: Vector2i, occupied: Dictionary) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	for direction: Vector2i in DIRECTIONS:
		var next: Vector2i = cell + direction
		if occupied.has(next):
			found.append(next)
	return found


static func _open_dirs(cell: Vector2i, occupied: Dictionary) -> Array[Vector2i]:
	var open: Array[Vector2i] = []
	for direction: Vector2i in DIRECTIONS:
		if occupied.has(cell + direction):
			open.append(direction)
	return open


static func _farthest(start: Vector2i, cells: Array[Vector2i]) -> Vector2i:
	var best: Vector2i = cells[0]
	var best_dist: int = -1
	for cell: Vector2i in cells:
		var dist: int = absi(cell.x - start.x) + absi(cell.y - start.y)
		if dist > best_dist:
			best = cell
			best_dist = dist
	return best


static func _all_reachable(start: Vector2i, occupied: Dictionary) -> bool:
	var seen: Dictionary = {start: true}
	var queue: Array[Vector2i] = [start]
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_front()
		for next: Vector2i in _neighbors(cell, occupied):
			if seen.has(next):
				continue
			seen[next] = true
			queue.append(next)
	return seen.size() == occupied.size()


## True when every path from the start to the boss goes through the shop.
static func _shop_guards_boss(start: Vector2i, shop: Vector2i, boss: Vector2i, occupied: Dictionary) -> bool:
	var seen: Dictionary = {start: true}
	var queue: Array[Vector2i] = [start]
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_front()
		if cell == boss:
			return false
		if cell == shop:
			continue
		for next: Vector2i in _neighbors(cell, occupied):
			if seen.has(next):
				continue
			seen[next] = true
			queue.append(next)
	return true
