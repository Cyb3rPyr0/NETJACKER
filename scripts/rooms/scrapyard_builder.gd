class_name ScrapyardBuilder
extends RefCounted
## Builds one scrapyard room from a tile mask: floor, backdrop, walls, lights, cars,
## tire stacks and other scrap. Collision is made from the same mask as the art.

const TILE: int = 64
const COLS: int = 18
const ROWS: int = 11
const ROOM_SIZE: Vector2 = Vector2(1152, 704)
const DOOR_SCENE: PackedScene = preload("res://scenes/rooms/scrapyard_door.tscn")
const PROP_SCENE: PackedScene = preload("res://scenes/world/scrap_prop.tscn")
const TIRE_SCENE: PackedScene = preload("res://scenes/world/tire_stack.tscn")
const CRATE_SCENE: PackedScene = preload("res://scenes/world/scrap_crate.tscn")
const SPIDER: PackedScene = preload("res://scenes/enemies/basic_enemy.tscn")
const DRONE: PackedScene = preload("res://scenes/enemies/shooter_enemy.tscn")
const CHARGER: PackedScene = preload("res://scenes/enemies/charger_enemy.tscn")
const BOSS: PackedScene = preload("res://scenes/enemies/boss_enemy.tscn")

const FLOOR_ATLAS: Texture2D = preload("res://assets/sprites/scrapyard/floor_atlas.png")
const FLOOR_ATLASES: Array[Texture2D] = [
	preload("res://assets/sprites/scrapyard/floor_atlas.png"),
	preload("res://assets/sprites/scrapyard/floor_atlas_alt.png"),
	preload("res://assets/sprites/scrapyard/floor_atlas_grate.png"),
	preload("res://assets/sprites/scrapyard/floor_atlas_cracked.png"),
	preload("res://assets/sprites/scrapyard/floor_atlas_stained.png"),
	preload("res://assets/sprites/scrapyard/floor_atlas_rivets.png"),
]
const OUTER_ATLAS: Texture2D = preload("res://assets/sprites/scrapyard/outer_atlas.png")
const BACKDROP: Texture2D = preload("res://assets/sprites/scrapyard/backdrop_scrap.png")
const WALL_NORTH: Texture2D = preload("res://assets/sprites/scrapyard/wall_north.png")
const WALL_SOUTH: Texture2D = preload("res://assets/sprites/scrapyard/wall_south.png")
const WALL_EAST: Texture2D = preload("res://assets/sprites/scrapyard/wall_east.png")
const WALL_WEST: Texture2D = preload("res://assets/sprites/scrapyard/wall_west.png")
const CORNER_NW: Texture2D = preload("res://assets/sprites/scrapyard/corner_northwest.png")
const CORNER_NE: Texture2D = preload("res://assets/sprites/scrapyard/corner_northeast.png")
const CORNER_SW: Texture2D = preload("res://assets/sprites/scrapyard/corner_southwest.png")
const CORNER_SE: Texture2D = preload("res://assets/sprites/scrapyard/corner_southeast.png")
const INNER_NW: Texture2D = preload("res://assets/sprites/scrapyard/inner_northwest.png")
const INNER_NE: Texture2D = preload("res://assets/sprites/scrapyard/inner_northeast.png")
const INNER_SW: Texture2D = preload("res://assets/sprites/scrapyard/inner_southwest.png")
const INNER_SE: Texture2D = preload("res://assets/sprites/scrapyard/inner_southeast.png")
const CAR_SEDAN: Texture2D = preload("res://assets/sprites/scrapyard/car_sedan.png")
const CAR_VAN: Texture2D = preload("res://assets/sprites/scrapyard/car_van.png")
const CAR_PICKUP: Texture2D = preload("res://assets/sprites/scrapyard/car_pickup.png")
const CAR_CHASSIS: Texture2D = preload("res://assets/sprites/scrapyard/car_chassis.png")
const CAR_FLIPPED: Texture2D = preload("res://assets/sprites/scrapyard/car_flipped.png")
const CAMPER_VAN: Texture2D = preload("res://assets/sprites/scrapyard/shop_camper_van.png")
const SHOP_DEALER: Texture2D = preload("res://assets/sprites/scrapyard/shop_dealer.png")
const LOOSE_TIRE: Texture2D = preload("res://assets/sprites/scrapyard/loose_tire.png")
const BARREL: Texture2D = preload("res://assets/sprites/scrapyard/barrel.png")
const BARREL_DENTED: Texture2D = preload("res://assets/sprites/scrapyard/barrel_dented.png")
const ENGINE: Texture2D = preload("res://assets/sprites/scrapyard/engine_block.png")
const ENGINE_WRECK: Texture2D = preload("res://assets/sprites/scrapyard/engine_wreck.png")
const CANISTER: Texture2D = preload("res://assets/sprites/scrapyard/canister.png")
const CRATE_OPEN: Texture2D = preload("res://assets/sprites/scrapyard/scrap_crate_open.png")
const GEAR: Texture2D = preload("res://assets/sprites/scrapyard/gear.png")
const PIPES: Texture2D = preload("res://assets/sprites/scrapyard/pipes.png")
const SCRAP_PILE: Texture2D = preload("res://assets/sprites/scrapyard/scrap_pile.png")

static var _light_tex: Texture2D


## Builds visuals, collision, doors and contents into an already structured room.
static func build(room: Room, kind: String, seed_value: int, shape: String, open: Array[Vector2i], is_start: bool) -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	_ensure_nodes(room)
	_clear_generated(room)

	var mask: Array = _make_mask(shape, open, rng)
	if not _mask_connects_doors(mask, open):
		mask = _make_mask("wide", open, rng)

	room.set_meta("scrap_mask", mask)
	room.set_meta("scrap_kind", kind)
	room.set_meta("scrap_open", open)
	room.set_meta("is_start_room", is_start)

	_draw_backdrop(room)
	_draw_floor(room, mask, rng)
	_draw_walls(room, mask, open, rng)
	_build_collision(room, mask)
	_place_doors(room)
	_place_lights(room)
	_place_contents(room, mask, kind, open, is_start, rng)
	_place_spawn(room, mask, open, is_start)


