extends Node
## Headless stills: forge room + player hurt overlay (see capture_hurt_stills.gd).

const ROOM: PackedScene = preload("res://scenes/render/test_room.tscn")
const DRONE: PackedScene = preload("res://scenes/render/test_drone.tscn")
const MEDIA := "/cursor/stores/bc-7d6790d9-6d59-428c-b898-9b59c55e08ef/media"
const Graphics := preload("res://scripts/autoload/graphics.gd")
const HitFeel := preload("res://scripts/render/hit_feel.gd")
const IMPACT_PEAK := 0.14

var _mobile_vertical := false
var _file_stem := "player-hurt-ingame-forge-hit"
var _room: Node3D
var _foe: Node3D

func _ready() -> void:
	_mobile_vertical = bool(get_meta("mobile_vertical", false))
	if _mobile_vertical:
		_file_stem = "player-hurt-ingame-mobile-vertical-hit"
		DisplayServer.window_set_size(Vector2i(720, 1280))
		get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
		var settings_boot := get_node_or_null("/root/GameSettings")
		if settings_boot != null:
			settings_boot.graphics = Graphics.new(true)
			Graphics.live = settings_boot.graphics
	_room = ROOM.instantiate() as Node3D
	add_child(_room)
	await get_tree().process_frame
	_room.call("_on_menu_level", "forge")
	var waited := 0.0
	while waited < 30.0:
		var menu := _room.get_node_or_null("MainMenu")
		var loader := _room.get_node_or_null("Loader")
		var loading := loader != null and bool(loader.get("busy"))
		var player: Node = _room.get_node("Player")
		if bool(player.visible) and (menu == null or not bool(menu.visible)) and not loading:
			break
		await get_tree().process_frame
		waited += get_process_delta_time()
	await get_tree().create_timer(0.4).timeout
	_stage()
	print("HURT_STILLS_STAGED layout=", _file_stem)
	await get_tree().create_timer(0.25).timeout
	await _hurt_capture_pass()
	get_tree().quit()

func _stage() -> void:
	var player: Node3D = _room.get_node("Player")
	player.set("safe", false)
	player.set("invulnerable", false)
	player.set("hit_invulnerable", false)
	player.set("shielded", false)
	_room.set("_on_main_menu", false)
	for node in get_tree().get_nodes_in_group("enemy"):
		if is_instance_valid(node):
			node.set("visible", false)
	_foe = DRONE.instantiate() as Node3D
	_room.add_child(_foe)
	_foe.global_position = player.global_position + Vector3(2.8, 0, 0)
	_foe.set_physics_process(false)
	var settings := get_node_or_null("/root/GameSettings")
	if settings != null:
		settings.get("graphics").values.zoom = 130
		settings.get("graphics").values.debris = false
		settings.get("graphics").values.shake = true
		settings.call("apply_graphics")
		var fps: CanvasItem = settings.get("_fps")
		if fps != null:
			fps.visible = false
	if _mobile_vertical:
		var touch := _room.get_node_or_null("Touch")
		if touch != null and touch.has_method("_set_touch"):
			touch.call("_set_touch", true)

func _hurt_capture_pass() -> void:
	var player: Node3D = _room.get_node("Player")
	var max_h: int = int(player.get("max_health"))
	player.set("health", max_h)
	if player.has_method("end_hit_flash"):
		player.call("end_hit_flash")
	await get_tree().process_frame
	var health_before: int = int(player.get("health"))
	player.call("take_damage", 1, Vector2.LEFT, 0.0, null)
	await get_tree().process_frame
	var health_after: int = int(player.get("health"))
	print("HURT_STILLS_DAMAGE health ", health_before, " -> ", health_after)
	var feel: Node = HitFeel.of(player)
	if health_after >= health_before:
		HitFeel.player_hurt(player, Vector2.LEFT, 1, null)
		print("HURT_STILLS_FORCED player_hurt")
	await get_tree().process_frame
	if feel == null:
		push_error("no HitFeel node")
		return
	feel.set_process(false)
	var strengths := [1.0, 0.92, 0.78, 0.62]
	for i in range(strengths.size()):
		var strength: float = strengths[i]
		feel.set("_impact", IMPACT_PEAK * strength)
		feel.call("_paint")
		await RenderingServer.frame_post_draw
		var path := await _save_png(i + 1, strengths[i])
		print("HURT_STILLS_SAVED ", path, " impact=", strengths[i])
		await get_tree().process_frame
	print("HURT_STILLS_DONE count=", strengths.size())

func _save_png(index: int, _strength: float) -> String:
	var path := "%s/%s-%02d.png" % [MEDIA, _file_stem, index]
	_grab_frame().save_png(path)
	return path

func _grab_frame() -> Image:
	var img := get_viewport().get_texture().get_image()
	if img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)
	var data := img.get_data()
	for i in range(3, data.size(), 4):
		if data[i] < 128 and (data[i - 3] + data[i - 2] + data[i - 1]) > 6:
			data[i] = 255
	img.set_data(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8, data)
	return img