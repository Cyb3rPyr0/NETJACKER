extends Node
## Builds each kit room kind, checks doors, enemies, and props, and saves a play frame.

const OUT := "/cursor/stores/self/media/scrapyard-aaa/kit/playable-room.png"
const SHOP_OUT := "/cursor/stores/self/media/scrapyard-aaa/kit/playable-shop.png"
const CLOSED_OUT := "/cursor/stores/self/media/scrapyard-aaa/kit/playable-closed.png"
const ROOM_SCENE: PackedScene = preload("res://scenes/rooms/scrapyard_room.tscn")
const SHOP_SCENE: PackedScene = preload("res://scenes/rooms/scrapyard_shop.tscn")
const ITEM_SCENE: PackedScene = preload("res://scenes/rooms/scrapyard_item.tscn")
const BOSS_SCENE: PackedScene = preload("res://scenes/rooms/scrapyard_boss.tscn")
const PLAYER_SCENE: PackedScene = preload("res://scenes/player/player.tscn")

var _failed: int = 0


func _ready() -> void:
	await _check_room(ROOM_SCENE, "combat", false, [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT], "combat")
	await _check_room(ROOM_SCENE, "combat", true, [Vector2i.RIGHT], "closed")
	await _check_room(SHOP_SCENE, "shop", false, [Vector2i.DOWN, Vector2i.UP], "shop")
	await _check_room(ITEM_SCENE, "item", false, [Vector2i.UP], "")
	await _check_room(BOSS_SCENE, "boss", false, [Vector2i.DOWN], "")
	var layout: Resource = FloorGenerator.generate(_rng())
	if layout == null:
		_fail("floor generator returned nothing")
	else:
		var cells: Array = layout.get("cells")
		for cell: Vector2i in cells:
			print("FLOOR rooms ", cells.size())
	if _failed == 0:
		print("KIT PLAY CHECK OK")
	else:
		print("KIT PLAY CHECK FAILED ", _failed)
	get_tree().quit()


func _rng() -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	return rng


func _check_room(scene: PackedScene, kind: String, is_start: bool, open: Array, capture: String) -> void:
	var room: Room = scene.instantiate() as Room
	var dirs: Array[Vector2i] = []
	for direction: Vector2i in open:
		dirs.append(direction)
	room.call("build_scrapyard", kind, 21, "wide", dirs, is_start)
	room.configure(dirs)
	add_child(room)
	var player: Node2D = null
	if capture != "":
		player = PLAYER_SCENE.instantiate() as Node2D
		player.position = room.get_player_spawn()
		add_child(player)
		var camera: Camera2D = player.get_node("Camera2D") as Camera2D
		camera.zoom = Vector2.ONE
		camera.position_smoothing_enabled = false
		camera.top_level = true
		camera.global_position = Vector2(640, 360)
		camera.limit_left = 0
		camera.limit_top = 0
		camera.limit_right = 1280
		camera.limit_bottom = 720
	await get_tree().process_frame
	await get_tree().process_frame
	room.activate()
	await get_tree().physics_frame
	if room.size != Vector2(1280, 720):
		_fail("%s size %s" % [kind, room.size])
	var enemies: int = room.get_node("Enemies").get_child_count()
	if is_start or kind == "shop" or kind == "item":
		if enemies != 0:
			_fail("%s start/shop/item has enemies" % kind)
	elif enemies < 1:
		_fail("%s has no enemies" % kind)
	if kind == "boss" and room.get_tree().get_nodes_in_group("boss").is_empty():
		_fail("boss missing")
	var props: int = room.get_node("Obstacles").get_child_count()
	if props < 1:
		_fail("%s has no props" % kind)
	var lights: int = 0
	for child: Node in room.get_node("Lights").get_children():
		if child is PointLight2D:
			lights += 1
	if lights < 6:
		_fail("%s lights %d" % [kind, lights])
	var west: Door = room.get_node("Doors/DoorWest") as Door
	if west.enabled != dirs.has(Vector2i.LEFT):
		_fail("%s west door state" % kind)
	if capture != "":
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var img: Image = get_viewport().get_texture().get_image()
		var path: String = OUT
		if capture == "shop":
			path = SHOP_OUT
		elif capture == "closed":
			path = CLOSED_OUT
		img.save_png(path)
		print("CAPTURE ", path)
	print("ROOM ", kind, " enemies ", enemies, " props ", props, " lights ", lights)
	if player != null:
		player.queue_free()
	room.queue_free()
	await get_tree().process_frame


func _fail(message: String) -> void:
	_failed += 1
	print("FAIL ", message)