static func reward_position(room: Room) -> Vector2:
	var mask: Array = room.get_meta("scrap_mask", [])
	if mask.is_empty():
		return room.size * 0.5
	var open_spots: Array[Vector2] = _open_points(mask, [], 48.0)
	if open_spots.is_empty():
		return room.size * 0.5
	return open_spots[open_spots.size() / 2]


static func offer_slots(room: Room) -> Array[Vector2]:
	return room.get_meta("offer_slots", [Vector2(400, 250), Vector2(576, 250), Vector2(752, 250)])


static func choice_slots(room: Room) -> Array[Vector2]:
	return room.get_meta("choice_slots", [Vector2(456, 310), Vector2(696, 310)])


static func _ensure_nodes(room: Room) -> void:
	_ensure(room, "Backdrop", Node2D.new())
	_ensure(room, "FloorLayer", Node2D.new())
	_ensure(room, "WallVisuals", Node2D.new())
	room.get_node("FloorLayer").y_sort_enabled = true
	room.get_node("WallVisuals").y_sort_enabled = true
	if room.get_node_or_null("Walls") == null:
		var walls: StaticBody2D = StaticBody2D.new()
		walls.name = "Walls"
		walls.collision_layer = 1
		walls.collision_mask = 0
		room.add_child(walls)
	_ensure(room, "Doors", Node2D.new())
	_ensure(room, "Obstacles", Node2D.new())
	_ensure(room, "Breakables", Node2D.new())
	_ensure(room, "Dressing", Node2D.new())
	room.get_node("Obstacles").y_sort_enabled = true
	room.get_node("Breakables").y_sort_enabled = true
	room.get_node("Dressing").y_sort_enabled = true
	_ensure(room, "Lights", Node2D.new())
	if room.get_node_or_null("Enemies") == null:
		var enemies: Node2D = Node2D.new()
		enemies.name = "Enemies"
		room.add_child(enemies)
	if room.get_node_or_null("PlayerSpawn") == null:
		var spawn: Marker2D = Marker2D.new()
		spawn.name = "PlayerSpawn"
		room.add_child(spawn)


static func _ensure(room: Node, node_name: String, node: Node) -> void:
	if room.get_node_or_null(node_name) == null:
		node.name = node_name
		room.add_child(node)


static func _clear_generated(room: Room) -> void:
	for node_name: String in ["Backdrop", "FloorLayer", "WallVisuals", "Walls", "Doors", "Obstacles", "Breakables", "Dressing", "Lights", "Enemies"]:
		var node: Node = room.get_node_or_null(node_name)
		if node == null:
			continue
		for child: Node in node.get_children():
			node.remove_child(child)
			child.free()


static func _make_mask(shape: String, open: Array[Vector2i], rng: RandomNumberGenerator) -> Array:
	var mask: Array = []
	for y: int in ROWS:
		var row: Array = []
		for x: int in COLS:
			row.append(false)
		mask.append(row)

	var inset: int = 1
	if shape == "small":
		inset = 2
	if shape == "hall":
		inset = 1
	for y: int in range(inset, ROWS - inset):
		for x: int in range(inset, COLS - inset):
			mask[y][x] = true

	match shape:
		"l":
			var cut_right: bool = rng.randf() < 0.5
			var cut_bottom: bool = rng.randf() < 0.5
			for y: int in ROWS:
				for x: int in COLS:
					var in_cut_x: bool = x >= 12 if cut_right else x <= 5
					var in_cut_y: bool = y >= 8 if cut_bottom else y <= 2
					if in_cut_x and in_cut_y:
						mask[y][x] = false
		"t":
			for y: int in ROWS:
				for x: int in COLS:
					var stem: bool = x >= 5 and x <= 12
					var bar: bool = y >= 1 and y <= 6
					if not stem and not bar:
						mask[y][x] = false
		"cut":
			var corner: int = rng.randi_range(0, 3)
			for y: int in ROWS:
				for x: int in COLS:
					var hit: bool = false
					match corner:
						0:
							hit = x + y < 5
						1:
							hit = (COLS - 1 - x) + y < 5
						2:
							hit = x + (ROWS - 1 - y) < 5
						_:
							hit = (COLS - 1 - x) + (ROWS - 1 - y) < 5
					if hit:
						mask[y][x] = false
		"block":
			var bx: int = rng.randi_range(7, 9)
			var by: int = rng.randi_range(4, 5)
			for y: int in range(by, by + 2):
				for x: int in range(bx, bx + 3):
					if y > 0 and y < ROWS - 1 and x > 0 and x < COLS - 1:
						mask[y][x] = false
		"plus":
			for y: int in ROWS:
				for x: int in COLS:
					var arm_v: bool = x >= 6 and x <= 11
					var arm_h: bool = y >= 3 and y <= 7
					if not arm_v and not arm_h:
						mask[y][x] = false
		"u":
			var open_south: bool = rng.randf() < 0.5
			for y: int in ROWS:
				for x: int in COLS:
					var in_mouth: bool = x >= 6 and x <= 11
					var cut: bool = y >= 6 if open_south else y <= 4
					if in_mouth and cut:
						mask[y][x] = false
		"hall":
			for y: int in ROWS:
				for x: int in COLS:
					if y < 3 or y > 7:
						mask[y][x] = false
		"alcove":
			for y: int in ROWS:
				for x: int in COLS:
					var side_bite: bool = (x <= 3 or x >= 14) and y >= 4 and y <= 6
					if side_bite:
						mask[y][x] = false
		"twin":
			for y: int in ROWS:
				for x: int in COLS:
					var neck: bool = y >= 4 and y <= 6
					if x >= 8 and x <= 9 and not neck:
						mask[y][x] = false
		"notch":
			var from_right: bool = rng.randf() < 0.5
			for y: int in ROWS:
				for x: int in COLS:
					var bite_x: bool = x >= 13 if from_right else x <= 4
					if bite_x and y >= 3 and y <= 7:
						mask[y][x] = false

	_carve_doors(mask, open)
	_keep_outer_walls(mask, open)
	return mask


