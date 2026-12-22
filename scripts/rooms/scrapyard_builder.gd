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

const FLOOR_PLATE: Texture2D = preload("res://assets/sprites/scrapyard/floor_plate.png")
const FLOOR_GRATE: Texture2D = preload("res://assets/sprites/scrapyard/floor_grate.png")
const FLOOR_CRACKED: Texture2D = preload("res://assets/sprites/scrapyard/floor_cracked.png")
const BACKDROP: Texture2D = preload("res://assets/sprites/scrapyard/backdrop_scrap.png")
const CAR_CHASSIS: Texture2D = preload("res://assets/sprites/scrapyard/car_chassis.png")
const CAR_VAN: Texture2D = preload("res://assets/sprites/scrapyard/car_van.png")
const CAR_CAB: Texture2D = preload("res://assets/sprites/scrapyard/car_cab.png")
const CAR_FLIPPED: Texture2D = preload("res://assets/sprites/scrapyard/car_flipped.png")
const BARREL: Texture2D = preload("res://assets/sprites/scrapyard/barrel.png")
const ENGINE: Texture2D = preload("res://assets/sprites/scrapyard/engine_block.png")
const PANEL: Texture2D = preload("res://assets/sprites/scrapyard/wreck_panel.png")
const LOOSE_TIRE: Texture2D = preload("res://assets/sprites/scrapyard/loose_tire.png")

const ORANGE: Color = Color(1.0, 0.52, 0.16, 1.0)
const WALL_METAL: Color = Color(0.11, 0.09, 0.08, 1.0)
const WALL_EDGE: Color = Color(0.22, 0.16, 0.12, 1.0)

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
	_draw_walls(room, mask, open)
	_build_collision(room, mask)
	_place_doors(room)
	_place_lights(room, mask, kind, rng)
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
	for y: int in range(inset, ROWS - inset):
		for x: int in range(inset, COLS - inset):
			mask[y][x] = true

	match shape:
		"l":
			var cut_right: bool = rng.randf() < 0.5
			var cut_bottom: bool = rng.randf() < 0.5
			for y: int in ROWS:
				for x: int in COLS:
					var in_cut_x: bool = x >= 11 if cut_right else x <= 6
					var in_cut_y: bool = y >= 7 if cut_bottom else y <= 3
					if in_cut_x and in_cut_y:
						mask[y][x] = false
		"t":
			for y: int in ROWS:
				for x: int in COLS:
					var stem: bool = x >= 6 and x <= 11
					var bar: bool = y >= 2 and y <= 5
					if not stem and not bar:
						mask[y][x] = false
		"cut":
			var corner: int = rng.randi_range(0, 3)
			for y: int in ROWS:
				for x: int in COLS:
					var hit: bool = false
					match corner:
						0:
							hit = x + y < 6
						1:
							hit = (COLS - 1 - x) + y < 6
						2:
							hit = x + (ROWS - 1 - y) < 6
						_:
							hit = (COLS - 1 - x) + (ROWS - 1 - y) < 6
					if hit:
						mask[y][x] = false
		"block":
			var bx: int = rng.randi_range(7, 9)
			var by: int = rng.randi_range(4, 5)
			for y: int in range(by, by + 2):
				for x: int in range(bx, bx + 3):
					if y > 0 and y < ROWS - 1 and x > 0 and x < COLS - 1:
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
	fill.texture = BACKDROP
	fill.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	fill.polygon = PackedVector2Array([Vector2.ZERO, Vector2(ROOM_SIZE.x, 0), ROOM_SIZE, Vector2(0, ROOM_SIZE.y)])
	fill.uv = PackedVector2Array([Vector2.ZERO, Vector2(ROOM_SIZE.x, 0), ROOM_SIZE, Vector2(0, ROOM_SIZE.y)])
	fill.color = Color(0.62, 0.56, 0.5, 1)
	layer.add_child(fill)


