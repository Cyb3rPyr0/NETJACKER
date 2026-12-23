class_name ScrapyardBuilder
extends RefCounted
## Builds one scrapyard room from a tile mask: floor, holes, backdrop, walls, lights,
## cars and other scrap. Collision is made from the same mask as the art.

const TILE: int = 64
const COLS: int = 18
const ROWS: int = 11
const ROOM_SIZE: Vector2 = Vector2(1152, 704)
const DOOR_SCENE: PackedScene = preload("res://scenes/rooms/scrapyard_door.tscn")
const PROP_SCENE: PackedScene = preload("res://scenes/world/scrap_prop.tscn")
const CRATE_SCENE: PackedScene = preload("res://scenes/world/scrap_crate.tscn")
const OIL_BARREL_SCENE: PackedScene = preload("res://scenes/world/oil_barrel.tscn")
const OIL_SLICK_SCENE: PackedScene = preload("res://scenes/world/oil_slick.tscn")
const SPIDER: PackedScene = preload("res://scenes/enemies/basic_enemy.tscn")
const DRONE: PackedScene = preload("res://scenes/enemies/shooter_enemy.tscn")
const CHARGER: PackedScene = preload("res://scenes/enemies/charger_enemy.tscn")
const BOSS: PackedScene = preload("res://scenes/enemies/boss_enemy.tscn")

const ROOM_PLATE: Texture2D = preload("res://assets/sprites/scrapyard/room_plate.jpg")
const ROOM_NORMAL: Texture2D = preload("res://assets/sprites/scrapyard/room_plate_normal.png")
const PAINTED_SIZE: Vector2 = Vector2(1280, 720)
const PAINTED_FROM: Vector2 = Vector2(1280.0 / 1152.0, 720.0 / 704.0)
const FLOOR_ATLAS: Texture2D = preload("res://assets/sprites/scrapyard/floor_atlas.png")
const FLOOR_SLOTS: Array[Texture2D] = [
	preload("res://assets/sprites/scrapyard/floor_slot_crack.png"),
	preload("res://assets/sprites/scrapyard/floor_slot_stain.png"),
	preload("res://assets/sprites/scrapyard/floor_slot_rivet.png"),
]
const OUTER_ATLAS: Texture2D = preload("res://assets/sprites/scrapyard/outer_atlas.png")
const BACKDROP: Texture2D = preload("res://assets/sprites/scrapyard/backdrop_scrap.png")
const WALL_NORTH: Texture2D = preload("res://assets/sprites/scrapyard/wall_north.png")
const WALL_SOUTH: Texture2D = preload("res://assets/sprites/scrapyard/wall_south.png")
const WALL_EAST: Texture2D = preload("res://assets/sprites/scrapyard/wall_east.png")
const WALL_WEST: Texture2D = preload("res://assets/sprites/scrapyard/wall_west.png")
const CAR_SEDAN: Texture2D = preload("res://assets/sprites/scrapyard/car_sedan.png")
const CAR_VAN: Texture2D = preload("res://assets/sprites/scrapyard/car_van.png")
const CAR_PICKUP: Texture2D = preload("res://assets/sprites/scrapyard/car_pickup.png")
const CAR_CHASSIS: Texture2D = preload("res://assets/sprites/scrapyard/car_chassis.png")
const CAR_FLIPPED: Texture2D = preload("res://assets/sprites/scrapyard/car_flipped.png")
const CAMPER_VAN: Texture2D = preload("res://assets/sprites/scrapyard/shop_camper_van.png")
const SHOP_DEALER: Texture2D = preload("res://assets/sprites/scrapyard/shop_dealer.png")
const FLOOR_HOLE: Texture2D = preload("res://assets/sprites/scrapyard/floor_hole.png")
const BARREL: Texture2D = preload("res://assets/sprites/scrapyard/barrel.png")
const BARREL_DENTED: Texture2D = preload("res://assets/sprites/scrapyard/barrel_dented.png")
const ENGINE: Texture2D = preload("res://assets/sprites/scrapyard/engine_block.png")
const ENGINE_WRECK: Texture2D = preload("res://assets/sprites/scrapyard/engine_wreck.png")
const CANISTER: Texture2D = preload("res://assets/sprites/scrapyard/canister.png")
const CRATE_OPEN: Texture2D = preload("res://assets/sprites/scrapyard/scrap_crate_open.png")
const GEAR: Texture2D = preload("res://assets/sprites/scrapyard/gear.png")
const PIPES: Texture2D = preload("res://assets/sprites/scrapyard/pipes.png")
const SCRAP_PILE: Texture2D = preload("res://assets/sprites/scrapyard/scrap_pile.png")
const FALLEN_BARREL: Texture2D = preload("res://assets/sprites/scrapyard/barrel_fallen.png")
const FACTORY_PRESS: Texture2D = preload("res://assets/sprites/scrapyard/factory_press.png")
const FACTORY_FURNACE: Texture2D = preload("res://assets/sprites/scrapyard/factory_furnace.png")
const FACTORY_TANK: Texture2D = preload("res://assets/sprites/scrapyard/factory_tank.png")
const FACTORY_CONVEYOR: Texture2D = preload("res://assets/sprites/scrapyard/factory_conveyor.png")
const FACTORY_CABINET: Texture2D = preload("res://assets/sprites/scrapyard/factory_cabinet.png")
const FACTORY_GENERATOR: Texture2D = preload("res://assets/sprites/scrapyard/factory_generator.png")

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
	var hole_origins: Array[Vector2i] = []
	if kind == "combat" or kind == "boss":
		hole_origins = _carve_holes(mask, open, rng, shape)

	room.set_meta("scrap_mask", mask)
	room.set_meta("hole_origins", hole_origins)
	room.set_meta("scrap_kind", kind)
	room.set_meta("scrap_shape", shape)
	room.set_meta("scrap_open", open)
	room.set_meta("is_start_room", is_start)

	if kind == "combat" or kind == "boss" or kind == "shop" or kind == "item":
		_build_painted_room(room, mask, open, is_start, rng, kind)
		return

	_draw_backdrop(room)
	_draw_floor(room, mask, rng)
	_draw_holes(room, mask)
	_draw_walls(room, mask, open, rng)
	_build_collision(room, mask)
	_place_doors(room)
	_place_lights(room)
	_place_contents(room, mask, kind, open, is_start, rng)
	_place_spawn(room, mask, open, is_start)


