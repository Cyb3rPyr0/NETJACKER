extends Node
## Headless hurt flash video + UI-over-flash still (see capture_hurt_media.gd).

const ROOM: PackedScene = preload("res://scenes/render/test_room.tscn")
const DRONE: PackedScene = preload("res://scenes/render/test_drone.tscn")
const MEDIA := "/cursor/stores/bc-7d6790d9-6d59-428c-b898-9b59c55e08ef/media"
const Graphics := preload("res://scripts/autoload/graphics.gd")
const HitFeel := preload("res://scripts/render/hit_feel.gd")
const IMPACT_PEAK := 0.14
const FPS := 30
const VIDEO_SECONDS := 0.55

var _mobile_vertical := false
var _video_name := "player-hurt-slide-video-forge-1280x720.mp4"
var _still_name := "player-hurt-ui-over-flash-forge-1280x720.png"
var _room: Node3D
var _foe: Node3D
var _tmpdir := ""

func _ready() -> void:
	_mobile_vertical = bool(get_meta("mobile_vertical", false))
	if _mobile_vertical:
		_video_name = "player-hurt-slide-video-mobile-vertical-720x1280.mp4"
		_still_name = "player-hurt-ui-over-flash-mobile-vertical-720x1280.png"
		DisplayServer.window_set_size(Vector2i(720, 1280))
		get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
		var settings_boot := get_node_or_null("/root/GameSettings")
		if settings_boot != null:
			settings_boot.graphics = Graphics.new(true)
			Graphics.live = settings_boot.graphics
	else:
		DisplayServer.window_set_size(Vector2i(1280, 720))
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
	await get_tree().create_timer(0.25).timeout
	await _capture_media()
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
	var touch := _room.get_node_or_null("Touch")
	if touch != null and touch.has_method("_set_touch"):
		touch.call("_set_touch", _mobile_vertical)

func _capture_media() -> void:
	var player: Node3D = _room.get_node("Player")
	var feel: Node = HitFeel.of(player)
	if feel == null:
		push_error("no HitFeel node")
		return
	await _apply_damage(player, feel)
	_dir_mkdir()
	feel.set_process(false)
	var frame_count := int(ceilf(VIDEO_SECONDS * float(FPS)))
	var peak_pink := 0
	for i in range(frame_count):
		var t := float(i) / float(FPS)
		var strength := clampf(1.0 - t / IMPACT_PEAK, 0.0, 1.0)
		feel.set("_impact", IMPACT_PEAK * strength)
		feel.call("_paint")
		if i < 2 and player.has_method("_paint_body"):
			player.call("_paint_body", Color.WHITE)
		elif player.has_method("end_hit_flash"):
			player.call("end_hit_flash")
		var hud := _room.get_node_or_null("Hud")
		if hud != null and hud.has_method("_on_health"):
			hud.call("_on_health", int(player.get("health")), int(player.get("max_health")))
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var img := _grab_frame()
		peak_pink = maxi(peak_pink, _pink_samples(img))
		img.save_png("%s/frame_%04d.png" % [_tmpdir, i])
	var video_path := "%s/%s" % [MEDIA, _video_name]
	_encode_video(video_path, frame_count)
	print("HURT_MEDIA_VIDEO ", video_path, " peak_pink_samples=", peak_pink)
	if peak_pink < 80:
		push_error("HURT_MEDIA_VERIFY failed: overlay not visible in captured frames")

func _apply_damage(player: Node3D, feel: Node) -> void:
	var max_h: int = int(player.get("max_health"))
	player.set("health", max_h)
	player.set("hit_invulnerable", false)
	player.set("invulnerable", false)
	if player.has_method("end_hit_flash"):
		player.call("end_hit_flash")
	feel.set("_impact", 0.0)
	feel.call("_paint")
	await get_tree().process_frame
	var health_before: int = int(player.get("health"))
	player.call("take_damage", 1, Vector2.LEFT, 0.0, null)
	if int(player.get("health")) >= health_before:
		HitFeel.player_hurt(player, Vector2.LEFT, 1, null)
	await get_tree().process_frame
	await get_tree().process_frame
	print("HURT_MEDIA_DAMAGE health ", health_before, " -> ", int(player.get("health")))

func _dir_mkdir() -> void:
	_tmpdir = "/tmp/hurt_media_%s" % ("portrait" if _mobile_vertical else "landscape")
	if DirAccess.dir_exists_absolute(_tmpdir):
		var here := DirAccess.open(_tmpdir)
		if here != null:
			for name: String in here.get_files():
				here.remove(name)
	else:
		DirAccess.make_dir_recursive_absolute(_tmpdir)

func _encode_video(out_path: String, frames: int) -> void:
	var pattern := "%s/frame_%%04d.png" % _tmpdir
	var cmd := [
		"ffmpeg", "-y", "-framerate", str(FPS), "-i", pattern,
		"-frames:v", str(frames),
		"-c:v", "libx264", "-pix_fmt", "yuv420p", "-crf", "26",
		"-movflags", "+faststart", out_path,
	]
	OS.execute(cmd[0], cmd.slice(1))

func _grab_frame() -> Image:
	var img := get_viewport().get_texture().get_image()
	if img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)
	return img

func _pink_samples(img: Image) -> int:
	var count := 0
	var w := img.get_width()
	var h := img.get_height()
	for y in range(0, h, 5):
		for x in range(0, w, 5):
			var c := img.get_pixel(x, y)
			if c.r > 0.55 and c.g < 0.42 and c.b > 0.22:
				count += 1
	return count