static func _draw_floor(room: Room, mask: Array, rng: RandomNumberGenerator) -> void:
	var layer: Node2D = room.get_node("FloorLayer")
	var backdrop: Node2D = room.get_node("Backdrop")
	for y: int in ROWS:
		for x: int in COLS:
			if mask[y][x]:
				var tile: Sprite2D = Sprite2D.new()
				tile.texture = FLOOR_PLATE
				tile.centered = false
				tile.position = Vector2(x * TILE, y * TILE)
				tile.region_enabled = true
				tile.region_rect = Rect2((x * TILE) % 256, (y * TILE) % 256, TILE, TILE)
				layer.add_child(tile)
			else:
				var junk: Sprite2D = Sprite2D.new()
				junk.texture = BACKDROP
				junk.centered = false
				junk.position = Vector2(x * TILE, y * TILE)
				junk.region_enabled = true
				junk.region_rect = Rect2((x * TILE) % 512, (y * TILE) % 512, TILE, TILE)
				junk.modulate = Color(0.55, 0.5, 0.46, 1)
				backdrop.add_child(junk)
	# A few grate patches keep the yard from looking like one repeated plate.
	for _i: int in rng.randi_range(2, 4):
		var gx: int = rng.randi_range(2, COLS - 4)
		var gy: int = rng.randi_range(2, ROWS - 4)
		for oy: int in 2:
			for ox: int in 2:
				if not mask[gy + oy][gx + ox]:
					continue
				var grate: Sprite2D = Sprite2D.new()
				grate.texture = FLOOR_GRATE
				grate.centered = false
				grate.position = Vector2((gx + ox) * TILE, (gy + oy) * TILE)
				grate.region_enabled = true
				grate.region_rect = Rect2(((gx + ox) * TILE) % 256, ((gy + oy) * TILE) % 256, TILE, TILE)
				grate.modulate = Color(0.92, 0.88, 0.82, 1)
				layer.add_child(grate)
	for y: int in ROWS:
		for x: int in COLS:
			if not mask[y][x] or rng.randf() >= 0.12:
				continue
			var stain: Polygon2D = Polygon2D.new()
			stain.color = Color(0.04, 0.03, 0.02, 0.28)
			var cx: float = x * TILE + rng.randf_range(16, 48)
			var cy: float = y * TILE + rng.randf_range(16, 48)
			stain.polygon = PackedVector2Array([
				Vector2(cx - 14, cy - 6), Vector2(cx + 16, cy - 8),
				Vector2(cx + 12, cy + 10), Vector2(cx - 10, cy + 8),
			])
			layer.add_child(stain)
	# Cracked plates near the edges so wear reads as part of the same floor.
	for _j: int in rng.randi_range(3, 6):
		var cx2: int = rng.randi_range(1, COLS - 2)
		var cy2: int = rng.randi_range(1, ROWS - 2)
		if not mask[cy2][cx2]:
			continue
		var crack: Sprite2D = Sprite2D.new()
		crack.texture = FLOOR_CRACKED
		crack.centered = false
		crack.position = Vector2(cx2 * TILE, cy2 * TILE)
		crack.region_enabled = true
		crack.region_rect = Rect2((cx2 * TILE) % 256, (cy2 * TILE) % 256, TILE, TILE)
		crack.modulate = Color(0.9, 0.86, 0.8, 0.85)
		layer.add_child(crack)


static func _draw_walls(room: Room, mask: Array, _open: Array[Vector2i]) -> void:
	var layer: Node2D = room.get_node("WallVisuals")
	for y: int in ROWS:
		for x: int in COLS:
			if mask[y][x]:
				continue
			var rect: Polygon2D = Polygon2D.new()
			var px: float = float(x * TILE)
			var py: float = float(y * TILE)
			rect.polygon = PackedVector2Array([
				Vector2(px, py), Vector2(px + TILE, py),
				Vector2(px + TILE, py + TILE), Vector2(px, py + TILE),
			])
			rect.color = Color(WALL_METAL.r, WALL_METAL.g, WALL_METAL.b, 0.42) if _is_outer(x, y) else Color(0.08, 0.06, 0.05, 0.22)
			layer.add_child(rect)
			_draw_wall_edges(layer, mask, x, y)
	var rim: Line2D = Line2D.new()
	rim.points = PackedVector2Array([Vector2(1, 1), Vector2(ROOM_SIZE.x - 1, 1), Vector2(ROOM_SIZE.x - 1, ROOM_SIZE.y - 1), Vector2(1, ROOM_SIZE.y - 1)])
	rim.closed = true
	rim.width = 3.0
	rim.default_color = Color(0.05, 0.04, 0.03, 1)
	layer.add_child(rim)