## One painted combat room. Collision follows the plate. A few breakables only.
static func _build_painted_room(room: Room, mask: Array, open: Array[Vector2i], is_start: bool, rng: RandomNumberGenerator, kind: String) -> void:
	for y: int in ROWS:
		for x: int in COLS:
			mask[y][x] = x > 0 and y > 0 and x < COLS - 1 and y < ROWS - 1
	room.size = PAINTED_SIZE
	room.set_meta("scrap_mask", mask)
	room.set_meta("hole_origins", [])
	room.set_meta("painted_room", true)

	var floor_layer: Node2D = room.get_node("FloorLayer")
	var canvas: CanvasTexture = CanvasTexture.new()
	canvas.diffuse_texture = ROOM_PLATE
	canvas.normal_texture = ROOM_NORMAL
	var plate: Sprite2D = Sprite2D.new()
	plate.texture = canvas
	plate.centered = false
	plate.scale = Vector2(PAINTED_SIZE.x / float(ROOM_PLATE.get_width()), PAINTED_SIZE.y / float(ROOM_PLATE.get_height()))
	floor_layer.add_child(plate)

	var walls: StaticBody2D = room.get_node("Walls")
	walls.collision_layer = 1
	walls.collision_mask = 0
	_add_painted_walls(walls, open)
	_add_painted_solids(walls)
	_mark_painted_holes(room)
	_add_painted_pit(room)
	_scale_painted_body(walls)
	_scale_painted_body(room.get_node("Pits"))
	_scale_painted_markers(room.get_node("Holes"))

	_place_doors(room)
	_place_painted_lights(room)
	var blocked: Array[Rect2] = [
		Rect2(110, 80, 140, 180),
		Rect2(250, 60, 310, 150),
		Rect2(560, 45, 480, 160),
		Rect2(240, 200, 270, 180),
		Rect2(300, 350, 100, 90),
		Rect2(500, 310, 110, 100),
		Rect2(400, 310, 110, 90),
		Rect2(110, 370, 160, 140),
		Rect2(350, 460, 120, 150),
		Rect2(720, 460, 190, 140),
		Rect2(870, 250, 140, 150),
		Rect2(930, 400, 160, 140),
		Rect2(490, 390, 170, 90),
	]
	if kind == "shop":
		room.set_meta("offer_slots", [_plate_point(Vector2(470, 500)), _plate_point(Vector2(620, 520)), _plate_point(Vector2(770, 500))])
		_place_painted_shop(room)
	elif kind == "item":
		room.set_meta("choice_slots", [_plate_point(Vector2(500, 500)), _plate_point(Vector2(680, 500))])
	elif not is_start:
		var crate: Node2D = CRATE_SCENE.instantiate() as Node2D
		crate.position = _plate_point(Vector2(700, 430))
		room.get_node("Breakables").add_child(crate)
		var barrel: Node2D = OIL_BARREL_SCENE.instantiate() as Node2D
		barrel.name = "OilBarrel"
		barrel.position = _plate_point(Vector2(640, 300))
		room.get_node("Breakables").add_child(barrel)
		blocked.append(Rect2(670, 400, 60, 60))
		blocked.append(Rect2(615, 275, 50, 50))
		blocked = _plate_rects(blocked)
		if kind == "boss":
			_place_painted_boss(room, blocked, rng)
		else:
			_place_painted_enemies(room, blocked, rng)
	elif kind != "shop" and kind != "item":
		blocked = _plate_rects(blocked)

	var spawn: Marker2D = room.get_node("PlayerSpawn")
	spawn.position = _plate_point(Vector2(576, 430))


static func _plate_point(point: Vector2) -> Vector2:
	return Vector2(point.x * PAINTED_FROM.x, point.y * PAINTED_FROM.y)


static func _plate_rects(rects: Array[Rect2]) -> Array[Rect2]:
	var scaled: Array[Rect2] = []
	for rect: Rect2 in rects:
		scaled.append(Rect2(_plate_point(rect.position), Vector2(rect.size.x * PAINTED_FROM.x, rect.size.y * PAINTED_FROM.y)))
	return scaled


static func _scale_painted_markers(holes: Node2D) -> void:
	for child: Node in holes.get_children():
		var marker: Node2D = child as Node2D
		if marker != null:
			marker.position = _plate_point(marker.position)


static func _scale_painted_body(body: Node) -> void:
	if body == null:
		return
	for child: Node in body.get_children():
		var shape: CollisionShape2D = child as CollisionShape2D
		if shape != null:
			shape.position = _plate_point(shape.position)
			var circle: CircleShape2D = shape.shape as CircleShape2D
			if circle != null:
				circle.radius *= (PAINTED_FROM.x + PAINTED_FROM.y) * 0.5
			var box: RectangleShape2D = shape.shape as RectangleShape2D
			if box != null:
				box.size = Vector2(box.size.x * PAINTED_FROM.x, box.size.y * PAINTED_FROM.y)
			continue
		var poly: CollisionPolygon2D = child as CollisionPolygon2D
		if poly == null:
			continue
		var points: PackedVector2Array = poly.polygon
		for i: int in points.size():
			points[i] = _plate_point(points[i])
		poly.polygon = points


static func _add_painted_solids(walls: StaticBody2D) -> void:
	_add_wall_circle(walls, Vector2(348.8, 396.0), 38.0)
	_add_wall_circle(walls, Vector2(562.5, 356.9), 45.0)
	_add_wall_poly(walls, PackedVector2Array([
		Vector2(247.5, 249.3), Vector2(306.0, 210.2), Vector2(450.0, 220.0), Vector2(499.5, 268.9),
		Vector2(490.5, 337.3), Vector2(423.0, 366.7), Vector2(306.0, 356.9), Vector2(247.5, 312.9),
	]))
	_add_wall_poly(walls, PackedVector2Array([
		Vector2(270.0, 68.4), Vector2(504.0, 63.6), Vector2(549.0, 117.3), Vector2(540.0, 180.9),
		Vector2(423.0, 195.6), Vector2(279.0, 180.9), Vector2(256.5, 117.3),
	]))
	_add_wall_poly(walls, PackedVector2Array([
		Vector2(130.5, 92.9), Vector2(225.0, 88.0), Vector2(243.0, 171.1), Vector2(220.5, 244.4),
		Vector2(144.0, 249.3), Vector2(117.0, 185.8),
	]))
	_add_wall_poly(walls, PackedVector2Array([
		Vector2(648.0, 53.8), Vector2(1008.0, 48.9), Vector2(1030.5, 141.8), Vector2(990.0, 190.7),
		Vector2(648.0, 195.6), Vector2(648.0, 136.9),
	]))
	_add_wall_poly(walls, PackedVector2Array([
		Vector2(958.5, 420.4), Vector2(1048.5, 415.6), Vector2(1075.5, 479.1), Vector2(1026.0, 523.1),
		Vector2(954.0, 508.4), Vector2(940.5, 459.6),
	]))
	_add_wall_poly(walls, PackedVector2Array([
		Vector2(423.0, 322.7), Vector2(490.5, 317.8), Vector2(504.0, 361.8), Vector2(468.0, 391.1),
		Vector2(418.5, 376.4),
	]))