static func _carve_doors(mask: Array, open: Array[Vector2i]) -> void:
	if open.has(Vector2i.UP):
		for y: int in range(0, 4):
			mask[y][8] = true
			mask[y][9] = true
	if open.has(Vector2i.DOWN):
		for y: int in range(ROWS - 4, ROWS):
			mask[y][8] = true
			mask[y][9] = true
	if open.has(Vector2i.LEFT):
		for x: int in range(0, 4):
			mask[5][x] = true
			mask[6][x] = true
	if open.has(Vector2i.RIGHT):
		for x: int in range(COLS - 4, COLS):
			mask[5][x] = true
			mask[6][x] = true
	# Start room still needs a south landing from the lounge, even with no south neighbour.
	mask[ROWS - 2][8] = true
	mask[ROWS - 2][9] = true
	mask[ROWS - 3][8] = true
	mask[ROWS - 3][9] = true


static func _keep_outer_walls(mask: Array, open: Array[Vector2i]) -> void:
	for x: int in COLS:
		if not (open.has(Vector2i.UP) and (x == 8 or x == 9)):
			mask[0][x] = false
		if not (open.has(Vector2i.DOWN) and (x == 8 or x == 9)):
			mask[ROWS - 1][x] = false
	for y: int in ROWS:
		if not (open.has(Vector2i.LEFT) and (y == 5 or y == 6)):
			mask[y][0] = false
		if not (open.has(Vector2i.RIGHT) and (y == 5 or y == 6)):
			mask[y][COLS - 1] = false


static func _mask_connects_doors(mask: Array, open: Array[Vector2i]) -> bool:
	var starts: Array[Vector2i] = _door_tiles(open)
	if starts.is_empty():
		starts.append(Vector2i(9, 5))
	var seen: Dictionary = {}
	var queue: Array[Vector2i] = [starts[0]]
	seen[starts[0]] = true
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_front()
		for direction: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var next: Vector2i = cell + direction
			if next.x < 0 or next.y < 0 or next.x >= COLS or next.y >= ROWS:
				continue
			if seen.has(next) or not mask[next.y][next.x]:
				continue
			seen[next] = true
			queue.append(next)
	for tile: Vector2i in starts:
		if not seen.has(tile):
			return false
	return seen.size() >= 20


static func _door_tiles(open: Array[Vector2i]) -> Array[Vector2i]:
	var tiles: Array[Vector2i] = []
	if open.has(Vector2i.UP):
		tiles.append(Vector2i(8, 1))
	if open.has(Vector2i.DOWN):
		tiles.append(Vector2i(8, ROWS - 2))
	if open.has(Vector2i.LEFT):
		tiles.append(Vector2i(1, 5))
	if open.has(Vector2i.RIGHT):
		tiles.append(Vector2i(COLS - 2, 5))
	if tiles.is_empty():
		tiles.append(Vector2i(9, 5))
	return tiles


static func _draw_backdrop(room: Room) -> void:
	var layer: Node2D = room.get_node("Backdrop")
	var fill: Polygon2D = Polygon2D.new()
	fill.color = Color(0.03, 0.025, 0.02, 1)
	fill.polygon = PackedVector2Array([Vector2.ZERO, Vector2(ROOM_SIZE.x, 0), ROOM_SIZE, Vector2(0, ROOM_SIZE.y)])
	layer.add_child(fill)
	var art: Sprite2D = Sprite2D.new()
	art.texture = BACKDROP
	art.centered = false
	art.modulate = Color(0.55, 0.48, 0.40, 1)
	layer.add_child(art)


static func _draw_floor(room: Room, mask: Array, rng: RandomNumberGenerator) -> void:
	var layer: Node2D = room.get_node("FloorLayer")
	var atlas: Texture2D = FLOOR_ATLASES[rng.randi_range(0, FLOOR_ATLASES.size() - 1)]
	room.set_meta("floor_atlas_path", atlas.resource_path)
	# Fill the whole room first so cut-away corners are worn scrapyard ground,
	# not empty black space.
	for y: int in ROWS:
		for x: int in COLS:
			_stamp_region(layer, OUTER_ATLAS, x, y)
	for y: int in ROWS:
		for x: int in COLS:
			if mask[y][x]:
				_stamp_region(layer, atlas, x, y)
	_stamp_floor_details(layer, mask, rng)


static func _stamp_floor_details(layer: Node2D, mask: Array, rng: RandomNumberGenerator) -> void:
	var details: Array[Texture2D] = [
		preload("res://assets/sprites/scrapyard/floor_grate.png"),
		preload("res://assets/sprites/scrapyard/floor_cracked.png"),
		preload("res://assets/sprites/scrapyard/floor_plate.png"),
	]
	var count: int = rng.randi_range(3, 7)
	for _i: int in count:
		var x: int = rng.randi_range(2, COLS - 3)
		var y: int = rng.randi_range(2, ROWS - 3)
		if not mask[y][x]:
			continue
		var texture: Texture2D = details[rng.randi_range(0, details.size() - 1)]
		var patch: Sprite2D = Sprite2D.new()
		patch.texture = texture
		patch.centered = true
		patch.position = Vector2(x * TILE + TILE * 0.5, y * TILE + TILE * 0.5)
		patch.scale = Vector2(0.22, 0.22)
		patch.modulate = Color(1, 1, 1, 0.55)
		patch.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		layer.add_child(patch)


static func _draw_walls(room: Room, mask: Array, open: Array[Vector2i], rng: RandomNumberGenerator) -> void:
	var layer: Node2D = room.get_node("WallVisuals")
	_draw_horizontal_runs(layer, mask, open, true)
	_draw_horizontal_runs(layer, mask, open, false)
	_draw_vertical_runs(layer, mask, open, true)
	_draw_vertical_runs(layer, mask, open, false)
	_stamp_wall_details(layer, mask, open, rng)


static func _draw_horizontal_runs(layer: Node2D, mask: Array, open: Array[Vector2i], north: bool) -> void:
	var texture: Texture2D = WALL_NORTH if north else WALL_SOUTH
	var facing: String = "north" if north else "south"
	for y: int in ROWS:
		var x: int = 0
		while x < COLS:
			var edge: bool = mask[y][x] and _solid_side(mask, open, x, y - 1 if north else y + 1)
			if not edge:
				x += 1
				continue
			var x0: int = x
			while x < COLS and mask[y][x] and _solid_side(mask, open, x, y - 1 if north else y + 1):
				x += 1
			_stamp_horizontal_run(layer, texture, x0, x, y, north, facing)