static func _draw_wall_edges(layer: Node2D, mask: Array, x: int, y: int) -> void:
	var px: float = float(x * TILE)
	var py: float = float(y * TILE)
	var edges: Array[PackedVector2Array] = []
	if _walkable(mask, x, y - 1):
		edges.append(PackedVector2Array([Vector2(px, py), Vector2(px + TILE, py)]))
	if _walkable(mask, x, y + 1):
		edges.append(PackedVector2Array([Vector2(px, py + TILE), Vector2(px + TILE, py + TILE)]))
	if _walkable(mask, x - 1, y):
		edges.append(PackedVector2Array([Vector2(px, py), Vector2(px, py + TILE)]))
	if _walkable(mask, x + 1, y):
		edges.append(PackedVector2Array([Vector2(px + TILE, py), Vector2(px + TILE, py + TILE)]))
	for points: PackedVector2Array in edges:
		var glow: Line2D = Line2D.new()
		glow.points = points
		glow.width = 8.0
		glow.default_color = Color(ORANGE.r, ORANGE.g, ORANGE.b, 0.16)
		layer.add_child(glow)
		var edge: Line2D = Line2D.new()
		edge.points = points
		edge.width = 2.5
		edge.default_color = ORANGE
		layer.add_child(edge)
		var lip: Line2D = Line2D.new()
		lip.points = points
		lip.width = 1.0
		lip.default_color = WALL_EDGE
		layer.add_child(lip)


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


static func _place_lights(room: Room, mask: Array, kind: String, rng: RandomNumberGenerator) -> void:
	var lights: Node2D = room.get_node("Lights")
	var ambient: CanvasModulate = CanvasModulate.new()
	ambient.color = Color(0.70, 0.62, 0.54, 1) if kind == "combat" or kind == "boss" else Color(0.78, 0.70, 0.60, 1)
	lights.add_child(ambient)

	var spots: Array[Vector2] = [
		Vector2(180, 140), Vector2(972, 140), Vector2(180, 564), Vector2(972, 564), Vector2(576, 352)
	]
	if kind == "shop" or kind == "item":
		spots.append(Vector2(576, 250))
	for spot: Vector2 in spots:
		if not _point_on_floor(mask, spot) and spot != Vector2(576, 352):
			continue
		_add_lamp(lights, spot, 1.15 if kind != "combat" else 0.95, rng)
	# A couple of weaker wreck lights so the yard is not evenly lit.
	for _i: int in 2:
		var extra: Vector2 = Vector2(rng.randf_range(220, 930), rng.randf_range(180, 520))
		if _point_on_floor(mask, extra):
			_add_lamp(lights, extra, 0.55, rng)