static func _add_painted_pit(room: Room) -> void:
	var pits: StaticBody2D = _pit_body(room)
	_add_wall_poly(pits, PackedVector2Array([
		Vector2(139.5, 438.0), Vector2(151.2, 413.6), Vector2(151.2, 393.1), Vector2(152.1, 392.1),
		Vector2(175.5, 380.4), Vector2(196.2, 374.5), Vector2(197.1, 375.5), Vector2(219.6, 398.0),
		Vector2(245.7, 396.0), Vector2(252.0, 417.5), Vector2(256.5, 427.3), Vector2(252.0, 451.7),
		Vector2(227.7, 466.4), Vector2(220.5, 478.1), Vector2(218.7, 480.1), Vector2(203.4, 484.0),
		Vector2(186.3, 491.8), Vector2(166.5, 492.8), Vector2(152.1, 489.9), Vector2(137.7, 479.1),
		Vector2(112.5, 471.3), Vector2(120.6, 460.5),
	]))
	_add_wall_poly(pits, PackedVector2Array([
		Vector2(387.9, 540.7), Vector2(387.9, 527.0), Vector2(386.1, 518.2), Vector2(392.4, 514.3),
		Vector2(402.3, 489.9), Vector2(417.6, 488.9), Vector2(435.6, 476.2), Vector2(448.2, 477.2),
		Vector2(440.1, 522.1), Vector2(450.9, 526.0), Vector2(448.2, 530.9), Vector2(442.8, 545.6),
		Vector2(438.3, 560.3), Vector2(438.3, 571.0), Vector2(427.5, 580.8), Vector2(426.6, 580.8),
		Vector2(403.2, 605.2), Vector2(401.4, 606.2), Vector2(376.2, 587.6), Vector2(364.5, 576.9),
		Vector2(363.6, 575.9), Vector2(366.3, 556.4),
	]))
	_add_wall_poly(pits, PackedVector2Array([
		Vector2(739.8, 519.2), Vector2(747.9, 513.3), Vector2(774.0, 492.8), Vector2(794.7, 479.1),
		Vector2(794.7, 478.1), Vector2(818.1, 482.0), Vector2(828.9, 485.0), Vector2(843.3, 490.8),
		Vector2(856.8, 498.7), Vector2(878.4, 515.3), Vector2(900.0, 530.0), Vector2(890.1, 544.6),
		Vector2(882.0, 557.3), Vector2(855.9, 574.9), Vector2(841.5, 580.8), Vector2(835.2, 583.7),
		Vector2(819.9, 578.8), Vector2(802.8, 583.7), Vector2(785.7, 585.7), Vector2(784.8, 579.8),
		Vector2(743.4, 562.2), Vector2(740.7, 557.3),
	]))
	_add_wall_poly(pits, PackedVector2Array([
		Vector2(900.9, 322.7), Vector2(897.3, 309.0), Vector2(907.2, 291.4), Vector2(907.2, 269.9),
		Vector2(914.4, 264.0), Vector2(946.8, 264.0), Vector2(957.6, 264.0), Vector2(974.7, 291.4),
		Vector2(977.4, 292.4), Vector2(982.8, 307.0), Vector2(982.8, 333.4), Vector2(988.2, 349.1),
		Vector2(990.9, 368.6), Vector2(992.7, 380.4), Vector2(975.6, 385.2), Vector2(963.9, 392.1),
		Vector2(936.9, 381.3), Vector2(930.6, 381.3), Vector2(915.3, 370.6), Vector2(895.5, 368.6),
		Vector2(895.5, 367.6), Vector2(888.3, 346.1),
	]))


static func _ellipse_points(center: Vector2, radii: Vector2, count: int = 14) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for i: int in count:
		var angle: float = TAU * float(i) / float(count)
		points.append(center + Vector2(cos(angle) * radii.x, sin(angle) * radii.y))
	return points


static func _mark_painted_holes(room: Room) -> void:
	var holes: Node2D = room.get_node("Holes")
	var spots: Array[Vector2] = [Vector2(186, 445), Vector2(410, 540), Vector2(823, 545), Vector2(947, 341)]
	for spot: Vector2 in spots:
		var marker: Node2D = Node2D.new()
		marker.position = spot
		holes.add_child(marker)


static func _add_wall_circle(walls: StaticBody2D, center: Vector2, radius: float) -> void:
	var shape: CollisionShape2D = CollisionShape2D.new()
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = radius
	shape.shape = circle
	shape.position = center
	walls.add_child(shape)


static func _add_wall_poly(walls: StaticBody2D, points: PackedVector2Array) -> void:
	var poly: CollisionPolygon2D = CollisionPolygon2D.new()
	poly.polygon = points
	walls.add_child(poly)


## Cut sharp corners so a circle sliding in on a diagonal does not catch.
static func _add_slide_poly(walls: StaticBody2D, points: PackedVector2Array, cut: float = 12.0) -> void:
	points = _convex_hull(points)
	var rounded: PackedVector2Array = PackedVector2Array()
	var count: int = points.size()
	for i: int in count:
		var prev: Vector2 = points[(i - 1 + count) % count]
		var cur: Vector2 = points[i]
		var nxt: Vector2 = points[(i + 1) % count]
		var back: float = minf(cut, cur.distance_to(prev) * 0.35)
		var fwd: float = minf(cut, cur.distance_to(nxt) * 0.35)
		rounded.append(cur + (prev - cur).normalized() * back)
		rounded.append(cur + (nxt - cur).normalized() * fwd)
	_add_wall_poly(walls, rounded)


static func _convex_hull(points: PackedVector2Array) -> PackedVector2Array:
	var pts: Array[Vector2] = []
	for point: Vector2 in points:
		pts.append(point)
	pts.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x or (a.x == b.x and a.y < b.y))
	var hull: Array[Vector2] = []
	for point: Vector2 in pts:
		while hull.size() >= 2 and (hull[-1] - hull[-2]).cross(point - hull[-1]) <= 0.0:
			hull.pop_back()
		hull.append(point)
	var lower_count: int = hull.size() + 1
	for i: int in range(pts.size() - 2, -1, -1):
		var point: Vector2 = pts[i]
		while hull.size() >= lower_count and (hull[-1] - hull[-2]).cross(point - hull[-1]) <= 0.0:
			hull.pop_back()
		hull.append(point)
	hull.pop_back()
	var out: PackedVector2Array = PackedVector2Array()
	for point: Vector2 in hull:
		out.append(point)
	return out


static func _add_wall_rect(walls: StaticBody2D, rect: Rect2) -> void:
	var shape: CollisionShape2D = CollisionShape2D.new()
	var box: RectangleShape2D = RectangleShape2D.new()
	box.size = rect.size
	shape.shape = box
	shape.position = rect.position + rect.size * 0.5
	walls.add_child(shape)


static func _add_painted_walls(walls: StaticBody2D, open: Array[Vector2i]) -> void:
	if open.has(Vector2i.UP):
		_add_wall_rect(walls, Rect2(0, 0, 486, 93))
		_add_wall_rect(walls, Rect2(666, 0, 486, 93))
	else:
		_add_wall_rect(walls, Rect2(0, 0, 1152, 93))
	if open.has(Vector2i.DOWN):
		_add_wall_rect(walls, Rect2(0, 596, 486, 108))
		_add_wall_rect(walls, Rect2(666, 596, 486, 108))
	else:
		_add_wall_rect(walls, Rect2(0, 596, 1152, 108))
	if open.has(Vector2i.LEFT):
		_add_wall_rect(walls, Rect2(0, 0, 81, 300))
		_add_wall_rect(walls, Rect2(0, 460, 81, 244))
	else:
		_add_wall_rect(walls, Rect2(0, 0, 81, 704))
	if open.has(Vector2i.RIGHT):
		_add_wall_rect(walls, Rect2(1071, 0, 81, 300))
		_add_wall_rect(walls, Rect2(1071, 460, 81, 244))
	else:
		_add_wall_rect(walls, Rect2(1071, 0, 81, 704))


static func reward_position(room: Room) -> Vector2:
	if room.has_meta("painted_room"):
		return _plate_point(Vector2(620, 500))
	var mask: Array = room.get_meta("scrap_mask", [])
	if mask.is_empty():
		return room.size * 0.5
	var open_spots: Array[Vector2] = _open_points(mask, [], 48.0)
	if open_spots.is_empty():
		return room.size * 0.5
	return open_spots[open_spots.size() / 2]


static func offer_slots(room: Room) -> Array[Vector2]:
	return _slots_from_meta(room, "offer_slots", [Vector2(400, 250), Vector2(576, 250), Vector2(752, 250)])


static func choice_slots(room: Room) -> Array[Vector2]:
	return _slots_from_meta(room, "choice_slots", [Vector2(456, 310), Vector2(696, 310)])