static func _draw_vertical_runs(layer: Node2D, mask: Array, open: Array[Vector2i], west: bool) -> void:
	var texture: Texture2D = WALL_WEST if west else WALL_EAST
	var facing: String = "west" if west else "east"
	for x: int in COLS:
		var y: int = 0
		while y < ROWS:
			var edge: bool = mask[y][x] and _solid_side(mask, open, x - 1 if west else x + 1, y)
			if not edge:
				y += 1
				continue
			var y0: int = y
			while y < ROWS and mask[y][x] and _solid_side(mask, open, x - 1 if west else x + 1, y):
				y += 1
			_stamp_vertical_run(layer, texture, y0, y, x, west, facing)


static func _stamp_horizontal_run(layer: Node2D, texture: Texture2D, x0: int, x1: int, y: int, north: bool, facing: String) -> void:
	var left: float = float(x0 * TILE)
	var right: float = float(x1 * TILE)
	var top: float = float(y * TILE) - float(texture.get_height()) + 22.0 if north else float(y * TILE + TILE) - 16.0
	_stamp_wall_backing(layer, Rect2(left, top + 8.0, right - left, float(texture.get_height()) - 10.0), north)
	var cursor: float = left
	var step: float = float(texture.get_width()) - 8.0
	while cursor < right - 1.0:
		_stamp_sprite(layer, texture, Vector2(cursor, top), facing)
		cursor += step
	# Cap the run so the last piece ends on the straight edge.
	if right - left > float(texture.get_width()):
		_stamp_sprite(layer, texture, Vector2(right - float(texture.get_width()), top), facing)


static func _stamp_vertical_run(layer: Node2D, texture: Texture2D, y0: int, y1: int, x: int, west: bool, facing: String) -> void:
	var top: float = float(y0 * TILE)
	var bottom: float = float(y1 * TILE)
	var left: float = float(x * TILE) - float(texture.get_width()) + 18.0 if west else float(x * TILE + TILE) - 18.0
	_stamp_wall_backing(layer, Rect2(left + 6.0, top, float(texture.get_width()) - 8.0, bottom - top), false)
	var cursor: float = top
	var step: float = float(texture.get_height()) - 10.0
	while cursor < bottom - 1.0:
		_stamp_sprite(layer, texture, Vector2(left, cursor), facing)
		cursor += step
	if bottom - top > float(texture.get_height()):
		_stamp_sprite(layer, texture, Vector2(left, bottom - float(texture.get_height())), facing)


static func _stamp_wall_backing(layer: Node2D, rect: Rect2, lit: bool) -> void:
	var fill: Polygon2D = Polygon2D.new()
	fill.color = Color(0.16, 0.14, 0.12, 1) if lit else Color(0.10, 0.09, 0.08, 1)
	fill.polygon = PackedVector2Array([
		rect.position,
		rect.position + Vector2(rect.size.x, 0),
		rect.position + rect.size,
		rect.position + Vector2(0, rect.size.y),
	])
	layer.add_child(fill)


static func _stamp_wall_details(layer: Node2D, mask: Array, open: Array[Vector2i], rng: RandomNumberGenerator) -> void:
	var details: Array[Texture2D] = [PIPES, GEAR]
	var placed: int = 0
	for _attempt: int in 10:
		if placed >= rng.randi_range(1, 3):
			return
		var x: int = rng.randi_range(2, COLS - 3)
		var y: int = rng.randi_range(2, ROWS - 3)
		if not mask[y][x]:
			continue
		var on_wall: bool = _solid_side(mask, open, x, y - 1) or _solid_side(mask, open, x, y + 1) or _solid_side(mask, open, x - 1, y) or _solid_side(mask, open, x + 1, y)
		if not on_wall:
			continue
		var texture: Texture2D = details[rng.randi_range(0, details.size() - 1)]
		var sprite: Sprite2D = Sprite2D.new()
		sprite.texture = texture
		sprite.centered = true
		sprite.position = Vector2(x * TILE + TILE * 0.5, y * TILE + TILE * 0.5)
		sprite.scale = Vector2(0.7, 0.7)
		sprite.modulate = Color(1, 1, 1, 0.9)
		layer.add_child(sprite)
		placed += 1


static func _solid_side(mask: Array, open: Array[Vector2i], x: int, y: int) -> bool:
	if _is_door_opening(open, x, y):
		return false
	return not _walkable(mask, x, y)


static func _stamp_region(layer: Node2D, atlas: Texture2D, x: int, y: int) -> void:
	var tile: Sprite2D = Sprite2D.new()
	tile.texture = atlas
	tile.centered = false
	tile.region_enabled = true
	tile.region_rect = Rect2(x * TILE, y * TILE, TILE, TILE)
	tile.position = Vector2(x * TILE, y * TILE)
	tile.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	layer.add_child(tile)


static func _stamp_sprite(layer: Node2D, texture: Texture2D, pos: Vector2, facing: String = "") -> void:
	var room: Node = layer.get_parent()
	var floor_layer: Node2D = room.get_node_or_null("FloorLayer") as Node2D if room != null else null
	if floor_layer != null and texture != null:
		var shadow: Polygon2D = ScrapyardLight.make_shadow(float(texture.get_width()) * 0.72, float(texture.get_height()) * 0.28)
		shadow.position = pos + Vector2(float(texture.get_width()) * 0.5, float(texture.get_height()) * 0.62) + ScrapyardLight.SHADOW_OFFSET
		floor_layer.add_child(shadow)
	var sprite: Sprite2D = Sprite2D.new()
	sprite.texture = texture
	sprite.centered = false
	sprite.position = pos
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	if facing != "":
		sprite.modulate = ScrapyardLight.wall_modulate(facing)
	layer.add_child(sprite)
	if texture != null:
		var occluder: LightOccluder2D = ScrapyardLight.make_occluder(Vector2(texture.get_width(), texture.get_height()))
		occluder.position = pos + Vector2(float(texture.get_width()) * 0.5, float(texture.get_height()) * 0.5)
		layer.add_child(occluder)


