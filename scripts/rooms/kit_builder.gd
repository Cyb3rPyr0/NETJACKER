class_name KitBuilder
extends RefCounted
## Builds the modular scrapyard room: separate floor, walls, door, props, and Godot lights.
## Left wall never opens. Props stay off the door approaches and the centre path.

const ROOM_SIZE: Vector2 = Vector2(1280, 720)
const KIT: String = "res://assets/sprites/kit/"
const DOOR_SCENE: PackedScene = preload("res://scenes/rooms/scrapyard_door.tscn")
const PROP_SCENE: PackedScene = preload("res://scenes/world/scrap_prop.tscn")
const CRATE_SCENE: PackedScene = preload("res://scenes/world/crate.tscn")
const OIL_SCENE: PackedScene = preload("res://scenes/world/oil_barrel.tscn")
const DEALER_ALBEDO: String = "res://assets/sprites/scrapyard/shop_dealer.png"
const DEALER_NORMAL: String = "res://assets/sprites/kit/shop-dealer-n.png"
const SPIDER: PackedScene = preload("res://scenes/enemies/basic_enemy.tscn")
const DRONE: PackedScene = preload("res://scenes/enemies/shooter_enemy.tscn")
const CHARGER: PackedScene = preload("res://scenes/enemies/charger_enemy.tscn")
const BOSS: PackedScene = preload("res://scenes/enemies/boss_enemy.tscn")

const NORTH_POS: Vector2 = Vector2(640, 58)
const NORTH_SCALE: Vector2 = Vector2(1.34, 1.12)
const SOUTH_POS: Vector2 = Vector2(640, 656)
const SOUTH_SCALE: Vector2 = Vector2(1.26, 1.12)
const LEFT_POS: Vector2 = Vector2(34, 348)
const RIGHT_POS: Vector2 = Vector2(1246, 348)
const SIDE_SCALE: Vector2 = Vector2(1.02, 0.88)
const DOOR_NORTH: Vector2 = Vector2(719, 72)
const DOOR_SOUTH: Vector2 = Vector2(668, 636)
const DOOR_EAST: Vector2 = Vector2(1192, 358)
const DOOR_WEST: Vector2 = Vector2(88, 358)


static func build(room: Room, kind: String, seed_value: int, open: Array[Vector2i], is_start: bool) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	room.size = ROOM_SIZE
	room.set_meta("kit_room", true)
	if room.has_meta("painted_room"):
		room.remove_meta("painted_room")
	room.set_meta("scrap_kind", kind)
	room.set_meta("is_start_room", is_start)
	_ensure_nodes(room)
	_clear_generated(room)

	var north_open: bool = open.has(Vector2i.UP)
	var south_open: bool = open.has(Vector2i.DOWN)
	var east_open: bool = open.has(Vector2i.RIGHT)
	var west_open: bool = open.has(Vector2i.LEFT)

	_add_floor(room)
	_add_window(room)
	_add_walls(room, south_open, east_open, west_open)
	_add_collision(room, north_open, south_open, east_open, west_open)
	_place_doors(room, north_open, south_open, east_open, west_open)
	_place_lights(room)

	var blocked: Array[Rect2] = _door_reserves(north_open, south_open, east_open, west_open)
	_place_holes(room, kind, rng, blocked)
	_place_props(room, kind, is_start, rng, blocked)
	_place_breakables(room, kind, is_start, rng, blocked)
	if kind == "shop":
		room.set_meta("offer_slots", [Vector2(500, 300), Vector2(640, 300), Vector2(780, 300)])
		_place_shop_van(room)
	elif kind == "item":
		room.set_meta("choice_slots", [Vector2(540, 340), Vector2(740, 340)])
	elif not is_start:
		_place_enemies(room, kind, rng, blocked)

	var spawn: Marker2D = room.get_node("PlayerSpawn") as Marker2D
	spawn.position = Vector2(640, 540)


static func reward_position(room: Room) -> Vector2:
	return Vector2(room.size.x * 0.5, room.size.y * 0.52)


static func offer_slots(room: Room) -> Array[Vector2]:
	return _slot_list(room.get_meta("offer_slots", []), [Vector2(500, 300), Vector2(640, 300), Vector2(780, 300)])