static func _slots_from_meta(room: Room, key: String, fallback: Array[Vector2]) -> Array[Vector2]:
	var slots: Array[Vector2] = []
	var raw: Variant = room.get_meta(key, [])
	if raw is Array:
		for slot: Variant in raw:
			if slot is Vector2:
				slots.append(slot)
	if slots.is_empty():
		return fallback
	return slots


static func _ensure_nodes(room: Room) -> void:
	_ensure(room, "Backdrop", Node2D.new())
	_ensure(room, "FloorLayer", Node2D.new())
	_ensure(room, "Holes", Node2D.new())
	var floor_layer: Node = room.get_node("FloorLayer")
	var holes_layer: Node = room.get_node("Holes")
	room.move_child(holes_layer, floor_layer.get_index() + 1)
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
	for node_name: String in ["Backdrop", "FloorLayer", "Holes", "WallVisuals", "Walls", "Pits", "Doors", "Obstacles", "Breakables", "Dressing", "Lights", "Enemies"]:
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


## Cut 2x2 pits into the floor. Collision uses the same mask, so holes cannot be walked through.
static func _carve_holes(mask: Array, open: Array[Vector2i], rng: RandomNumberGenerator, shape: String) -> Array[Vector2i]:
	var target: int = 1 if shape in ["small", "hall", "notch"] else rng.randi_range(2, 3)
	var carved: int = 0
	var origins: Array[Vector2i] = []
	for _attempt: int in 40:
		if carved >= target:
			break
		var x: int = rng.randi_range(3, COLS - 5)
		var y: int = rng.randi_range(3, ROWS - 5)
		if not _can_carve_hole(mask, open, x, y):
			continue
		var before: Array = _copy_mask(mask)
		mask[y][x] = false
		mask[y][x + 1] = false
		mask[y + 1][x] = false
		mask[y + 1][x + 1] = false
		if _mask_connects_doors(mask, open):
			carved += 1
			origins.append(Vector2i(x, y))
		else:
			_restore_mask(mask, before)
	# Always leave at least one hole so the room matches the approved concept.
	if carved == 0:
		for y: int in range(3, ROWS - 4):
			for x: int in range(3, COLS - 4):
				if not _can_carve_hole(mask, open, x, y):
					continue
				mask[y][x] = false
				mask[y][x + 1] = false
				mask[y + 1][x] = false
				mask[y + 1][x + 1] = false
				if _mask_connects_doors(mask, open):
					origins.append(Vector2i(x, y))
					return origins
				mask[y][x] = true
				mask[y][x + 1] = true
				mask[y + 1][x] = true
				mask[y + 1][x + 1] = true
	return origins


static func _can_carve_hole(mask: Array, open: Array[Vector2i], x: int, y: int) -> bool:
	for oy: int in 2:
		for ox: int in 2:
			if not _walkable(mask, x + ox, y + oy):
				return false
			if _is_door_opening(open, x + ox, y + oy):
				return false
			var center: Vector2 = Vector2((x + ox) * TILE + TILE * 0.5, (y + oy) * TILE + TILE * 0.5)
			if _near_door(center):
				return false
	# Keep a one-tile walkable rim so a hole is not glued to a wall or another hole.
	for oy: int in range(-1, 3):
		for ox: int in range(-1, 3):
			if ox >= 0 and ox <= 1 and oy >= 0 and oy <= 1:
				continue
			if not _walkable(mask, x + ox, y + oy):
				return false
	return true


static func _copy_mask(mask: Array) -> Array:
	var copy: Array = []
	for row: Array in mask:
		copy.append(row.duplicate())
	return copy


static func _restore_mask(mask: Array, before: Array) -> void:
	for y: int in mask.size():
		for x: int in mask[y].size():
			mask[y][x] = before[y][x]


static func _draw_holes(room: Room, _mask: Array) -> void:
	var layer: Node2D = room.get_node("Holes")
	var origins: Array = room.get_meta("hole_origins", [])
	var count: int = 0
	for origin: Variant in origins:
		var cell: Vector2i = origin as Vector2i
		var hole: Sprite2D = Sprite2D.new()
		hole.name = "Hole"
		hole.texture = FLOOR_HOLE
		hole.centered = true
		hole.position = Vector2(cell.x * TILE + TILE, cell.y * TILE + TILE)
		hole.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		layer.add_child(hole)
		var underglow: PointLight2D = PointLight2D.new()
		underglow.name = "HoleLight"
		underglow.texture = _light_texture()
		underglow.color = Color(1.0, 0.42, 0.12, 1)
		underglow.energy = 1.05
		underglow.texture_scale = 1.15
		hole.add_child(underglow)
		count += 1
	room.set_meta("hole_count", count)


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
	room.set_meta("floor_atlas_path", FLOOR_ATLAS.resource_path)
	# Fill the whole room first so cut-away corners are worn scrapyard ground,
	# not empty black space.
	for y: int in ROWS:
		for x: int in COLS:
			_stamp_region(layer, OUTER_ATLAS, x, y)
	var hole_origins: Array = room.get_meta("hole_origins", [])
	for y: int in ROWS:
		for x: int in COLS:
			# Keep the metal floor under a pit so the hole sits in the room,
			# not on a dark square of outer ground.
			if mask[y][x] or _cell_in_hole(hole_origins, x, y):
				_stamp_region(layer, FLOOR_ATLAS, x, y)
	_stamp_floor_slots(layer, mask, rng, hole_origins)


## Extra 64px tiles sit in the restored floor so rooms differ without swapping the whole texture.
static func _stamp_floor_slots(layer: Node2D, mask: Array, rng: RandomNumberGenerator, hole_origins: Array) -> void:
	var placed: int = 0
	var target: int = rng.randi_range(6, 12)
	for _attempt: int in 40:
		if placed >= target:
			break
		var x: int = rng.randi_range(2, COLS - 3)
		var y: int = rng.randi_range(2, ROWS - 3)
		if not mask[y][x] or _cell_in_hole(hole_origins, x, y):
			continue
		var texture: Texture2D = FLOOR_SLOTS[rng.randi_range(0, FLOOR_SLOTS.size() - 1)]
		var tile: Sprite2D = Sprite2D.new()
		tile.name = "FloorSlot"
		tile.texture = texture
		tile.centered = false
		tile.position = Vector2(x * TILE, y * TILE)
		tile.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		layer.add_child(tile)
		placed += 1
	layer.set_meta("floor_slot_count", placed)


static func _draw_walls(room: Room, mask: Array, open: Array[Vector2i], rng: RandomNumberGenerator) -> void:
	var layer: Node2D = room.get_node("WallVisuals")
	var hole_origins: Array = room.get_meta("hole_origins", [])
	for y: int in ROWS:
		for x: int in COLS:
			if not mask[y][x]:
				continue
			# Hole cells are pits, not walls. Wall strips on those edges hid the broken floor.
			var north: bool = _solid_side(mask, open, x, y - 1, hole_origins)
			var south: bool = _solid_side(mask, open, x, y + 1, hole_origins)
			var west: bool = _solid_side(mask, open, x - 1, y, hole_origins)
			var east: bool = _solid_side(mask, open, x + 1, y, hole_origins)
			# Every exposed edge is a straight tile-aligned run, including corners.
			if north:
				_stamp_straight_wall(layer, WALL_NORTH, x, y, "north")
			if south:
				_stamp_straight_wall(layer, WALL_SOUTH, x, y, "south")
			if west:
				_stamp_straight_wall(layer, WALL_WEST, x, y, "west")
			if east:
				_stamp_straight_wall(layer, WALL_EAST, x, y, "east")
	_stamp_wall_details(layer, mask, open, rng, hole_origins)


