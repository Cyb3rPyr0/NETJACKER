class_name FloorGenerator
extends RefCounted
## Builds a random Floor 1 layout on a grid. The first room is combat, the shop sits
## on the only path into the boss, and the reward room is a dead-end side trip.

const FloorLayoutScript = preload("res://scripts/data/floor_layout.gd")
const DIRECTIONS: Array[Vector2i] = [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]
const MIN_ROOMS: int = 6
const MAX_ROOMS: int = 9
const MAX_ATTEMPTS: int = 40
const STRAIGHT_SHAPES: Array[String] = ["wide", "small", "l", "t", "block", "plus", "u", "hall", "alcove", "twin", "notch"]
const SLANTED_SHAPES: Array[String] = ["cut", "octagon", "wedge", "funnel", "slant", "chevron", "hourglass", "zigzag", "star", "bend", "barge"]
const START_SHAPES: Array[String] = ["wide", "small", "octagon"]
## Straight shapes with room for three or four doors. Every slanted shape has it.
const BUSY_SHAPES: Array[String] = ["wide", "small", "t", "plus", "alcove", "notch"]
## These rooms always use the shape made for them.
const OWN_SHAPE: Array[String] = ["shop", "item", "boss", "cache", "challenge", "malware"]
## Rooms a challenge room may branch off, and how often each is favoured. Never the boss or a locked room.
const CHALLENGE_HOSTS: Dictionary = {"combat": 2, "miniboss": 2, "item": 6, "shop": 4}
## Chance that a spare dead end is locked.
const LOCKED_CHANCE: float = 0.6


## Returns a generated FloorLayout. Uses `rng` so a seeded run rebuilds the same floor.
static func generate(rng: RandomNumberGenerator, first_floor: bool = true) -> Resource:
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	for _attempt: int in MAX_ATTEMPTS:
		var layout: Resource = _try_generate(rng, first_floor)
		if layout != null:
			return layout
	return _fallback(rng)


static func _try_generate(rng: RandomNumberGenerator, first_floor: bool) -> Resource:
	var target: int = rng.randi_range(MIN_ROOMS, MAX_ROOMS)
	var start: Vector2i = Vector2i.ZERO
	var cells: Array[Vector2i] = [start]
	var occupied: Dictionary = {start: true}

	while cells.size() < target:
		var from_cell: Vector2i = cells[rng.randi_range(0, cells.size() - 1)]
		var direction: Vector2i = DIRECTIONS[rng.randi_range(0, DIRECTIONS.size() - 1)]
		var next: Vector2i = from_cell + direction
		# The south side of the first room is the way in from the lounge.
		if occupied.has(next) or next == start + Vector2i.DOWN:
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
	var kinds: Array[String] = []
	var seeds: Array[int] = []
	var shapes: Array[String] = []
	for cell: Vector2i in cells:
		layout_cells.append(cell)
		seeds.append(rng.randi())
		if cell == boss:
			kinds.append("boss")
			shapes.append("wide")
		elif cell == shop:
			kinds.append("shop")
			shapes.append("wide")
		elif cell == reward:
			kinds.append("item")
			shapes.append("wide")
		else:
			kinds.append("combat")
			shapes.append(_pick_shape(rng, cell == start, _open_dirs(cell, occupied), shapes))
	layout.set("cells", layout_cells)
	layout.set("start_cell", start)
	layout.set("room_kinds", kinds)
	layout.set("room_seeds", seeds)
	layout.set("room_shapes", shapes)
	_assign_specials(rng, layout, start, occupied, first_floor)
	_give_own_shapes(layout)
	return layout


## Turns spare combat rooms into locked rooms (kind "cache"), a miniboss or a cursed room, then adds the challenge room.
## The only shop is the one in front of the boss.
## At least one ordinary fight stays when the floor has room for it.
static func _assign_specials(rng: RandomNumberGenerator, layout: Resource, start: Vector2i, occupied: Dictionary, first_floor: bool = true) -> void:
	var cells: Array = layout.get("cells")
	var kinds: Array = layout.get("room_kinds")
	var combat: Array[int] = []
	for i in range(cells.size()):
		if str(kinds[i]) == "combat" and cells[i] != start:
			combat.append(i)
	var dead: Array[int] = []
	for index in combat:
		if _degree(cells[index], occupied) == 1:
			dead.append(index)
	for locked in dead.duplicate():
		if combat.size() >= 2 and rng.randf() < LOCKED_CHANCE:
			kinds[locked] = "cache"
			combat.erase(locked)
			dead.erase(locked)
	var mini_pool: Array[int] = combat.duplicate()
	if first_floor:
		mini_pool = mini_pool.filter(func(index: int) -> bool: return _steps(start, cells[index], occupied) > 3)
	if combat.size() >= 2 and not mini_pool.is_empty():
		var mini_at: int = mini_pool[rng.randi_range(0, mini_pool.size() - 1)]
		kinds[mini_at] = "miniboss"
		combat.erase(mini_at)
		dead.erase(mini_at)
	if combat.size() >= 2 and rng.randf() < 0.45:
		_assign_side(rng, layout, "malware", combat, dead, occupied, start)
	layout.set("room_kinds", kinds)
	_assign_challenge(rng, layout, start, occupied)