static func choice_slots(room: Room) -> Array[Vector2]:
	return _slot_list(room.get_meta("choice_slots", []), [Vector2(540, 340), Vector2(740, 340)])


static func _slot_list(raw: Variant, fallback: Array[Vector2]) -> Array[Vector2]:
	var slots: Array[Vector2] = []
	if raw is Array:
		for slot: Variant in raw:
			if slot is Vector2:
				slots.append(slot)
	if slots.is_empty():
		return fallback
	return slots


static func lit_texture(albedo_path: String, normal_path: String) -> CanvasTexture:
	var canvas := CanvasTexture.new()
	canvas.diffuse_texture = load(albedo_path)
	if ResourceLoader.exists(normal_path):
		canvas.normal_texture = load(normal_path)
	return canvas


static func _ensure_nodes(room: Room) -> void:
	_ensure(room, "Backdrop", Node2D.new())
	_ensure(room, "FloorLayer", Node2D.new())
	_ensure(room, "Holes", Node2D.new())
	_ensure(room, "WallVisuals", Node2D.new())
	_ensure(room, "Walls", StaticBody2D.new())
	_ensure(room, "Doors", Node2D.new())
	_ensure(room, "Obstacles", Node2D.new())
	_ensure(room, "Breakables", Node2D.new())
	_ensure(room, "Dressing", Node2D.new())
	_ensure(room, "Lights", Node2D.new())
	_ensure(room, "Enemies", Node2D.new())
	_ensure(room, "PlayerSpawn", Marker2D.new())
	var walls: StaticBody2D = room.get_node("Walls") as StaticBody2D
	walls.collision_layer = 1
	walls.collision_mask = 0


static func _ensure(room: Room, node_name: String, fresh: Node) -> void:
	if room.get_node_or_null(node_name) == null:
		fresh.name = node_name
		room.add_child(fresh)


static func _clear_generated(room: Room) -> void:
	for node_name: String in ["Backdrop", "FloorLayer", "Holes", "WallVisuals", "Walls", "Doors", "Obstacles", "Breakables", "Dressing", "Lights", "Enemies"]:
		var node: Node = room.get_node_or_null(node_name)
		if node == null:
			continue
		for child: Node in node.get_children():
			child.free()


static func _sprite(parent: Node, albedo: String, normal: String, pos: Vector2, z: int, scale_v: Vector2) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = lit_texture(KIT + albedo, KIT + normal)
	sprite.centered = true
	sprite.position = pos
	sprite.scale = scale_v
	sprite.z_index = z
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	parent.add_child(sprite)
	return sprite


static func _add_floor(room: Room) -> void:
	var backdrop := ColorRect.new()
	backdrop.color = Color(0.012, 0.012, 0.016)
	backdrop.size = ROOM_SIZE
	backdrop.z_index = -10
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	room.get_node("Backdrop").add_child(backdrop)
	var floor_layer: Node2D = room.get_node("FloorLayer") as Node2D
	var floor_sprite: Sprite2D = _sprite(floor_layer, "floor-albedo.png", "floor-n.png", Vector2(640, 368), 0, Vector2(0.96, 0.84))
	floor_sprite.name = "Floor"


static func _add_window(room: Room) -> void:
	var view := Sprite2D.new()
	view.texture = load(KIT + "window-view.png")
	view.centered = true
	view.position = Vector2(401, 58)
	view.scale = Vector2(0.28, 0.24)
	view.z_index = 1
	view.light_mask = 0
	room.get_node("WallVisuals").add_child(view)


static func _add_walls(room: Room, south_open: bool, east_open: bool, west_open: bool) -> void:
	var walls: Node2D = room.get_node("WallVisuals") as Node2D
	_sprite(walls, "north-albedo.png", "north-n.png", NORTH_POS, 4, NORTH_SCALE)
	if south_open:
		_sprite(walls, "south-open.png", "south-open-n.png", SOUTH_POS, 5, SOUTH_SCALE)
	else:
		_sprite(walls, "south-albedo.png", "south-n.png", SOUTH_POS, 5, SOUTH_SCALE)
	if west_open:
		_sprite(walls, "side-left-open.png", "side-left-open-n.png", LEFT_POS, 3, SIDE_SCALE)
	else:
		_sprite(walls, "side-left-albedo.png", "side-left-n.png", LEFT_POS, 3, SIDE_SCALE)
	if east_open:
		_sprite(walls, "side-right-open.png", "side-right-open-n.png", RIGHT_POS, 3, SIDE_SCALE)
	else:
		_sprite(walls, "side-right-albedo.png", "side-right-n.png", RIGHT_POS, 3, SIDE_SCALE)