static func _stamp_straight_wall(layer: Node2D, texture: Texture2D, x: int, y: int, facing: String) -> void:
	var scale: Vector2 = Vector2.ONE
	var size: Vector2 = Vector2(texture.get_width(), texture.get_height())
	var pos: Vector2 = Vector2(x * TILE, y * TILE)
	if facing == "north" or facing == "south":
		scale.x = float(TILE) / float(texture.get_width())
		size = Vector2(TILE, texture.get_height())
		pos.x = float(x * TILE)
		# Sit the strip on the wall tile, flush with the floor edge.
		pos.y = float(y * TILE) - size.y if facing == "north" else float(y * TILE + TILE)
	else:
		scale.y = float(TILE) / float(texture.get_height())
		size = Vector2(texture.get_width(), TILE)
		pos.y = float(y * TILE)
		pos.x = float(x * TILE) - size.x if facing == "west" else float(x * TILE + TILE)
	_stamp_wall_sprite(layer, texture, pos, size, scale, facing)


static func _stamp_wall_sprite(layer: Node2D, texture: Texture2D, pos: Vector2, size: Vector2, scale: Vector2, facing: String) -> void:
	pos.x = clampf(pos.x, 0.0, ROOM_SIZE.x - size.x)
	pos.y = clampf(pos.y, 0.0, ROOM_SIZE.y - size.y)
	var sprite: Sprite2D = Sprite2D.new()
	sprite.texture = texture
	sprite.centered = false
	sprite.position = pos
	sprite.scale = scale
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	sprite.modulate = ScrapyardLight.wall_modulate(facing if facing in ["north", "south", "east", "west"] else "north")
	layer.add_child(sprite)
	var occluder: LightOccluder2D = ScrapyardLight.make_occluder(size)
	occluder.position = pos + size * 0.5
	layer.add_child(occluder)


static func _stamp_wall_details(layer: Node2D, mask: Array, open: Array[Vector2i], rng: RandomNumberGenerator, hole_origins: Array) -> void:
	var details: Array[Texture2D] = [PIPES, GEAR]
	var placed: int = 0
	for _attempt: int in 10:
		if placed >= rng.randi_range(1, 3):
			return
		var x: int = rng.randi_range(2, COLS - 3)
		var y: int = rng.randi_range(2, ROWS - 3)
		if not mask[y][x]:
			continue
		var on_wall: bool = _solid_side(mask, open, x, y - 1, hole_origins) or _solid_side(mask, open, x, y + 1, hole_origins) or _solid_side(mask, open, x - 1, y, hole_origins) or _solid_side(mask, open, x + 1, y, hole_origins)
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


static func _solid_side(mask: Array, open: Array[Vector2i], x: int, y: int, hole_origins: Array = []) -> bool:
	if _is_door_opening(open, x, y):
		return false
	if _cell_in_hole(hole_origins, x, y):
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


static func _pit_body(room: Room) -> StaticBody2D:
	var pits: StaticBody2D = room.get_node_or_null("Pits") as StaticBody2D
	if pits == null:
		pits = StaticBody2D.new()
		pits.name = "Pits"
		room.add_child(pits)
	pits.collision_layer = 32
	pits.collision_mask = 0
	return pits


static func _build_collision(room: Room, mask: Array) -> void:
	var walls: StaticBody2D = room.get_node("Walls")
	walls.collision_layer = 1
	walls.collision_mask = 0
	var pits: StaticBody2D = _pit_body(room)
	var holes: Array = room.get_meta("hole_origins", [])
	for y: int in ROWS:
		for x: int in COLS:
			if mask[y][x]:
				continue
			var shape: CollisionShape2D = CollisionShape2D.new()
			var rect: RectangleShape2D = RectangleShape2D.new()
			rect.size = Vector2(TILE, TILE)
			shape.shape = rect
			shape.position = Vector2(x * TILE + TILE * 0.5, y * TILE + TILE * 0.5)
			if _cell_in_hole(holes, x, y):
				pits.add_child(shape)
			else:
				walls.add_child(shape)


static func _place_doors(room: Room) -> void:
	var doors: Node2D = room.get_node("Doors")
	var size: Vector2 = room.size
	_add_door(doors, "DoorNorth", Vector2(size.x * 0.5, 32), Vector2i.UP)
	_add_door(doors, "DoorSouth", Vector2(size.x * 0.5, size.y - 32), Vector2i.DOWN)
	_add_door(doors, "DoorWest", Vector2(32, size.y * 0.5), Vector2i.LEFT)
	_add_door(doors, "DoorEast", Vector2(size.x - 32, size.y * 0.5), Vector2i.RIGHT)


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


static func _place_painted_lights(room: Room) -> void:
	var lights: Node2D = room.get_node("Lights")
	var ambient: CanvasModulate = CanvasModulate.new()
	# Plate is the dark furnace room. Lift it enough to fight, without washing the floor grey.
	ambient.color = Color(0.86, 0.80, 0.74, 1)
	lights.add_child(ambient)

	var sun: DirectionalLight2D = DirectionalLight2D.new()
	sun.name = "Sun"
	sun.color = Color(1.0, 0.86, 0.70, 1)
	sun.energy = 0.34
	sun.height = 0.55
	sun.rotation = deg_to_rad(135.0)
	lights.add_child(sun)

	var light_tex: Texture2D = _light_texture()
	_add_painted_lamp(lights, light_tex, _plate_point(Vector2(205, 156)), Color(1.0, 0.40, 0.08), 2.15, 3.1)
	_add_painted_lamp(lights, light_tex, _plate_point(Vector2(260, 250)), Color(1.0, 0.48, 0.14), 1.05, 2.4)
	_add_painted_lamp(lights, light_tex, _plate_point(Vector2(186, 445)), Color(1.0, 0.36, 0.08), 0.75, 1.4)
	_add_painted_lamp(lights, light_tex, _plate_point(Vector2(823, 545)), Color(1.0, 0.38, 0.10), 0.9, 1.5)
	_add_painted_lamp(lights, light_tex, _plate_point(Vector2(640, 400)), Color(1.0, 0.78, 0.58), 0.32, 3.6)
	_add_painted_lamp(lights, light_tex, _plate_point(Vector2(860, 360)), Color(0.70, 0.78, 0.92), 0.14, 2.8)


static func _add_painted_lamp(lights: Node2D, light_tex: Texture2D, spot: Vector2, color: Color, energy: float, scale: float) -> void:
	var lamp: PointLight2D = PointLight2D.new()
	lamp.texture = light_tex
	lamp.position = spot
	lamp.color = color
	lamp.energy = energy
	lamp.texture_scale = scale
	lamp.height = 36.0
	lights.add_child(lamp)