static func _add_lamp(parent: Node2D, pos: Vector2, energy: float, rng: RandomNumberGenerator) -> void:
	var lamp: PointLight2D = PointLight2D.new()
	lamp.texture = _light_texture()
	lamp.position = pos
	lamp.color = Color(1.0, 0.58 + rng.randf() * 0.08, 0.22, 1)
	lamp.energy = energy
	lamp.texture_scale = 2.4
	parent.add_child(lamp)
	var bulb: Polygon2D = Polygon2D.new()
	bulb.position = pos
	bulb.color = Color(1.0, 0.62, 0.22, 0.9)
	bulb.polygon = PackedVector2Array([
		Vector2(-4, -4), Vector2(4, -4), Vector2(4, 4), Vector2(-4, 4)
	])
	parent.add_child(bulb)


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
		var slots: Array[Vector2] = _pick_row(mask, blocked, 3, 176.0)
		room.set_meta("offer_slots", slots)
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
		_try_place_breakable(room, mask, blocked, TIRE_SCENE, Vector2(48, 48), rng)

	var crate_count: int = rng.randi_range(1, 3)
	for _i: int in crate_count:
		_try_place_breakable(room, mask, blocked, CRATE_SCENE, Vector2(46, 46), rng)

	var prop_count: int = rng.randi_range(2, 4)
	for _i: int in prop_count:
		_try_place_solid_scrap(room, mask, blocked, rng)

	_place_flat_dressing(room, mask, rng)

	if room.get_node("Breakables").get_child_count() == 0:
		_force_breakable(room, mask, reserved, TIRE_SCENE, Vector2(48, 48))
	if not _paths_clear(mask, _solid_rects(room, reserved), open):
		_strip_blockers(room, mask, reserved, open)
	if room.get_node("Breakables").get_child_count() == 0:
		_force_breakable(room, mask, reserved, TIRE_SCENE, Vector2(48, 48))
	if room.get_node("Obstacles").get_child_count() == 0 or not _has_car(room):
		_force_car(room, mask, reserved, blocked)
	blocked = _solid_rects(room, reserved)

	_place_enemies(room, mask, blocked, kind, rng)


static func _place_special_dressing(room: Room, mask: Array, blocked: Array[Rect2], rng: RandomNumberGenerator) -> void:
	_try_place_solid_scrap(room, mask, blocked, rng)
	_place_flat_dressing(room, mask, rng)


static func _car_variants() -> Array[Dictionary]:
	return [
		{"tex": CAR_CHASSIS, "size": Vector2(196, 78), "radius": 0.0},
		{"tex": CAR_VAN, "size": Vector2(188, 80), "radius": 0.0},
		{"tex": CAR_CAB, "size": Vector2(74, 148), "radius": 0.0},
		{"tex": CAR_FLIPPED, "size": Vector2(192, 84), "radius": 0.0},
	]


static func _try_place_car(room: Room, mask: Array, blocked: Array[Rect2], rng: RandomNumberGenerator) -> bool:
	var variants: Array[Dictionary] = _car_variants()
	var variant: Dictionary = variants[rng.randi_range(0, variants.size() - 1)]
	var size: Vector2 = variant["size"]
	var spot: Vector2 = _find_spot(mask, blocked, size, 36.0, rng)
	if spot == Vector2.INF:
		return false
	_spawn_car(room, variant, spot, rng.randf() >= 0.7)
	blocked.append(Rect2(spot - size * 0.5, size).grow(18.0))
	return true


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
	var variant: Dictionary = _car_variants()[0]
	var size: Vector2 = variant["size"]
	var spots: Array[Vector2] = _open_points(mask, reserved, 36.0)
	for spot: Vector2 in spots:
		if _area_on_floor(mask, spot, size) and not _near_door(spot) and not _hits_blocked(spot, size, blocked):
			_spawn_car(room, variant, spot, false)
			blocked.append(Rect2(spot - size * 0.5, size).grow(18.0))
			return


static func _spawn_car(room: Room, variant: Dictionary, spot: Vector2, flip: bool) -> void:
	var prop: ScrapProp = PROP_SCENE.instantiate() as ScrapProp
	prop.position = spot
	prop.rotation = PI if flip else 0.0
	room.get_node("Obstacles").add_child(prop)
	prop.setup(variant["tex"], variant["size"])


static func _try_place_solid_scrap(room: Room, mask: Array, blocked: Array[Rect2], rng: RandomNumberGenerator) -> void:
	var variants: Array[Dictionary] = [
		{"tex": BARREL, "size": Vector2(36, 36), "radius": 16.0},
		{"tex": ENGINE, "size": Vector2(62, 48), "radius": 0.0},
		{"tex": PANEL, "size": Vector2(68, 52), "radius": 0.0},
	]
	var variant: Dictionary = variants[rng.randi_range(0, variants.size() - 1)]
	var size: Vector2 = variant["size"]
	var spot: Vector2 = _find_spot(mask, blocked, size, 28.0, rng)
	if spot == Vector2.INF:
		return
	var prop: ScrapProp = PROP_SCENE.instantiate() as ScrapProp
	prop.position = spot
	if rng.randf() < 0.5:
		prop.rotation = rng.randf_range(-0.25, 0.25)
	room.get_node("Obstacles").add_child(prop)
	prop.setup(variant["tex"], size, float(variant["radius"]))
	blocked.append(Rect2(spot - size * 0.5, size).grow(14.0))