static func _add_collision(room: Room, north_open: bool, south_open: bool, east_open: bool, west_open: bool) -> void:
	var walls: StaticBody2D = room.get_node("Walls") as StaticBody2D
	# North band, split around the doorway.
	if north_open:
		_rect(walls, Rect2(0, 0, 668, 108))
		_rect(walls, Rect2(770, 0, 510, 108))
	else:
		_rect(walls, Rect2(0, 0, 1280, 108))
	# South band.
	if south_open:
		_rect(walls, Rect2(0, 628, 624, 92))
		_rect(walls, Rect2(712, 628, 568, 92))
	else:
		_rect(walls, Rect2(0, 628, 1280, 92))
	if west_open:
		_rect(walls, Rect2(0, 0, 78, 308))
		_rect(walls, Rect2(0, 408, 78, 312))
	else:
		_rect(walls, Rect2(0, 0, 78, 720))
	if east_open:
		_rect(walls, Rect2(1202, 0, 78, 308))
		_rect(walls, Rect2(1202, 408, 78, 312))
	else:
		_rect(walls, Rect2(1202, 0, 78, 720))


static func _rect(body: StaticBody2D, rect: Rect2) -> void:
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = rect.size
	shape.shape = box
	shape.position = rect.position + rect.size * 0.5
	body.add_child(shape)


static func _place_doors(room: Room, north_open: bool, south_open: bool, east_open: bool, west_open: bool) -> void:
	var doors: Node2D = room.get_node("Doors") as Node2D
	_add_door(doors, "DoorNorth", DOOR_NORTH, Vector2i.UP)
	_add_door(doors, "DoorSouth", DOOR_SOUTH, Vector2i.DOWN)
	_add_door(doors, "DoorWest", DOOR_WEST, Vector2i.LEFT)
	_add_door(doors, "DoorEast", DOOR_EAST, Vector2i.RIGHT)
	if not north_open:
		doors.get_node("DoorNorth").set_meta("kit_seal", true)
	if not south_open:
		doors.get_node("DoorSouth").set_meta("kit_hide", true)
	if not east_open:
		doors.get_node("DoorEast").set_meta("kit_hide", true)
	if not west_open:
		doors.get_node("DoorWest").set_meta("kit_hide", true)


static func _add_door(parent: Node2D, door_name: String, pos: Vector2, direction: Vector2i) -> void:
	var door: Door = DOOR_SCENE.instantiate() as Door
	door.name = door_name
	door.position = pos
	door.direction = direction
	parent.add_child(door)


static func _place_lights(room: Room) -> void:
	var lights: Node2D = room.get_node("Lights") as Node2D
	var ambient := CanvasModulate.new()
	ambient.color = Color(0.56, 0.53, 0.58)
	lights.add_child(ambient)
	var warm := Color(1.0, 0.74, 0.46)
	var cool := Color(0.80, 0.88, 1.0)
	_lamp(lights, Vector2(240, 130), 2.1, 3.2, warm)
	_lamp(lights, Vector2(520, 130), 1.8, 2.9, warm)
	_lamp(lights, Vector2(719, 120), 1.5, 2.0, warm)
	_lamp(lights, Vector2(980, 130), 1.9, 3.0, warm)
	_lamp(lights, Vector2(120, 310), 1.9, 2.8, warm)
	_lamp(lights, Vector2(1160, 310), 1.9, 2.8, warm)
	_lamp(lights, Vector2(120, 500), 1.6, 2.5, cool)
	_lamp(lights, Vector2(1160, 500), 1.6, 2.5, cool)
	_lamp(lights, Vector2(640, 590), 1.5, 2.6, warm)