static func _place_painted_shop(room: Room) -> void:
	var van_scale: float = 280.0 / float(CAMPER_VAN.get_width())
	var van_size: Vector2 = Vector2(CAMPER_VAN.get_width(), CAMPER_VAN.get_height()) * van_scale
	_spawn_named_prop(room, "CamperVan", CAMPER_VAN, _plate_point(Vector2(620, 300)), van_size)
	var van: Node = room.get_node_or_null("Obstacles/CamperVan")
	if van != null:
		var van_sprite: Sprite2D = van.get_node_or_null("Sprite") as Sprite2D
		if van_sprite != null:
			van_sprite.scale = Vector2(van_scale, van_scale)
	var dealer_scale: float = 156.0 / float(SHOP_DEALER.get_height())
	var dealer_size: Vector2 = Vector2(SHOP_DEALER.get_width(), SHOP_DEALER.get_height()) * dealer_scale
	_spawn_named_prop(room, "ShopDealer", SHOP_DEALER, _plate_point(Vector2(780, 430)), dealer_size)
	var dealer: Node = room.get_node_or_null("Obstacles/ShopDealer")
	if dealer != null:
		var dealer_sprite: Sprite2D = dealer.get_node_or_null("Sprite") as Sprite2D
		if dealer_sprite != null:
			dealer_sprite.scale = Vector2(dealer_scale, dealer_scale)


static func _place_painted_boss(room: Room, blocked: Array[Rect2], rng: RandomNumberGenerator) -> void:
	var enemies: Node2D = room.get_node("Enemies")
	var boss_spot: Vector2 = _plate_point(Vector2(640, 400))
	if _hits_blocked(boss_spot, Vector2(80, 80), blocked):
		boss_spot = _painted_spot(room.size, blocked, rng)
	var boss: Node2D = BOSS.instantiate() as Node2D
	boss.position = boss_spot
	boss.scale = Vector2(1.15, 1.15)
	enemies.add_child(boss)
	blocked.append(Rect2(boss_spot - Vector2(40, 40), Vector2(80, 80)))
	for _i: int in 2:
		var spot: Vector2 = _painted_spot(room.size, blocked, rng)
		if spot == Vector2.INF:
			continue
		var spider: Node2D = SPIDER.instantiate() as Node2D
		spider.position = spot
		spider.scale = Vector2.ONE
		enemies.add_child(spider)
		blocked.append(Rect2(spot - Vector2(24, 24), Vector2(48, 48)))


static func _place_painted_enemies(room: Room, blocked: Array[Rect2], rng: RandomNumberGenerator) -> void:
	var enemies: Node2D = room.get_node("Enemies")
	var count: int = rng.randi_range(5, 8)
	for i: int in count:
		var scene: PackedScene = SPIDER
		if i >= 3 and rng.randf() < 0.45:
			scene = DRONE
		if i >= 5 and rng.randf() < 0.35:
			scene = CHARGER
		var spot: Vector2 = _painted_spot(room.size, blocked, rng)
		if spot == Vector2.INF:
			continue
		var enemy: Node2D = scene.instantiate() as Node2D
		enemy.position = spot
		enemy.scale = Vector2.ONE
		enemies.add_child(enemy)
		blocked.append(Rect2(spot - Vector2(24, 24), Vector2(48, 48)))


static func _painted_spot(size: Vector2, blocked: Array[Rect2], rng: RandomNumberGenerator) -> Vector2:
	var doors: Array[Vector2] = [
		Vector2(size.x * 0.5, 90), Vector2(size.x * 0.5, size.y - 90),
		Vector2(110, size.y * 0.5), Vector2(size.x - 110, size.y * 0.5),
	]
	for _attempt: int in 240:
		var spot: Vector2 = Vector2(rng.randf_range(160, size.x - 160), rng.randf_range(160, size.y - 160))
		var near_door: bool = false
		for door: Vector2 in doors:
			if spot.distance_to(door) < 120.0:
				near_door = true
				break
		if near_door or _hits_blocked(spot, Vector2(80, 80), blocked):
			continue
		return spot
	for y: int in range(180, int(size.y) - 180, 48):
		for x: int in range(180, int(size.x) - 180, 48):
			var spot: Vector2 = Vector2(x, y)
			if not _hits_blocked(spot, Vector2(64, 64), blocked):
				return spot
	return Vector2.INF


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
	reserved.append_array(_hole_rects(room))
	var blocked: Array[Rect2] = reserved.duplicate()

	if kind == "shop":
		var slots: Array[Vector2] = _pick_row(mask, blocked, 3, 400.0)
		room.set_meta("offer_slots", slots)
		_place_shop_set(room, mask, blocked, slots)
		_place_factory(room, mask, blocked, rng, 1)
		_place_special_dressing(room, mask, blocked, rng)
		return
	if kind == "item":
		var choices: Array[Vector2] = _pick_row(mask, blocked, 2, 240.0)
		room.set_meta("choice_slots", choices)
		_place_factory(room, mask, blocked, rng, 1)
		_place_special_dressing(room, mask, blocked, rng)
		return

	# Large machines go down first so the furnace and tank can match the concept.
	var factory_count: int = 2 if kind == "boss" else rng.randi_range(2, 3)
	if str(room.get_meta("scrap_shape", "wide")) in ["small", "hall", "notch"]:
		factory_count = 1
	_place_factory(room, mask, blocked, rng, factory_count)

	var car_count: int = 1 if kind == "boss" else rng.randi_range(1, 2)
	var cars_placed: int = 0
	for _i: int in car_count:
		if _try_place_car(room, mask, blocked, rng):
			cars_placed += 1
	if cars_placed == 0:
		_force_car(room, mask, reserved, blocked)

	var crate_count: int = rng.randi_range(2, 4)
	for _i: int in crate_count:
		_try_place_breakable(room, mask, blocked, CRATE_SCENE, Vector2(54, 56), rng)

	var prop_count: int = rng.randi_range(4, 7)
	for _i: int in prop_count:
		_try_place_solid_scrap(room, mask, blocked, rng)

	_place_flat_dressing(room, mask, rng, blocked)

	if room.get_node("Breakables").get_child_count() == 0:
		_force_breakable(room, mask, reserved, CRATE_SCENE, Vector2(54, 56))
	if not _paths_clear(mask, _solid_rects(room, reserved), open):
		_strip_blockers(room, mask, reserved, open)
	if room.get_node("Breakables").get_child_count() == 0:
		_force_breakable(room, mask, reserved, CRATE_SCENE, Vector2(54, 56))
	blocked = _solid_rects(room, reserved)
	if room.get_node("Obstacles").get_child_count() == 0 or not _has_car(room):
		_force_car(room, mask, reserved, blocked)
	blocked = _solid_rects(room, reserved)
	if not _has_named_child(room.get_node("Breakables"), "OilBarrel"):
		_try_place_breakable(room, mask, blocked, OIL_BARREL_SCENE, Vector2(36, 48), rng)
	if not _has_named_child(room.get_node("Breakables"), "OilBarrel"):
		_force_breakable(room, mask, reserved, OIL_BARREL_SCENE, Vector2(36, 48))
		var last_break: Node = room.get_node("Breakables").get_child(room.get_node("Breakables").get_child_count() - 1)
		if last_break != null:
			last_break.name = "OilBarrel"
	if not _has_factory(room):
		_place_factory(room, mask, blocked, rng, 1)
	blocked = _solid_rects(room, reserved)
	_place_oil(room, mask, blocked, rng)
	if room.get_node("Dressing").get_node_or_null("OilSlick") == null or room.get_node("Obstacles").get_node_or_null("FallenBarrel") == null:
		_place_fallen_slick(room, mask, blocked, rng)
	_separate_oil_from_items(room, mask)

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
	var van_size: Vector2 = Vector2(270, 108)
	var dealer_size: Vector2 = Vector2(52, 40)
	var van_spot: Vector2 = _shop_spot(mask, blocked, van_size, mid + Vector2(-36, -156))
	_spawn_named_prop(room, "CamperVan", CAMPER_VAN, van_spot, van_size)
	var van: Node = room.get_node_or_null("Obstacles/CamperVan")
	if van != null:
		var van_sprite: Sprite2D = van.get_node_or_null("Sprite") as Sprite2D
		if van_sprite != null and CAMPER_VAN.get_width() > 0:
			van_sprite.scale = Vector2(van_size.x / float(CAMPER_VAN.get_width()), van_size.y / float(CAMPER_VAN.get_height()))
	blocked.append(Rect2(van_spot - van_size * 0.5, van_size).grow(16.0))
	var dealer_spot: Vector2 = _shop_spot(mask, blocked, dealer_size, van_spot + Vector2(200, 24))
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


