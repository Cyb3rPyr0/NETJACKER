extends Node
## Builds sample scrapyard rooms and saves screenshots for visual review.

const OUT_DIR: String = "/cursor/stores/self/media/scrapyard"
const ROOM_SCENE: PackedScene = preload("res://scenes/rooms/scrapyard_room.tscn")
const SHOP_SCENE: PackedScene = preload("res://scenes/rooms/scrapyard_shop.tscn")
const ITEM_SCENE: PackedScene = preload("res://scenes/rooms/scrapyard_item.tscn")
const BOSS_SCENE: PackedScene = preload("res://scenes/rooms/scrapyard_boss.tscn")
const TIRE_SCENE: PackedScene = preload("res://scenes/world/tire_stack.tscn")


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	await _capture_shapes()
	await _capture_close_prompts()
	await _capture_tire_break()
	await _capture_live_run()
	get_tree().quit()


func _capture_shapes() -> void:
	var shots: Array[Dictionary] = [
		{"scene": ROOM_SCENE, "kind": "combat", "shape": "wide", "name": "combat-wide", "seed": 11},
		{"scene": ROOM_SCENE, "kind": "combat", "shape": "l", "name": "combat-l", "seed": 22},
		{"scene": ROOM_SCENE, "kind": "combat", "shape": "t", "name": "combat-t", "seed": 33},
		{"scene": ROOM_SCENE, "kind": "combat", "shape": "cut", "name": "combat-cut", "seed": 44},
		{"scene": ROOM_SCENE, "kind": "combat", "shape": "block", "name": "combat-block", "seed": 55},
		{"scene": ROOM_SCENE, "kind": "combat", "shape": "small", "name": "combat-small", "seed": 66},
		{"scene": ROOM_SCENE, "kind": "combat", "shape": "plus", "name": "combat-plus", "seed": 71},
		{"scene": ROOM_SCENE, "kind": "combat", "shape": "u", "name": "combat-u", "seed": 72},
		{"scene": ROOM_SCENE, "kind": "combat", "shape": "hall", "name": "combat-hall", "seed": 73},
		{"scene": ROOM_SCENE, "kind": "combat", "shape": "alcove", "name": "combat-alcove", "seed": 74},
		{"scene": ROOM_SCENE, "kind": "combat", "shape": "twin", "name": "combat-twin", "seed": 75},
		{"scene": ROOM_SCENE, "kind": "combat", "shape": "notch", "name": "combat-notch", "seed": 76},
		{"scene": SHOP_SCENE, "kind": "shop", "shape": "wide", "name": "shop", "seed": 77},
		{"scene": ITEM_SCENE, "kind": "item", "shape": "wide", "name": "reward", "seed": 88},
		{"scene": BOSS_SCENE, "kind": "boss", "shape": "wide", "name": "boss", "seed": 99},
	]
	var open: Array[Vector2i] = [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]
	for shot: Dictionary in shots:
		var room: Room = (shot["scene"] as PackedScene).instantiate() as Room
		room.call("build_scrapyard", str(shot["kind"]), int(shot["seed"]), str(shot["shape"]), open, false)
		room.configure(open)
		add_child(room)
		room.activate()
		if room.has_method("activate") and str(shot["kind"]) == "item":
			pass
		var camera: Camera2D = Camera2D.new()
		camera.position = room.size * 0.5
		camera.zoom = Vector2(1280.0 / room.size.x, 720.0 / room.size.y)
		camera.enabled = true
		room.add_child(camera)
		await get_tree().process_frame
		await get_tree().process_frame
		await get_tree().create_timer(0.15).timeout
		_save_view(str(shot["name"]))
		room.queue_free()
		await get_tree().process_frame


func _capture_close_prompts() -> void:
	await _capture_close_room(SHOP_SCENE, "shop", 77, "Offer1", "shop-close")
	await _capture_close_room(ITEM_SCENE, "item", 88, "Choice1", "reward-close")


func _capture_close_room(scene: PackedScene, kind: String, seed_value: int, target_name: String, shot_name: String) -> void:
	var open: Array[Vector2i] = [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]
	var room: Room = scene.instantiate() as Room
	room.call("build_scrapyard", kind, seed_value, "wide", open, false)
	room.configure(open)
	add_child(room)
	room.activate()
	var camera: Camera2D = Camera2D.new()
	camera.position = Vector2(576, 352)
	camera.enabled = true
	room.add_child(camera)
	await get_tree().process_frame
	await get_tree().create_timer(0.35).timeout
	var target: Node2D = room.get_node_or_null(target_name) as Node2D
	var player: Node2D = load("res://scenes/player/player.tscn").instantiate() as Node2D
	room.add_child(player)
	var player_camera: Camera2D = player.get_node_or_null("Camera2D") as Camera2D
	if player_camera != null:
		player_camera.enabled = false
	if target != null:
		player.global_position = target.global_position + Vector2(0, 40)
	await get_tree().physics_frame
	await get_tree().physics_frame
	await get_tree().create_timer(0.1).timeout
	_save_view(shot_name)
	room.queue_free()
	await get_tree().process_frame


func _capture_tire_break() -> void:
	var room: Room = ROOM_SCENE.instantiate() as Room
	var open: Array[Vector2i] = [Vector2i.DOWN]
	room.call("build_scrapyard", "combat", 1234, "wide", open, true)
	room.configure(open)
	add_child(room)
	room.activate()
	var camera: Camera2D = Camera2D.new()
	camera.position = Vector2(576, 352)
	camera.enabled = true
	room.add_child(camera)
	await get_tree().process_frame
	await get_tree().create_timer(0.1).timeout
	_save_view("tire-before")
	var tire: Breakable = null
	for child: Node in room.get_node("Breakables").get_children():
		if child is Breakable and str(child.name).begins_with("Tire"):
			tire = child as Breakable
			break
	if tire == null:
		for child: Node in room.get_node("Breakables").get_children():
			if child is Breakable and (child as Node).get_node_or_null("Visual/Body") != null:
				var body: Sprite2D = child.get_node("Visual/Body") as Sprite2D
				if body != null and body.texture != null and str(body.texture.resource_path).contains("tire_stack"):
					tire = child as Breakable
					break
	if tire != null:
		print("BREAKING TIRE AT ", tire.position)
		tire.take_damage(99.0, Vector2.RIGHT)
	else:
		print("NO TIRE STACK FOUND")
	await get_tree().process_frame
	await get_tree().create_timer(0.2).timeout
	_save_view("tire-after")
	room.queue_free()
	await get_tree().process_frame


func _capture_live_run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	main.call("_on_menu_start")
	await get_tree().process_frame
	await get_tree().create_timer(0.2).timeout
	_save_view("lounge")
	main.call("_start_run", "floor_1")
	await get_tree().process_frame
	await get_tree().create_timer(0.25).timeout
	_save_view("run-start-combat")
	main.queue_free()
	await get_tree().process_frame


func _save_view(name: String) -> void:
	var image: Image = get_viewport().get_texture().get_image()
	if image == null:
		print("NO IMAGE ", name)
		return
	var path: String = OUT_DIR.path_join(name + ".png")
	image.save_png(path)
	print("SAVED ", path)