static func _lamp(parent: Node2D, pos: Vector2, energy: float, scale_v: float, color: Color) -> void:
	var lamp := PointLight2D.new()
	lamp.texture = load(KIT + "light-cookie.png")
	lamp.position = pos
	lamp.energy = energy
	lamp.texture_scale = scale_v
	lamp.color = color
	lamp.shadow_enabled = false
	lamp.range_item_cull_mask = 1
	parent.add_child(lamp)
	var glow := Sprite2D.new()
	glow.texture = load(KIT + "glow.png")
	glow.centered = true
	glow.position = pos
	glow.scale = Vector2(0.42, 0.42)
	glow.z_index = 9
	glow.light_mask = 0
	glow.modulate = Color(color.r, color.g, color.b, 0.9)
	parent.add_child(glow)


static func _door_reserves(north_open: bool, south_open: bool, east_open: bool, west_open: bool) -> Array[Rect2]:
	var blocked: Array[Rect2] = [
		Rect2(560, 470, 160, 140),
		Rect2(470, 250, 340, 220),
	]
	if north_open:
		blocked.append(Rect2(640, 100, 160, 150))
	if south_open:
		blocked.append(Rect2(568, 470, 200, 160))
	if east_open:
		blocked.append(Rect2(1040, 280, 180, 160))
	if west_open:
		blocked.append(Rect2(60, 280, 180, 160))
	return blocked


static func _place_holes(room: Room, kind: String, rng: RandomNumberGenerator, blocked: Array[Rect2]) -> void:
	if kind == "shop" or kind == "item":
		return
	var holes: Array[String] = ["hole-a.png", "hole-b.png", "hole-c.png"]
	var spots: Array[Vector2] = [Vector2(210, 200), Vector2(1060, 520), Vector2(250, 500)]
	var count: int = 1 if kind == "boss" else 2
	var pits := StaticBody2D.new()
	pits.name = "Pits"
	# Layer 6 stops the player. Shots use layers 1 and 3, so they pass over the hole.
	pits.collision_layer = 32
	pits.collision_mask = 0
	room.get_node("Walls").add_child(pits)
	for i: int in count:
		var spot: Vector2 = spots[(i + rng.randi_range(0, 2)) % spots.size()]
		if _hits(spot, Vector2(90, 70), blocked):
			continue
		var hole := Sprite2D.new()
		var albedo: String = holes[i % holes.size()]
		hole.texture = lit_texture(KIT + albedo, KIT + albedo.replace(".png", "-n.png"))
		hole.position = spot
		hole.scale = Vector2(0.62, 0.62)
		hole.z_index = 0
		room.get_node("Holes").add_child(hole)
		var shape := CollisionShape2D.new()
		var circle := CircleShape2D.new()
		circle.radius = 42.0
		shape.shape = circle
		shape.position = spot
		pits.add_child(shape)
		blocked.append(Rect2(spot - Vector2(70, 55), Vector2(140, 110)))


static func _place_props(room: Room, kind: String, is_start: bool, rng: RandomNumberGenerator, blocked: Array[Rect2]) -> void:
	var layout: Array = _layout(kind, is_start, rng)
	for item: Dictionary in layout:
		var spot: Vector2 = item["pos"]
		var size: Vector2 = item["size"]
		if _hits(spot, size, blocked):
			continue
		_add_prop(room, str(item["tex"]), spot, float(item["scale"]), size)
		blocked.append(Rect2(spot - size * 0.5, size).grow(16.0))