static func _has_named_child(parent: Node, prefix: String) -> bool:
	for child: Node in parent.get_children():
		if str(child.name).begins_with(prefix):
			return true
	return false


static func _has_factory(room: Room) -> bool:
	return _has_named_child(room.get_node("Obstacles"), "Factory")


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
			if _point_on_floor(mask, spot) and not _hits_blocked(spot, fallback_size, reserved):
				_spawn_car(room, fallback, spot, false)
				blocked.append(Rect2(spot - fallback_size * 0.5, fallback_size).grow(12.0))
				return


static func _place_oil(room: Room, mask: Array, blocked: Array[Rect2], rng: RandomNumberGenerator) -> void:
	var barrel_count: int = rng.randi_range(1, 2)
	for _i: int in barrel_count:
		_try_place_breakable(room, mask, blocked, OIL_BARREL_SCENE, Vector2(36, 48), rng)
	_place_fallen_slick(room, mask, blocked, rng)


static func _place_fallen_slick(room: Room, mask: Array, blocked: Array[Rect2], rng: RandomNumberGenerator) -> void:
	# Use the visible slick size so oil is not parked on top of a prop or wall.
	var size: Vector2 = Vector2(118, 96)
	var spot: Vector2 = _find_oil_spot(mask, blocked, size, rng)
	if spot == Vector2.INF:
		return
	var slick: Node2D = OIL_SLICK_SCENE.instantiate() as Node2D
	slick.name = "OilSlick"
	slick.position = spot
	slick.add_child(ScrapyardLight.make_shadow(72.0, 36.0))
	room.get_node("Dressing").add_child(slick)
	var fallen_spot: Vector2 = spot + Vector2(108, 8)
	if not _point_on_floor(mask, fallen_spot) or _hits_blocked(fallen_spot, Vector2(48, 28), blocked):
		fallen_spot = spot + Vector2(-108, 8)
	if not _point_on_floor(mask, fallen_spot) or _hits_blocked(fallen_spot, Vector2(48, 28), blocked):
		fallen_spot = spot + Vector2(0, 96)
	var fallen: ScrapProp = PROP_SCENE.instantiate() as ScrapProp
	fallen.position = fallen_spot
	fallen.rotation = rng.randf_range(-0.4, 0.4)
	room.get_node("Obstacles").add_child(fallen)
	fallen.name = "FallenBarrel"
	fallen.setup(FALLEN_BARREL, Vector2(48, 28))
	blocked.append(Rect2(fallen_spot - Vector2(24, 14), Vector2(48, 28)).grow(8.0))
	blocked.append(Rect2(spot - size * 0.5, size).grow(8.0))


static func _place_factory(room: Room, mask: Array, blocked: Array[Rect2], rng: RandomNumberGenerator, count: int) -> void:
	var variants: Array[Dictionary] = [
		{"name": "FactoryPress", "tex": FACTORY_PRESS, "size": Vector2(92, 132)},
		{"name": "FactoryFurnace", "tex": FACTORY_FURNACE, "size": Vector2(128, 142)},
		{"name": "FactoryTank", "tex": FACTORY_TANK, "size": Vector2(104, 138)},
		{"name": "FactoryConveyor", "tex": FACTORY_CONVEYOR, "size": Vector2(168, 64)},
		{"name": "FactoryCabinet", "tex": FACTORY_CABINET, "size": Vector2(62, 124)},
		{"name": "FactoryGenerator", "tex": FACTORY_GENERATOR, "size": Vector2(112, 124)},
	]
	# Combat rooms lead with the furnace so the space reads like the approved concept.
	var start: int = 1 if str(room.get_meta("scrap_kind", "")) == "combat" else rng.randi_range(0, variants.size() - 1)
	var placed: int = 0
	for offset: int in variants.size():
		if placed >= count:
			return
		var variant: Dictionary = variants[(start + offset) % variants.size()]
		var size: Vector2 = variant["size"]
		var spot: Vector2 = _find_spot(mask, blocked, size, 26.0, rng)
		if spot == Vector2.INF:
			spot = _force_spot(mask, blocked, size)
		if spot == Vector2.INF:
			continue
		var prop: ScrapProp = PROP_SCENE.instantiate() as ScrapProp
		prop.name = str(variant["name"])
		prop.position = spot
		room.get_node("Obstacles").add_child(prop)
		prop.setup(variant["tex"], size)
		_scale_prop_to_size(prop, size)
		_add_factory_light(prop, str(variant["name"]))
		blocked.append(Rect2(spot - size * 0.5, size).grow(14.0))
		placed += 1