static func _is_door_opening(open: Array[Vector2i], x: int, y: int) -> bool:
	if open.has(Vector2i.UP) and y == 0 and (x == 8 or x == 9):
		return true
	if open.has(Vector2i.DOWN) and y == ROWS - 1 and (x == 8 or x == 9):
		return true
	if open.has(Vector2i.LEFT) and x == 0 and (y == 5 or y == 6):
		return true
	if open.has(Vector2i.RIGHT) and x == COLS - 1 and (y == 5 or y == 6):
		return true
	return false


static func _build_collision(room: Room, mask: Array) -> void:
	var walls: StaticBody2D = room.get_node("Walls")
	walls.collision_layer = 1
	walls.collision_mask = 0
	for y: int in ROWS:
		for x: int in COLS:
			if mask[y][x]:
				continue
			var shape: CollisionShape2D = CollisionShape2D.new()
			var rect: RectangleShape2D = RectangleShape2D.new()
			rect.size = Vector2(TILE, TILE)
			shape.shape = rect
			shape.position = Vector2(x * TILE + TILE * 0.5, y * TILE + TILE * 0.5)
			walls.add_child(shape)


static func _place_doors(room: Room) -> void:
	var doors: Node2D = room.get_node("Doors")
	_add_door(doors, "DoorNorth", Vector2(576, 32), Vector2i.UP)
	_add_door(doors, "DoorSouth", Vector2(576, 672), Vector2i.DOWN)
	_add_door(doors, "DoorWest", Vector2(32, 384), Vector2i.LEFT)
	_add_door(doors, "DoorEast", Vector2(1120, 384), Vector2i.RIGHT)


static func _add_door(parent: Node2D, door_name: String, pos: Vector2, direction: Vector2i) -> void:
	var door: Door = DOOR_SCENE.instantiate() as Door
	door.name = door_name
	door.position = pos
	door.direction = direction
	parent.add_child(door)
	if door.get_node_or_null("Shadow") == null:
		door.add_child(ScrapyardLight.make_shadow(118.0, 42.0))
	if door.get_node_or_null("Occluder") == null:
		door.add_child(ScrapyardLight.make_occluder(Vector2(128, 64)))
	ScrapyardLight.align_door_shadow(door)


static func _place_lights(room: Room) -> void:
	ScrapyardLight.apply_room_lights(room, _light_texture())


static func _light_texture() -> Texture2D:
	if _light_tex != null:
		return _light_tex
	var image: Image = Image.create(128, 128, false, Image.FORMAT_RGBA8)
	for y: int in 128:
		for x: int in 128:
			var dist: float = Vector2(x - 64, y - 64).length() / 64.0
			var alpha: float = clampf(1.0 - dist, 0.0, 1.0)
			alpha *= alpha
			image.set_pixel(x, y, Color(1, 1, 1, alpha))
	_light_tex = ImageTexture.create_from_image(image)
	return _light_tex


static func _place_contents(room: Room, mask: Array, kind: String, open: Array[Vector2i], is_start: bool, rng: RandomNumberGenerator) -> void:
	var reserved: Array[Rect2] = _reserved_rects(open, is_start)
	var blocked: Array[Rect2] = reserved.duplicate()

	if kind == "shop":
		var slots: Array[Vector2] = _pick_row(mask, blocked, 3, 400.0)
		room.set_meta("offer_slots", slots)
		_place_shop_set(room, mask, blocked, slots)
		_place_special_dressing(room, mask, blocked, rng)
		return
	if kind == "item":
		var choices: Array[Vector2] = _pick_row(mask, blocked, 2, 240.0)
		room.set_meta("choice_slots", choices)
		_place_special_dressing(room, mask, blocked, rng)
		return

	var car_count: int = 1 if kind == "boss" else rng.randi_range(1, 2)
	var cars_placed: int = 0
	for _i: int in car_count:
		if _try_place_car(room, mask, blocked, rng):
			cars_placed += 1
	if cars_placed == 0:
		_force_car(room, mask, reserved, blocked)

	var tire_count: int = 1 if kind == "boss" else rng.randi_range(1, 3)
	for _i: int in tire_count:
		_try_place_breakable(room, mask, blocked, TIRE_SCENE, Vector2(66, 86), rng)

	var crate_count: int = rng.randi_range(1, 3)
	for _i: int in crate_count:
		_try_place_breakable(room, mask, blocked, CRATE_SCENE, Vector2(54, 56), rng)

	var prop_count: int = rng.randi_range(4, 7)
	for _i: int in prop_count:
		_try_place_solid_scrap(room, mask, blocked, rng)

	_place_flat_dressing(room, mask, rng, blocked)

	if room.get_node("Breakables").get_child_count() == 0:
		_force_breakable(room, mask, reserved, TIRE_SCENE, Vector2(66, 86))
	if not _paths_clear(mask, _solid_rects(room, reserved), open):
		_strip_blockers(room, mask, reserved, open)
	if room.get_node("Breakables").get_child_count() == 0:
		_force_breakable(room, mask, reserved, TIRE_SCENE, Vector2(66, 86))
	blocked = _solid_rects(room, reserved)
	if room.get_node("Obstacles").get_child_count() == 0 or not _has_car(room):
		_force_car(room, mask, reserved, blocked)
	blocked = _solid_rects(room, reserved)

	_place_enemies(room, mask, blocked, kind, rng)


static func _place_special_dressing(room: Room, mask: Array, blocked: Array[Rect2], rng: RandomNumberGenerator) -> void:
	_try_place_breakable(room, mask, blocked, CRATE_SCENE, Vector2(54, 56), rng)
	_try_place_solid_scrap(room, mask, blocked, rng)
	_place_flat_dressing(room, mask, rng, blocked)