static func _layout(kind: String, is_start: bool, rng: RandomNumberGenerator) -> Array:
	var flip: float = -1.0 if rng.randf() < 0.5 else 1.0
	if is_start:
		return [
			{"tex": "crates.png", "pos": Vector2(250, 250), "scale": 0.42, "size": Vector2(120, 70)},
			{"tex": "barrels.png", "pos": Vector2(1040, 250), "scale": 0.55, "size": Vector2(50, 46)},
			{"tex": "tires.png", "pos": Vector2(1080, 500), "scale": 0.55, "size": Vector2(54, 48)},
		]
	if kind == "shop":
		return [
			{"tex": "barrels.png", "pos": Vector2(1080, 230), "scale": 0.5, "size": Vector2(48, 44)},
			{"tex": "tires-low.png", "pos": Vector2(200, 500), "scale": 0.55, "size": Vector2(52, 44)},
		]
	if kind == "item":
		return [
			{"tex": "crates.png", "pos": Vector2(240, 230), "scale": 0.4, "size": Vector2(116, 68)},
			{"tex": "engine.png", "pos": Vector2(1040, 500), "scale": 0.42, "size": Vector2(90, 60)},
		]
	if kind == "boss":
		return [
			{"tex": "wreck.png", "pos": Vector2(250, 230), "scale": 0.42, "size": Vector2(150, 70)},
			{"tex": "compressor.png", "pos": Vector2(1040, 500), "scale": 0.38, "size": Vector2(80, 70)},
			{"tex": "barrel-down.png", "pos": Vector2(220, 500), "scale": 0.5, "size": Vector2(70, 40)},
		]
	var car: String = "pickup.png" if flip > 0.0 else "wreck.png"
	return [
		{"tex": car, "pos": Vector2(250, 230), "scale": 0.42, "size": Vector2(150, 72)},
		{"tex": "crates.png", "pos": Vector2(1040, 230), "scale": 0.4, "size": Vector2(120, 68)},
		{"tex": "compressor.png", "pos": Vector2(220, 500), "scale": 0.36, "size": Vector2(76, 68)},
		{"tex": "barrels.png", "pos": Vector2(1080, 500), "scale": 0.52, "size": Vector2(48, 44)},
		{"tex": "tires.png", "pos": Vector2(980, 430), "scale": 0.5, "size": Vector2(50, 44)},
		{"tex": "machine.png", "pos": Vector2(300, 400), "scale": 0.38, "size": Vector2(90, 50)},
		{"tex": "rubble.png", "pos": Vector2(1000, 250), "scale": 0.34, "size": Vector2(70, 40)},
	]


static func _add_prop(room: Room, texture_name: String, spot: Vector2, scale_v: float, size: Vector2) -> void:
	var prop: Node2D = PROP_SCENE.instantiate() as Node2D
	prop.position = spot
	prop.z_index = 1
	room.get_node("Obstacles").add_child(prop)
	var albedo: String = KIT + texture_name
	var normal: String = KIT + texture_name.replace(".png", "-n.png")
	if prop.has_method("setup"):
		prop.call("setup", lit_texture(albedo, normal), size, 0.0)
	var sprite: Sprite2D = prop.get_node_or_null("Sprite") as Sprite2D
	if sprite != null:
		sprite.scale = Vector2(scale_v, scale_v)
		sprite.position = Vector2(0, -size.y * 0.35)
		sprite.texture = lit_texture(albedo, normal)
		sprite.light_mask = 1


static func _place_shop_van(room: Room) -> void:
	_add_prop(room, "camper.png", Vector2(250, 250), 0.42, Vector2(150, 72))
	var van: Node = room.get_node("Obstacles").get_child(room.get_node("Obstacles").get_child_count() - 1)
	van.name = "CamperVan"
	_add_named_prop(room, "ShopDealer", lit_texture(DEALER_ALBEDO, DEALER_NORMAL), Vector2(360, 292), 0.72, Vector2(46, 42))


static func _add_named_prop(room: Room, prop_name: String, texture: Texture2D, spot: Vector2, scale_v: float, size: Vector2) -> void:
	var prop: Node2D = PROP_SCENE.instantiate() as Node2D
	prop.name = prop_name
	prop.position = spot
	prop.z_index = 1
	room.get_node("Obstacles").add_child(prop)
	if prop.has_method("setup"):
		prop.call("setup", texture, size, 0.0)
	var sprite: Sprite2D = prop.get_node_or_null("Sprite") as Sprite2D
	if sprite != null:
		sprite.scale = Vector2(scale_v, scale_v)
		sprite.position = Vector2(0, -size.y * 0.35)
		sprite.texture = texture
		sprite.light_mask = 1