static func _try_place_solid_scrap(room: Room, mask: Array, blocked: Array[Rect2], rng: RandomNumberGenerator) -> void:
	var variants: Array[Dictionary] = [
		{"tex": BARREL, "size": Vector2(36, 50), "radius": 16.0},
		{"tex": BARREL_DENTED, "size": Vector2(50, 46), "radius": 0.0},
		{"tex": ENGINE, "size": Vector2(58, 64), "radius": 0.0},
		{"tex": ENGINE_WRECK, "size": Vector2(60, 66), "radius": 0.0},
		{"tex": CANISTER, "size": Vector2(34, 46), "radius": 0.0},
		{"tex": CRATE_OPEN, "size": Vector2(54, 58), "radius": 0.0},
		{"tex": SCRAP_PILE, "size": Vector2(58, 42), "radius": 0.0},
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
	if scene == OIL_BARREL_SCENE:
		node.name = "OilBarrel"
	node.position = spot
	room.get_node("Breakables").add_child(node)
	blocked.append(Rect2(spot - size * 0.5, size).grow(14.0))


static func _place_flat_dressing(room: Room, mask: Array, rng: RandomNumberGenerator, blocked: Array[Rect2] = []) -> void:
	var layer: Node2D = room.get_node("Dressing")
	var junk: Array[Texture2D] = [GEAR, PIPES]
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
		spot = _find_spot(mask, blocked, Vector2(40, 40), 24.0, rng)
	if spot == Vector2.INF:
		spot = _find_spot(mask, blocked, Vector2(28, 28), 8.0, rng)
	if spot == Vector2.INF or not _point_on_floor(mask, spot) or _hits_blocked(spot, Vector2(36, 36), blocked):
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
	for _attempt: int in 160:
		var spot: Vector2 = Vector2(rng.randf_range(140, 1010), rng.randf_range(140, 560))
		if _near_door(spot):
			continue
		if not _area_on_floor(mask, spot, size):
			continue
		if _hits_blocked(spot, size + Vector2(clearance, clearance), blocked):
			continue
		return spot
	return Vector2.INF


static func _force_spot(mask: Array, blocked: Array[Rect2], size: Vector2) -> Vector2:
	var spots: Array[Vector2] = _open_points(mask, blocked, 20.0)
	for spot: Vector2 in spots:
		if _near_door(spot):
			continue
		if not _area_on_floor(mask, spot, size):
			continue
		if _hits_blocked(spot, size + Vector2(18, 18), blocked):
			continue
		return spot
	return Vector2.INF


static func _scale_prop_to_size(prop: ScrapProp, size: Vector2) -> void:
	var sprite: Sprite2D = prop.get_node_or_null("Sprite") as Sprite2D
	var texture: Texture2D = prop.texture
	if sprite == null or texture == null:
		return
	var tex_size: Vector2 = texture.get_size()
	if tex_size.x <= 0.0 or tex_size.y <= 0.0:
		return
	var scale: float = minf(size.x / tex_size.x, size.y / tex_size.y)
	if scale > 1.0:
		sprite.scale = Vector2(scale, scale)


static func _add_factory_light(prop: ScrapProp, factory_name: String) -> void:
	if factory_name != "FactoryFurnace" and factory_name != "FactoryTank":
		return
	if prop.get_node_or_null("FactoryLight") != null:
		return
	var lamp: PointLight2D = PointLight2D.new()
	lamp.name = "FactoryLight"
	lamp.texture = _light_texture()
	lamp.color = Color(1.0, 0.46, 0.14, 1) if factory_name == "FactoryFurnace" else Color(1.0, 0.55, 0.18, 1)
	lamp.energy = 1.45 if factory_name == "FactoryFurnace" else 0.95
	lamp.texture_scale = 1.8 if factory_name == "FactoryFurnace" else 1.35
	lamp.position = Vector2(0, 8)
	prop.add_child(lamp)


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
		var removed: bool = _strip_last_unless(obstacles, ["car_", "Factory", "CamperVan", "ShopDealer", "FallenBarrel"])
		if not removed:
			removed = _strip_last_unless(breakables, ["OilBarrel"])
		if not removed:
			return


static func _strip_last_unless(parent: Node, keep_tokens: Array[String]) -> bool:
	for i: int in range(parent.get_child_count() - 1, -1, -1):
		var child: Node = parent.get_child(i)
		var label: String = str(child.name)
		var prop: ScrapProp = child as ScrapProp
		if prop != null and prop.texture != null:
			label += " " + prop.texture.resource_path
		var keep: bool = false
		for token: String in keep_tokens:
			if label.contains(token):
				keep = true
				break
		if keep:
			continue
		parent.remove_child(child)
		child.free()
		return true
	return false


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


static func _find_oil_spot(mask: Array, blocked: Array[Rect2], size: Vector2, rng: RandomNumberGenerator) -> Vector2:
	for _attempt: int in 160:
		var spot: Vector2 = Vector2(rng.randf_range(140, 1010), rng.randf_range(140, 560))
		if _near_door(spot):
			continue
		if _area_on_walkable(mask, spot, size) and not _hits_blocked(spot, size, blocked):
			return spot
	return _nearest_oil_spot(mask, blocked, Vector2(576, 352), size)


static func _area_on_walkable(mask: Array, spot: Vector2, size: Vector2) -> bool:
	var half: Vector2 = size * 0.5
	var samples: Array[Vector2] = [
		spot,
		spot + Vector2(-half.x, -half.y), spot + Vector2(half.x, -half.y),
		spot + Vector2(-half.x, half.y), spot + Vector2(half.x, half.y),
		spot + Vector2(0, -half.y), spot + Vector2(0, half.y),
		spot + Vector2(-half.x, 0), spot + Vector2(half.x, 0),
	]
	for sample: Vector2 in samples:
		if not _point_on_floor(mask, sample):
			return false
	return true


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


static func _separate_oil_from_items(room: Room, mask: Array) -> void:
	var blocked: Array[Rect2] = _solid_rects(room, _hole_rects(room))
	for child: Node in room.get_node("Dressing").get_children():
		if not (child.is_in_group("oil_slick") or str(child.name).begins_with("OilSlick")):
			continue
		var slick: Node2D = child as Node2D
		if slick == null:
			continue
		var size: Vector2 = Vector2(118, 96)
		if not _hits_blocked(slick.position, size, blocked) and _area_on_walkable(mask, slick.position, size):
			blocked.append(Rect2(slick.position - size * 0.5, size).grow(8.0))
			continue
		var moved: Vector2 = _nearest_oil_spot(mask, blocked, slick.position, size)
		if moved != Vector2.INF:
			slick.position = moved
		blocked.append(Rect2(slick.position - size * 0.5, size).grow(8.0))
	_nudge_fallen_barrel(room, mask)


static func _nearest_oil_spot(mask: Array, blocked: Array[Rect2], origin: Vector2, size: Vector2) -> Vector2:
	var best: Vector2 = Vector2.INF
	var best_distance: float = INF
	for y: int in range(2, ROWS - 2):
		for x: int in range(2, COLS - 2):
			var spot: Vector2 = Vector2(x * TILE + TILE * 0.5, y * TILE + TILE * 0.5)
			if _near_door(spot):
				continue
			if not _area_on_walkable(mask, spot, size) or _hits_blocked(spot, size, blocked):
				continue
			var distance: float = spot.distance_to(origin)
			if distance < best_distance:
				best = spot
				best_distance = distance
	return best


static func _nudge_fallen_barrel(room: Room, mask: Array) -> void:
	var fallen: Node2D = room.get_node("Obstacles").get_node_or_null("FallenBarrel") as Node2D
	if fallen == null:
		return
	var oil_size: Vector2 = Vector2(118, 96)
	var barrel_size: Vector2 = Vector2(48, 28)
	for child: Node in room.get_node("Dressing").get_children():
		if not str(child.name).begins_with("OilSlick") or not (child is Node2D):
			continue
		var slick: Node2D = child as Node2D
		var oil_rect: Rect2 = Rect2(slick.position - oil_size * 0.5, oil_size)
		var barrel_rect: Rect2 = Rect2(fallen.position - barrel_size * 0.5, barrel_size)
		if not oil_rect.intersects(barrel_rect):
			continue
		var away: Vector2 = fallen.position - slick.position
		if away.length() < 1.0:
			away = Vector2.RIGHT
		fallen.position = slick.position + away.normalized() * 112.0
		if not _point_on_floor(mask, fallen.position) or oil_rect.intersects(Rect2(fallen.position - barrel_size * 0.5, barrel_size)):
			fallen.position = slick.position + Vector2(-112, 0)
		if not _point_on_floor(mask, fallen.position) or oil_rect.intersects(Rect2(fallen.position - barrel_size * 0.5, barrel_size)):
			fallen.position = slick.position + Vector2(0, 112)


static func _hole_rects(room: Room) -> Array[Rect2]:
	var rects: Array[Rect2] = []
	var origins: Array = room.get_meta("hole_origins", [])
	for origin: Variant in origins:
		var cell: Vector2i = origin as Vector2i
		rects.append(Rect2(cell.x * TILE, cell.y * TILE, TILE * 2, TILE * 2).grow(10.0))
	return rects


static func _cell_in_hole(origins: Array, x: int, y: int) -> bool:
	for origin: Variant in origins:
		var cell: Vector2i = origin as Vector2i
		if x >= cell.x and x <= cell.x + 1 and y >= cell.y and y <= cell.y + 1:
			return true
	return false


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