static func _place_shop_set(room: Room, mask: Array, blocked: Array[Rect2], slots: Array[Vector2]) -> void:
	var mid: Vector2 = Vector2(576, 340)
	if not slots.is_empty():
		mid = Vector2.ZERO
		for slot: Vector2 in slots:
			mid += slot
		mid /= float(slots.size())
	var van_size: Vector2 = Vector2(230, 118)
	var dealer_size: Vector2 = Vector2(52, 40)
	var van_spot: Vector2 = _shop_spot(mask, blocked, van_size, mid + Vector2(-36, -150))
	_spawn_named_prop(room, "CamperVan", CAMPER_VAN, van_spot, van_size)
	blocked.append(Rect2(van_spot - van_size * 0.5, van_size).grow(16.0))
	var dealer_spot: Vector2 = _shop_spot(mask, blocked, dealer_size, van_spot + Vector2(168, 28))
	if dealer_spot.distance_to(van_spot) < 80.0:
		dealer_spot = _shop_spot(mask, blocked, dealer_size, van_spot + Vector2(-168, 28))
	_spawn_named_prop(room, "ShopDealer", SHOP_DEALER, dealer_spot, dealer_size)
	blocked.append(Rect2(dealer_spot - dealer_size * 0.5, dealer_size).grow(12.0))


static func _shop_spot(mask: Array, blocked: Array[Rect2], size: Vector2, preferred: Vector2) -> Vector2:
	if _area_on_floor(mask, preferred, size) and not _hits_blocked(preferred, size, blocked):
		return preferred
	for radius: int in range(16, 220, 16):
		for step: int in 12:
			var angle: float = float(step) * TAU / 12.0
			var spot: Vector2 = preferred + Vector2(cos(angle), sin(angle)) * float(radius)
			if _area_on_floor(mask, spot, size) and not _hits_blocked(spot, size, blocked):
				return spot
	return preferred


static func _spawn_named_prop(room: Room, prop_name: String, texture: Texture2D, spot: Vector2, size: Vector2) -> void:
	var prop: ScrapProp = PROP_SCENE.instantiate() as ScrapProp
	prop.name = prop_name
	prop.position = spot
	room.get_node("Obstacles").add_child(prop)
	prop.setup(texture, size)


static func _car_variants() -> Array[Dictionary]:
	return [
		{"tex": CAR_SEDAN, "size": Vector2(196, 112), "radius": 0.0},
		{"tex": CAR_VAN, "size": Vector2(172, 124), "radius": 0.0},
		{"tex": CAR_PICKUP, "size": Vector2(188, 116), "radius": 0.0},
		{"tex": CAR_CHASSIS, "size": Vector2(192, 122), "radius": 0.0},
		{"tex": CAR_FLIPPED, "size": Vector2(186, 124), "radius": 0.0},
	]


static func _try_place_car(room: Room, mask: Array, blocked: Array[Rect2], rng: RandomNumberGenerator) -> bool:
	var variants: Array[Dictionary] = _car_variants()
	var start: int = rng.randi_range(0, variants.size() - 1)
	for offset: int in variants.size():
		var variant: Dictionary = variants[(start + offset) % variants.size()]
		var size: Vector2 = variant["size"]
		var spot: Vector2 = _find_spot(mask, blocked, size, 28.0, rng)
		if spot == Vector2.INF:
			continue
		_spawn_car(room, variant, spot, rng.randf() < 0.5)
		blocked.append(Rect2(spot - size * 0.5, size).grow(18.0))
		return true
	return false


static func _has_car(room: Room) -> bool:
	for child: Node in room.get_node("Obstacles").get_children():
		var prop: ScrapProp = child as ScrapProp
		if prop == null or prop.texture == null:
			continue
		var path: String = prop.texture.resource_path
		if path.contains("car_"):
			return true
	return false


static func _force_car(room: Room, mask: Array, reserved: Array[Rect2], blocked: Array[Rect2]) -> void:
	var spots: Array[Vector2] = _open_points(mask, reserved, 36.0)
	for variant: Dictionary in _car_variants():
		var size: Vector2 = variant["size"]
		for spot: Vector2 in spots:
			if _area_on_floor(mask, spot, size) and not _near_door(spot) and not _hits_blocked(spot, size, blocked):
				_spawn_car(room, variant, spot, false)
				blocked.append(Rect2(spot - size * 0.5, size).grow(18.0))
				return
	# Last resort: keep a car even if the usual door clearance is tight.
	var fallback: Dictionary = _car_variants()[1]
	var fallback_size: Vector2 = fallback["size"]
	for y: int in range(2, ROWS - 2):
		for x: int in range(2, COLS - 2):
			var spot: Vector2 = Vector2(x * TILE + 32, y * TILE + 32)
			if _area_on_floor(mask, spot, fallback_size) and not _hits_blocked(spot, fallback_size, reserved):
				_spawn_car(room, fallback, spot, false)
				blocked.append(Rect2(spot - fallback_size * 0.5, fallback_size).grow(12.0))
				return


static func _try_place_solid_scrap(room: Room, mask: Array, blocked: Array[Rect2], rng: RandomNumberGenerator) -> void:
	var variants: Array[Dictionary] = [
		{"tex": BARREL, "size": Vector2(36, 50), "radius": 16.0},
		{"tex": BARREL_DENTED, "size": Vector2(50, 46), "radius": 0.0},
		{"tex": ENGINE, "size": Vector2(58, 64), "radius": 0.0},
		{"tex": ENGINE_WRECK, "size": Vector2(60, 66), "radius": 0.0},
		{"tex": CANISTER, "size": Vector2(34, 46), "radius": 0.0},
		{"tex": CRATE_OPEN, "size": Vector2(54, 58), "radius": 0.0},
	]
	var variant: Dictionary = variants[rng.randi_range(0, variants.size() - 1)]
	var size: Vector2 = variant["size"]
	var spot: Vector2 = _find_spot(mask, blocked, size, 28.0, rng)
	if spot == Vector2.INF:
		return
	var prop: ScrapProp = PROP_SCENE.instantiate() as ScrapProp
	prop.position = spot
	room.get_node("Obstacles").add_child(prop)
	prop.setup(variant["tex"], size, float(variant["radius"]))
	blocked.append(Rect2(spot - size * 0.5, size).grow(14.0))


static func _spawn_car(room: Room, variant: Dictionary, spot: Vector2, flip: bool) -> void:
	var prop: ScrapProp = PROP_SCENE.instantiate() as ScrapProp
	prop.position = spot
	room.get_node("Obstacles").add_child(prop)
	prop.setup(variant["tex"], variant["size"])
	var sprite: Sprite2D = prop.get_node_or_null("Sprite") as Sprite2D
	if sprite != null:
		sprite.flip_h = flip