static func _place_breakables(room: Room, kind: String, is_start: bool, rng: RandomNumberGenerator, blocked: Array[Rect2]) -> void:
	if kind != "combat" or is_start:
		return
	var crate_spots: Array[Vector2] = [Vector2(360, 180), Vector2(900, 180), Vector2(180, 360)]
	var placed: int = 0
	for spot: Vector2 in crate_spots:
		if placed >= 2:
			break
		if _hits(spot, Vector2(48, 44), blocked):
			continue
		_add_crate(room, spot)
		blocked.append(Rect2(spot - Vector2(28, 26), Vector2(56, 52)))
		placed += 1
	var oil_spots: Array[Vector2] = [Vector2(980, 470), Vector2(300, 470), Vector2(980, 400), Vector2(180, 430)]
	if rng.randf() < 0.5:
		oil_spots.reverse()
	var oil_placed: bool = false
	for oil_spot: Vector2 in oil_spots:
		if _hits(oil_spot, Vector2(40, 40), blocked):
			continue
		_add_oil(room, oil_spot)
		blocked.append(Rect2(oil_spot - Vector2(28, 28), Vector2(56, 56)))
		oil_placed = true
		break
	if not oil_placed:
		for y: int in range(180, 540, 40):
			for x: int in range(160, 1120, 40):
				var spot := Vector2(x, y)
				if _hits(spot, Vector2(40, 40), blocked):
					continue
				_add_oil(room, spot)
				oil_placed = true
				break
			if oil_placed:
				break


static func _add_crate(room: Room, spot: Vector2) -> void:
	var crate: Node2D = CRATE_SCENE.instantiate() as Node2D
	crate.position = spot
	crate.z_index = 1
	room.get_node("Breakables").add_child(crate)
	var body: Sprite2D = crate.get_node_or_null("Visual/Body") as Sprite2D
	if body != null:
		body.texture = lit_texture(KIT + "crate.png", KIT + "crate-n.png")
		body.light_mask = 1
		body.scale = Vector2(0.62, 0.62)


static func _add_oil(room: Room, spot: Vector2) -> void:
	var barrel: Node2D = OIL_SCENE.instantiate() as Node2D
	barrel.name = "OilBarrel"
	barrel.position = spot
	barrel.z_index = 1
	room.get_node("Breakables").add_child(barrel)
	var body: Sprite2D = barrel.get_node_or_null("Visual/Body") as Sprite2D
	if body != null:
		body.texture = lit_texture("res://assets/sprites/scrapyard/oil_barrel.png", "res://assets/sprites/scrapyard/oil_barrel_n.png")
		body.light_mask = 1
		body.scale = Vector2(1.45, 1.45)


static func _place_enemies(room: Room, kind: String, rng: RandomNumberGenerator, blocked: Array[Rect2]) -> void:
	var enemies: Node2D = room.get_node("Enemies") as Node2D
	if kind == "boss":
		var boss: Node2D = BOSS.instantiate() as Node2D
		boss.position = Vector2(640, 300)
		enemies.add_child(boss)
		_spawn(enemies, SPIDER, Vector2(420, 280), blocked)
		_spawn(enemies, SPIDER, Vector2(860, 300), blocked)
		return
	var spots: Array[Vector2] = [
		Vector2(400, 250), Vector2(860, 250), Vector2(430, 430), Vector2(840, 430), Vector2(640, 250)
	]
	var count: int = 4
	for i: int in count:
		var scene: PackedScene = SPIDER
		if i == 2:
			scene = DRONE
		elif i == 3 and rng.randf() < 0.55:
			scene = CHARGER
		_spawn(enemies, scene, spots[i], blocked)


static func _spawn(enemies: Node2D, scene: PackedScene, spot: Vector2, blocked: Array[Rect2]) -> void:
	var place: Vector2 = spot
	if _hits(place, Vector2(36, 36), blocked):
		place += Vector2(0, 36)
	var enemy: Node2D = scene.instantiate() as Node2D
	enemy.position = place
	enemies.add_child(enemy)


static func _hits(spot: Vector2, size: Vector2, blocked: Array[Rect2]) -> bool:
	var rect := Rect2(spot - size * 0.5, size)
	for other: Rect2 in blocked:
		if rect.intersects(other):
			return true
	return false
