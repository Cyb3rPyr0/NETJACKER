extends Node
## Headless stills: forge room + player hurt overlay (see capture_hurt_stills.gd).

const ROOM: PackedScene = preload("res://scenes/render/test_room.tscn")
const DRONE: PackedScene = preload("res://scenes/render/test_drone.tscn")
const MEDIA := "/cursor/stores/bc-7d6790d9-6d59-428c-b898-9b59c55e08ef/media"
const Graphics := preload("res://scripts/autoload/graphics.gd")

var _mobile_vertical := false
var _file_stem := "player-hurt-ingame-forge"
var _room: Node3D
var _foe: Node3D
var _staged := false
var _hurt_at := -1.0
var _t := 0.0
var _shot_done := [false, false, false, false]
var _saved_times: Array[float] = []
var _quit_at := 3.5

func _ready() -> void:
	_mobile_vertical = bool(get_meta("mobile_vertical", false))
	if _mobile_vertical:
		_file_stem = "player-hurt-ingame-mobile-vertical"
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
	await get_tree().create_timer(0.5).timeout
	_stage()
	_staged = true
	print("HURT_STILLS_STAGED layout=", _file_stem)

func _stage() -> void:
	var player: Node3D = _room.get_node("Player")
	player.set("safe", false)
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

func _process(delta: float) -> void:
	if not _staged:
		return
	_t += delta
	if _hurt_at < 0.0 and _t > 0.35:
		_hurt_at = _t
		var player: Node3D = _room.get_node("Player")
		player.call("take_damage", 1, Vector2.LEFT, 0.0, _foe)
		print("HURT_STILLS_DAMAGE t=", _t)
	if _hurt_at >= 0.0:
		var marks: Array[float] = [0.02, 0.05, 0.09, 0.13]
		for i in range(marks.size()):
			if not _shot_done[i] and _t - _hurt_at >= marks[i]:
				_shot_done[i] = true
				_queue_still(i + 1, _t - _hurt_at)
	if _t >= _quit_at:
		print("HURT_STILLS_DONE count=", _saved_times.size())
		get_tree().quit()

func _queue_still(index: int, since: float) -> void:
	get_tree().create_timer(0.001).timeout.connect(func() -> void:
		_capture_still(index, since)
	)

func _capture_still(index: int, since: float) -> void:
	await RenderingServer.frame_post_draw
	var vp := get_viewport()
	if vp == null:
		return
	var tex := vp.get_texture()
	if tex == null:
		return
	var path := "%s/%s-%02d.png" % [MEDIA, _file_stem, index]
	var err := tex.get_image().save_png(path)
	if err != OK:
		push_error("save_png failed %s err=%s" % [path, err])
		return
	_saved_times.append(since)
	print("HURT_STILLS_SAVED ", path, " since_hurt=", since)