static func _rotated_size(size: Vector2, rot: float) -> Vector2:
	var quarter: int = int(round(rot / (PI * 0.5))) % 4
	if quarter == 1 or quarter == 3:
		return Vector2(size.y, size.x)
	return size


static func _try_place_breakable(room: Room, mask: Array, blocked: Array[Rect2], scene: PackedScene, size: Vector2, rng: RandomNumberGenerator) -> void:
	var spot: Vector2 = _find_spot(mask, blocked, size, 28.0, rng)
	if spot == Vector2.INF:
		return
	var node: Node2D = scene.instantiate() as Node2D
	node.position = spot
	room.get_node("Breakables").add_child(node)
	blocked.append(Rect2(spot - size * 0.5, size).grow(14.0))


static func _place_flat_dressing(room: Room, mask: Array, rng: RandomNumberGenerator, blocked: Array[Rect2] = []) -> void:
	var layer: Node2D = room.get_node("Dressing")
	var junk: Array[Texture2D] = [LOOSE_TIRE, GEAR, PIPES, SCRAP_PILE]
	for _i: int in rng.randi_range(8, 14):
		var spot: Vector2 = Vector2(rng.randf_range(120, 1030), rng.randf_range(120, 580))
		if not _point_on_interior(mask, spot):
			continue
		if _near_door(spot):
			continue
		if _hits_blocked(spot, Vector2(36, 36), blocked):
			continue
		var texture: Texture2D = junk[rng.randi_range(0, junk.size() - 1)]
		var holder: Node2D = Node2D.new()
		holder.position = spot
		var shadow: Polygon2D = ScrapyardLight.make_shadow(float(texture.get_width()) * 0.7, float(texture.get_height()) * 0.28)
		holder.add_child(shadow)
		var piece: Sprite2D = Sprite2D.new()
		piece.texture = texture
		piece.flip_h = rng.randf() < 0.5
		piece.modulate = Color(1, 1, 1, 0.94)
		holder.add_child(piece)
		holder.add_child(ScrapyardLight.make_occluder(Vector2(texture.get_width(), texture.get_height()) * 0.7))
		layer.add_child(holder)


static func _place_enemies(room: Room, mask: Array, blocked: Array[Rect2], kind: String, rng: RandomNumberGenerator) -> void:
	var enemies: Node2D = room.get_node("Enemies")
	if kind == "boss":
		var boss_spot: Vector2 = _find_spot(mask, blocked, Vector2(80, 80), 80.0, rng)
		if boss_spot == Vector2.INF:
			boss_spot = Vector2(760, 352)
		var boss: Node2D = BOSS.instantiate() as Node2D
		boss.position = boss_spot
		enemies.add_child(boss)
		blocked.append(Rect2(boss_spot - Vector2(40, 40), Vector2(80, 80)))
		for _i: int in 2:
			_spawn_enemy(enemies, mask, blocked, SPIDER, rng)
		return

	var count: int = rng.randi_range(5, 8)
	for i: int in count:
		var scene: PackedScene = SPIDER
		if i >= 3 and rng.randf() < 0.45:
			scene = DRONE
		if i >= 5 and rng.randf() < 0.35:
			scene = CHARGER
		_spawn_enemy(enemies, mask, blocked, scene, rng)


static func _spawn_enemy(parent: Node2D, mask: Array, blocked: Array[Rect2], scene: PackedScene, rng: RandomNumberGenerator) -> void:
	var spot: Vector2 = _find_spot(mask, blocked, Vector2(40, 40), 70.0, rng)
	if spot == Vector2.INF:
		return
	var enemy: Node2D = scene.instantiate() as Node2D
	enemy.position = spot
	parent.add_child(enemy)
	blocked.append(Rect2(spot - Vector2(24, 24), Vector2(48, 48)))


static func _place_spawn(room: Room, mask: Array, open: Array[Vector2i], is_start: bool) -> void:
	var spawn: Marker2D = room.get_node("PlayerSpawn")
	if is_start or open.has(Vector2i.DOWN):
		spawn.position = Vector2(576, 520)
	elif open.has(Vector2i.UP):
		spawn.position = Vector2(576, 180)
	elif open.has(Vector2i.LEFT):
		spawn.position = Vector2(180, 384)
	else:
		spawn.position = Vector2(972, 384)
	if not _point_on_floor(mask, spawn.position):
		spawn.position = Vector2(576, 352)


static func _reserved_rects(open: Array[Vector2i], is_start: bool) -> Array[Rect2]:
	var rects: Array[Rect2] = []
	if open.has(Vector2i.UP) or true:
		rects.append(Rect2(496, 64, 160, 130))
	if open.has(Vector2i.DOWN) or is_start:
		rects.append(Rect2(496, 500, 160, 140))
	if open.has(Vector2i.LEFT):
		rects.append(Rect2(64, 304, 140, 160))
	if open.has(Vector2i.RIGHT):
		rects.append(Rect2(948, 304, 140, 160))
	rects.append(Rect2(500, 470, 152, 120))
	return rects


static func _pick_row(mask: Array, blocked: Array[Rect2], count: int, y: float) -> Array[Vector2]:
	var slots: Array[Vector2] = []
	var start_x: float = 576.0 - float(count - 1) * 88.0
	var row_y: float = y
	if not _point_on_floor(mask, Vector2(576, row_y)):
		row_y = 352.0
	for i: int in count:
		var spot: Vector2 = Vector2(start_x + float(i) * 176.0, row_y)
		if not _point_on_floor(mask, spot):
			spot = Vector2(576.0 + float(i - count / 2) * 120.0, 352.0)
		slots.append(spot)
		blocked.append(Rect2(spot - Vector2(40, 40), Vector2(80, 80)))
	return slots


static func _find_spot(mask: Array, blocked: Array[Rect2], size: Vector2, clearance: float, rng: RandomNumberGenerator) -> Vector2:
	for _attempt: int in 40:
		var spot: Vector2 = Vector2(rng.randf_range(140, 1010), rng.randf_range(140, 560))
		if _near_door(spot):
			continue
		if not _area_on_floor(mask, spot, size):
			continue
		if _hits_blocked(spot, size + Vector2(clearance, clearance), blocked):
			continue
		return spot
	return Vector2.INF