static func _try_place_breakable(room: Room, mask: Array, blocked: Array[Rect2], scene: PackedScene, size: Vector2, rng: RandomNumberGenerator) -> void:
	var spot: Vector2 = _find_spot(mask, blocked, size, 28.0, rng)
	if spot == Vector2.INF:
		return
	var node: Node2D = scene.instantiate() as Node2D
	node.position = spot
	room.get_node("Breakables").add_child(node)
	blocked.append(Rect2(spot - size * 0.5, size).grow(14.0))


static func _place_flat_dressing(room: Room, mask: Array, rng: RandomNumberGenerator) -> void:
	var layer: Node2D = room.get_node("Dressing")
	for _i: int in rng.randi_range(3, 7):
		var spot: Vector2 = Vector2(rng.randf_range(120, 1030), rng.randf_range(120, 580))
		if not _point_on_floor(mask, spot):
			continue
		if _near_door(spot):
			continue
		var tire: Sprite2D = Sprite2D.new()
		tire.texture = LOOSE_TIRE
		tire.position = spot
		tire.rotation = rng.randf() * TAU
		tire.modulate = Color(0.85, 0.82, 0.78, 1)
		layer.add_child(tire)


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
		blocked.append(Rect2(child.position - Vector2(50, 50), Vector2(100, 100)))
	for child: Node2D in room.get_node("Breakables").get_children():
		blocked.append(Rect2(child.position - Vector2(30, 30), Vector2(60, 60)))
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
			blocked.append(Rect2(child.position - Vector2(50, 50), Vector2(100, 100)))
		for child: Node2D in breakables.get_children():
			blocked.append(Rect2(child.position - Vector2(30, 30), Vector2(60, 60)))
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
			if not mask[y][x]:
				continue
			var spot: Vector2 = Vector2(x * TILE + 32, y * TILE + 32)
			if _near_door(spot) or _hits_blocked(spot, Vector2(24, 24), blocked):
				continue
			points.append(spot)
	return points


static func _area_on_floor(mask: Array, spot: Vector2, size: Vector2) -> bool:
	var half: Vector2 = size * 0.5
	var samples: Array[Vector2] = [
		spot, spot + Vector2(-half.x, -half.y), spot + Vector2(half.x, -half.y),
		spot + Vector2(-half.x, half.y), spot + Vector2(half.x, half.y),
	]
	for sample: Vector2 in samples:
		if not _point_on_floor(mask, sample):
			return false
	return true


static func _point_on_floor(mask: Array, spot: Vector2) -> bool:
	var x: int = int(floor(spot.x / TILE))
	var y: int = int(floor(spot.y / TILE))
	return _walkable(mask, x, y)


static func _walkable(mask: Array, x: int, y: int) -> bool:
	if x < 0 or y < 0 or x >= COLS or y >= ROWS:
		return false
	return mask[y][x]


static func _is_outer(x: int, y: int) -> bool:
	return x == 0 or y == 0 or x == COLS - 1 or y == ROWS - 1


static func _near_door(spot: Vector2) -> bool:
	var doors: Array[Vector2] = [Vector2(576, 90), Vector2(576, 614), Vector2(110, 384), Vector2(1042, 384)]
	for door: Vector2 in doors:
		if spot.distance_to(door) < 100.0:
			return true
	return false


static func _hits_blocked(spot: Vector2, size: Vector2, blocked: Array[Rect2]) -> bool:
	var rect: Rect2 = Rect2(spot - size * 0.5, size)
	for other: Rect2 in blocked:
		if rect.intersects(other):
			return true
	return false