## Every floor gets one challenge room in a new dead end, so it never lies on the way anywhere.
static func _assign_challenge(rng: RandomNumberGenerator, layout: Resource, start: Vector2i, occupied: Dictionary) -> void:
	var cells: Array = layout.get("cells")
	var kinds: Array = layout.get("room_kinds")
	var spots: Array[Vector2i] = []
	for i in cells.size():
		var weight: int = CHALLENGE_HOSTS.get(str(kinds[i]), 0)
		if weight == 0:
			continue
		for direction: Vector2i in DIRECTIONS:
			var next: Vector2i = cells[i] + direction
			if not occupied.has(next) and next != start + Vector2i.DOWN and _degree(next, occupied) == 1:
				for n in weight:
					spots.append(next)
	if not spots.is_empty():
		_branch(rng, layout, "challenge", spots[rng.randi_range(0, spots.size() - 1)], occupied, start)


## Optional rooms only ever sit in a dead end, so nobody has to cross one. With none free, a new one branches off.
static func _assign_side(rng: RandomNumberGenerator, layout: Resource, kind: String, combat: Array[int], dead: Array[int], occupied: Dictionary, start: Vector2i) -> void:
	var cells: Array = layout.get("cells")
	var kinds: Array = layout.get("room_kinds")
	if not dead.is_empty():
		var at: int = dead[rng.randi_range(0, dead.size() - 1)]
		kinds[at] = kind
		combat.erase(at)
		dead.erase(at)
		return
	var spots: Array[Vector2i] = []
	for i in cells.size():
		if str(kinds[i]) != "combat" and str(kinds[i]) != "miniboss":
			continue
		for direction: Vector2i in DIRECTIONS:
			var next: Vector2i = cells[i] + direction
			if not occupied.has(next) and next != start + Vector2i.DOWN and _degree(next, occupied) == 1:
				spots.append(next)
	if spots.is_empty():
		return
	_branch(rng, layout, kind, spots[rng.randi_range(0, spots.size() - 1)], occupied, start)


static func _branch(rng: RandomNumberGenerator, layout: Resource, kind: String, cell: Vector2i, occupied: Dictionary, start: Vector2i) -> void:
	var cells: Array = layout.get("cells")
	var kinds: Array = layout.get("room_kinds")
	var host: Vector2i = _neighbors(cell, occupied)[0]
	occupied[cell] = true
	var seeds: Array = layout.get("room_seeds")
	var shapes: Array[String] = []
	shapes.assign(layout.get("room_shapes"))
	var host_at: int = cells.find(host)
	var open: Array[Vector2i] = _open_dirs(host, occupied)
	if host != start and open.size() >= 3 and STRAIGHT_SHAPES.has(shapes[host_at]) and not BUSY_SHAPES.has(shapes[host_at]):
		shapes[host_at] = _pick_shape(rng, false, open, shapes)
	shapes.append(_pick_shape(rng, false, _open_dirs(cell, occupied), shapes))
	cells.append(cell)
	kinds.append(kind)
	seeds.append(rng.randi())
	layout.set("cells", cells)
	layout.set("room_kinds", kinds)
	layout.set("room_seeds", seeds)
	layout.set("room_shapes", shapes)


static func _fallback(rng: RandomNumberGenerator) -> Resource:
	# A short straight floor that still satisfies shop-before-boss and a reward side trip.
	var cells: Array[Vector2i] = [
		Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, -1), Vector2i(2, 0), Vector2i(3, 0), Vector2i(4, 0), Vector2i(2, 1)
	]
	var kinds: Array[String] = ["combat", "combat", "item", "combat", "shop", "boss", "challenge"]
	var shapes: Array[String] = ["wide", "l", "wide", "t", "wide", "wide", "wide"]
	var seeds: Array[int] = []
	for i: int in cells.size():
		seeds.append(rng.randi())
	var layout: Resource = FloorLayoutScript.new()
	layout.set("cells", cells)
	layout.set("start_cell", Vector2i(0, 0))
	layout.set("room_kinds", kinds)
	layout.set("room_seeds", seeds)
	layout.set("room_shapes", shapes)
	_give_own_shapes(layout)
	return layout


static func _give_own_shapes(layout: Resource) -> void:
	var kinds: Array = layout.get("room_kinds")
	var shapes: Array = layout.get("room_shapes")
	for i: int in kinds.size():
		if str(kinds[i]) in OWN_SHAPE:
			shapes[i] = str(kinds[i])
	layout.set("room_shapes", shapes)


## Half of the fights get slanted walls. A shape is not repeated on a floor while others are left.
static func _pick_shape(rng: RandomNumberGenerator, is_start: bool, open: Array[Vector2i], used: Array[String]) -> String:
	var options: Array[String] = START_SHAPES
	if not is_start:
		options = SLANTED_SHAPES
		if rng.randf() < 0.5:
			options = BUSY_SHAPES if open.size() >= 3 else STRAIGHT_SHAPES
	var fresh: Array[String] = options.filter(func(shape: String) -> bool: return not used.has(shape))
	if fresh.is_empty():
		fresh = options
	return fresh[rng.randi_range(0, fresh.size() - 1)]


## Door steps from `start` to `goal`. -1 when there is no path.
static func _steps(start: Vector2i, goal: Vector2i, occupied: Dictionary) -> int:
	var seen: Dictionary = {start: 0}
	var queue: Array[Vector2i] = [start]
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_front()
		if cell == goal:
			return int(seen[cell])
		for next: Vector2i in _neighbors(cell, occupied):
			if seen.has(next):
				continue
			seen[next] = int(seen[cell]) + 1
			queue.append(next)
	return -1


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