static func _paths_clear(mask: Array, blocked: Array[Rect2], open: Array[Vector2i]) -> bool:
	var walk: Array = []
	for y: int in ROWS:
		var row: Array = []
		for x: int in COLS:
			var center: Vector2 = Vector2(x * TILE + TILE * 0.5, y * TILE + TILE * 0.5)
			var free: bool = mask[y][x] and not _hits_blocked(center, Vector2(20, 20), blocked)
			row.append(free)
		walk.append(row)
	var starts: Array[Vector2i] = _door_tiles(open)
	var seen: Dictionary = {}
	var queue: Array[Vector2i] = [starts[0]]
	seen[starts[0]] = true
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_front()
		for direction: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var next: Vector2i = cell + direction
			if next.x < 0 or next.y < 0 or next.x >= COLS or next.y >= ROWS:
				continue
			if seen.has(next) or not walk[next.y][next.x]:
				continue
			seen[next] = true
			queue.append(next)
	for tile: Vector2i in starts:
		if not seen.has(tile):
			return false
	return true


static func _solid_rects(room: Room, reserved: Array[Rect2]) -> Array[Rect2]:
	var blocked: Array[Rect2] = reserved.duplicate()
	for child: Node2D in room.get_node("Obstacles").get_children():
		blocked.append(_node_block_rect(child, Vector2(196, 124)))
	for child: Node2D in room.get_node("Breakables").get_children():
		blocked.append(_node_block_rect(child, Vector2(80, 80)))
	return blocked


static func _force_breakable(room: Room, mask: Array, reserved: Array[Rect2], scene: PackedScene, size: Vector2) -> void:
	var spots: Array[Vector2] = _open_points(mask, reserved, 28.0)
	if spots.is_empty():
		return
	var node: Node2D = scene.instantiate() as Node2D
	node.position = spots[spots.size() / 2]
	room.get_node("Breakables").add_child(node)


static func _strip_blockers(room: Room, mask: Array, reserved: Array[Rect2], open: Array[Vector2i]) -> void:
	# If a car or tire sealed a path, remove solid props until the doors reconnect.
	var obstacles: Node = room.get_node("Obstacles")
	var breakables: Node = room.get_node("Breakables")
	while obstacles.get_child_count() > 0 or breakables.get_child_count() > 0:
		var blocked: Array[Rect2] = reserved.duplicate()
		for child: Node2D in obstacles.get_children():
			blocked.append(_node_block_rect(child, Vector2(196, 124)))
		for child: Node2D in breakables.get_children():
			blocked.append(_node_block_rect(child, Vector2(80, 80)))
		if _paths_clear(mask, blocked, open):
			return
		if obstacles.get_child_count() > 0:
			var last: Node = obstacles.get_child(obstacles.get_child_count() - 1)
			obstacles.remove_child(last)
			last.free()
		elif breakables.get_child_count() > 0:
			var last_break: Node = breakables.get_child(breakables.get_child_count() - 1)
			breakables.remove_child(last_break)
			last_break.free()


static func _open_points(mask: Array, blocked: Array[Rect2], _clearance: float) -> Array[Vector2]:
	var points: Array[Vector2] = []
	for y: int in range(2, ROWS - 2):
		for x: int in range(2, COLS - 2):
			if not _point_on_interior(mask, Vector2(x * TILE + 32, y * TILE + 32)):
				continue
			var spot: Vector2 = Vector2(x * TILE + 32, y * TILE + 32)
			if _near_door(spot) or _hits_blocked(spot, Vector2(24, 24), blocked):
				continue
			points.append(spot)
	return points


static func _area_on_floor(mask: Array, spot: Vector2, size: Vector2) -> bool:
	var half: Vector2 = size * 0.5
	var samples: Array[Vector2] = [
		spot,
		spot + Vector2(-half.x, -half.y), spot + Vector2(half.x, -half.y),
		spot + Vector2(-half.x, half.y), spot + Vector2(half.x, half.y),
		spot + Vector2(0, -half.y), spot + Vector2(0, half.y),
		spot + Vector2(-half.x, 0), spot + Vector2(half.x, 0),
	]
	for sample: Vector2 in samples:
		if not _point_on_interior(mask, sample):
			return false
	return true


static func _point_on_floor(mask: Array, spot: Vector2) -> bool:
	var x: int = int(floor(spot.x / TILE))
	var y: int = int(floor(spot.y / TILE))
	return _walkable(mask, x, y)


static func _point_on_interior(mask: Array, spot: Vector2) -> bool:
	var x: int = int(floor(spot.x / TILE))
	var y: int = int(floor(spot.y / TILE))
	if not _walkable(mask, x, y):
		return false
	# Wall art is drawn on the walkable edge tiles, so props stay one tile in.
	return _walkable(mask, x, y - 1) and _walkable(mask, x, y + 1) and _walkable(mask, x - 1, y) and _walkable(mask, x + 1, y)


static func _walkable(mask: Array, x: int, y: int) -> bool:
	if x < 0 or y < 0 or x >= COLS or y >= ROWS:
		return false
	return mask[y][x]


static func _near_door(spot: Vector2) -> bool:
	var doors: Array[Vector2] = [Vector2(576, 90), Vector2(576, 614), Vector2(110, 384), Vector2(1042, 384)]
	for door: Vector2 in doors:
		if spot.distance_to(door) < 100.0:
			return true
	return false


static func _node_block_rect(node: Node2D, fallback: Vector2) -> Rect2:
	var size: Vector2 = fallback
	var prop: ScrapProp = node as ScrapProp
	if prop != null:
		size = _rotated_size(prop.collision_size, node.rotation)
	return Rect2(node.position - size * 0.5, size).grow(8.0)


static func _hits_blocked(spot: Vector2, size: Vector2, blocked: Array[Rect2]) -> bool:
	var rect: Rect2 = Rect2(spot - size * 0.5, size)
	for other: Rect2 in blocked:
		if rect.intersects(other):
			return true
	return false
