extends Control
## Behind the main menu: the inside of a network jack, with the robot seated in the socket.

const Art := preload("res://scripts/render/hud/hud_art.gd")
const Graphics := preload("res://scripts/autoload/graphics.gd")
const Body := preload("res://scripts/render/test_player_body.gd")
const Toon := preload("res://scripts/render/test_toon.gd")
## Where the robot stands, as a share of the screen. Closer to the camera, centred across the screen.
const SPOT := Vector2(0.50, 0.80)
const SPOT_SIZE := 1.12
const VIEW := Vector2(520, 620)
## With a run to show beside it, the robot sits close to the camera. X is filled in _menu_spot().
const ASIDE := Vector2(0.0, 0.82)
const ASIDE_SIZE := 1.0
const Records := preload("res://scripts/autoload/run_records.gd")
const LastRun := preload("res://scripts/render/hud/last_run.gd")
## Match test_main_menu MENU_COL_RIGHT.
const MENU_COL_RIGHT := 600.0
const Parts := preload("res://scripts/render/robot/robot_parts.gd")
const EnvBiome := preload("res://scripts/render/env/env_biome.gd")
const Props := preload("res://scripts/render/test_prop_models.gd")
const Join := preload("res://scripts/render/mesh_join.gd")
## Extra set dressing in the menu view, as [model, x, z, yaw degrees].
## Pieces stand beside the robot, clear of the menu and of the figure.
const STAGE := {
	"plant": [["plant-console", -1.35, -3.45, 24.0], ["plant-crate", 2.85, -4.15, -14.0]],
	"forge": [["forge-ingots", -0.45, -3.85, 16.0], ["forge-toolbox", 2.75, -3.95, -18.0]],
	"undercity": [["sewer-firebarrel", 2.55, -4.15, 0.0], ["sewer-valve", 3.15, -5.05, -8.0]],
	"clinic": [["clinic-shelf", -1.15, -4.85, 6.0], ["clinic-cabinet", -0.55, -5.05, 0.0], ["clinic-cart", 2.65, -4.05, -16.0], ["clinic-monitor", 3.15, -4.95, -4.0]],
	"vault": [["vault-cart", -0.85, -3.65, 18.0], ["vault-cases", 2.35, -3.85, -12.0]],
	"market": [["market-fruit", -0.35, -3.75, 8.0], ["market-vend1", 2.85, -4.25, -6.0]],
	"transit": [["transit-bench", -0.65, -4.85, 0.0], ["transit-bin", 2.75, -3.95, 0.0]],
	"casino": [["casino-planter", -0.35, -3.55, 10.0], ["casino-kiosk", 2.75, -3.65, -12.0]],
	"station": [["station-bench", -0.95, -4.65, 8.0], ["station-pot", 2.85, -3.95, 0.0]],
	"dojo": [["dojo-toro", -0.35, -4.25, 8.0], ["dojo-bonsai", 2.75, -3.75, -10.0]],
}
## Same pink as the NETJACKER logo type.
const LOGO_PINK := Color(239.0 / 255.0, 0.0, 145.0 / 255.0)
## Floors a run can visit. The menu before any run uses the assembly plant.
const FLOORS: Array[String] = ["plant", "forge", "undercity", "clinic", "vault", "market", "transit", "casino", "station", "dojo"]

## Dims the scene while a sub page is open.
var dim := false:
	set(v):
		dim = v
		if _front != null:
			_front.queue_redraw()

var _city := Control.new()
var _live := Control.new()
var _front := Control.new()
var _view: SubViewport
var _body: Node3D
var _hero: TextureRect
var _glow: GradientTexture2D
var _time := 0.0
var _aim_in := 2.5
var spot_at := SPOT
var _scale := 1.0
var _camera := Camera3D.new()
var _worn := ""
var _drop := 0.905
## Floor id whose walls and floor the menu is showing.
var theme_id := "plant"
var _room_view: SubViewport
var _room_tex: TextureRect
var _room_cam: Camera3D
var _room_root: Node3D
var _room_theme := ""

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 1))
	ramp.set_color(1, Color(1, 1, 1, 0))
	_glow = GradientTexture2D.new()
	_glow.gradient = ramp
	_glow.fill = GradientTexture2D.FILL_RADIAL
	_glow.fill_from = Vector2(0.5, 0.5)
	_glow.fill_to = Vector2(1.0, 0.5)
	for pair in [[_city, _draw_bay], [_live, _draw_live], [_front, _draw_front]]:
		var layer: Control = pair[0]
		layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.draw.connect(pair[1])
		add_child(layer)
	resized.connect(_place)
	set_process(false)

## Shows the menu for one floor. Unknown ids fall back to the assembly plant.
func set_floor_theme(id: String) -> void:
	theme_id = id if FLOORS.has(id) else "plant"
	_rebuild_room()
	_city.queue_redraw()
	_live.queue_redraw()
	_front.queue_redraw()

## Assembly plant before any run, and again after a completed run.
## A death keeps the floor that run ended on.
static func theme_from_records() -> String:
	var latest: Dictionary = Run.records.latest()
	if latest.is_empty() or Records.won(latest):
		return "plant"
	var title := Records.last_floor(latest)
	for id in FLOORS:
		if EnvBiome.title(id) == title:
			return id
	return "plant"

func wake(on: bool) -> void:
	if on and _view == null:
		_build_hero()
	if on:
		_ensure_room()
		_rebuild_room()
	if _view != null:
		_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
	if _room_view != null:
		_room_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
	set_process(on)

func _build_hero() -> void:
	_view = SubViewport.new()
	_view.size = Vector2i(VIEW)
	_view.own_world_3d = true
	_view.transparent_bg = true
	Graphics.follow(_view, Graphics.VIEW_GROUP)
	add_child(_view)
	var camera := _camera
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 2.7
	camera.position = Vector3(0, 1.6, 8)
	camera.rotation.x = -0.06
	_view.add_child(camera)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.7, -0.5, 0)
	_view.add_child(sun)
	_body = Body.new()
	_view.add_child(_body)
	_body.set_tint(Color(1.15, 1.15, 1.2))
	_body.face(Vector2(-0.6, 1.0))
	_body.set("_yaw", _body.get("_target_yaw"))
	_body.equip("pistol")
	Toon.unlit(_body)
	for i in 20:
		_body.animate(0.05, Vector2.ZERO, false)
	_hero = Art.icon(_view.get_texture(), 0)
	add_child(_hero)
	move_child(_hero, _front.get_index())
	_place()

## Dresses the robot in a finished run's build, or the plain one for an empty record.
func dress(record: Dictionary) -> void:
	var aside := not record.is_empty()
	spot_at = ASIDE if aside else SPOT
	_scale = ASIDE_SIZE if aside else SPOT_SIZE
	var gun := Records.weapon_id(record)
	var worn := Parts.worn(Records.items(record, "chips"))
	var key := gun + str(worn) + str(Parts.Paint.stamp)
	if _body != null and key != _worn:
		_worn = key
		for slot in Parts.SLOTS:
			_body.fit_part(slot, str(worn.get(slot, "")))
		_body.equip(gun)
		_body.repaint()
		Toon.unlit(_body)
		_camera.size = 2.7
		_camera.transform = Transform3D(Basis(Vector3.RIGHT, -0.06), Vector3(0, 1.6, 8))
		_drop = 0.905
		if _body.get("spider") != null:
			# Look down a little so all six legs show.
			var tilt := Basis(Vector3.RIGHT, -0.35)
			_camera.size = 4.4
			_camera.transform = Transform3D(tilt, Vector3(0, 0.95, 0) + tilt * Vector3(0, 0, 10))
			_drop = 0.5 + 0.95 * cos(0.35) / 4.4
			_body.get("spider").reset()
		elif _body.get("cabinet") != null:
			_camera.size = 3.5
			_camera.position.y = 1.9
			_drop = 0.5 + (1.9 - 0.5) / 3.5
		for i in 20:
			_body.animate(0.05, Vector2.ZERO, false)
	_place()

func _menu_spot() -> Vector2:
	var w := size.x
	if w < 2.0:
		return spot_at
	var right := w if spot_at != ASIDE else w - (LastRun.WIDE + 52.0)
	return Vector2((MENU_COL_RIGHT + right) * 0.5 / w, spot_at.y)

func _place() -> void:
	if _hero != null:
		var k := size.y / 720.0 * _scale
		_hero.size = VIEW * k
		var anchor := _menu_spot()
		# The feet sit about 90% down the view.
		_hero.position = size * anchor - Vector2(_hero.size.x * 0.5, _hero.size.y * _drop)
	_fit_room()
	_city.queue_redraw()
	_front.queue_redraw()

func _process(delta: float) -> void:
	_time += delta
	_body.animate(delta, Vector2.ZERO, false)
	_aim_in -= delta
	if _aim_in <= 0.0:
		_aim_in = randf_range(5.0, 8.0)
		_body.aim_weapon(Vector2(-1.0, 0.45))
	_live.queue_redraw()

func _look() -> Dictionary:
	match theme_id:
		"forge":
			return {"wall": Color(0.10, 0.07, 0.05), "plate": Color(0.18, 0.12, 0.08), "inner": Color(0.12, 0.08, 0.05), "edge": Color(0.42, 0.28, 0.16), "trim": Color(0.28, 0.18, 0.10), "accent": Color(0.95, 0.42, 0.12), "bolt": Color(0.55, 0.38, 0.22), "floor_a": Color(0.16, 0.11, 0.07), "floor_b": Color(0.12, 0.08, 0.05), "deck": Color(0.08, 0.05, 0.03), "beam": Color(0.07, 0.04, 0.03)}
		"undercity":
			return {"wall": Color(0.09, 0.08, 0.06), "plate": Color(0.20, 0.17, 0.13), "inner": Color(0.14, 0.12, 0.09), "edge": Color(0.38, 0.32, 0.24), "trim": Color(0.26, 0.22, 0.16), "accent": Color(0.72, 0.62, 0.28), "bolt": Color(0.40, 0.34, 0.24), "floor_a": Color(0.16, 0.14, 0.10), "floor_b": Color(0.12, 0.11, 0.08), "deck": Color(0.07, 0.08, 0.06), "beam": Color(0.05, 0.05, 0.04)}
		"clinic":
			return {"wall": Color(0.62, 0.68, 0.70), "plate": Color(0.78, 0.82, 0.84), "inner": Color(0.70, 0.76, 0.78), "edge": Color(0.46, 0.54, 0.56), "trim": Color(0.52, 0.60, 0.62), "accent": Color(0.12, 0.62, 0.78), "bolt": Color(0.40, 0.48, 0.50), "floor_a": Color(0.72, 0.78, 0.80), "floor_b": Color(0.64, 0.70, 0.72), "deck": Color(0.50, 0.58, 0.60), "beam": Color(0.42, 0.50, 0.52)}
		"vault":
			return {"wall": Color(0.03, 0.04, 0.06), "plate": Color(0.07, 0.09, 0.13), "inner": Color(0.04, 0.06, 0.09), "edge": Color(0.18, 0.28, 0.38), "trim": Color(0.12, 0.18, 0.26), "accent": Color(0.20, 0.78, 0.95), "bolt": Color(0.22, 0.32, 0.42), "floor_a": Color(0.06, 0.08, 0.12), "floor_b": Color(0.04, 0.05, 0.08), "deck": Color(0.02, 0.03, 0.05), "beam": Color(0.02, 0.03, 0.04)}
		"market":
			return {"wall": Color(0.08, 0.07, 0.12), "plate": Color(0.16, 0.14, 0.22), "inner": Color(0.10, 0.09, 0.15), "edge": Color(0.36, 0.28, 0.48), "trim": Color(0.24, 0.18, 0.32), "accent": Color(1.0, 0.28, 0.62), "bolt": Color(0.30, 0.72, 0.82), "floor_a": Color(0.14, 0.12, 0.18), "floor_b": Color(0.10, 0.09, 0.14), "deck": Color(0.06, 0.05, 0.09), "beam": Color(0.05, 0.04, 0.08)}
		"transit":
			return {"wall": Color(0.16, 0.20, 0.24), "plate": Color(0.28, 0.32, 0.36), "inner": Color(0.22, 0.26, 0.30), "edge": Color(0.48, 0.54, 0.58), "trim": Color(0.36, 0.42, 0.46), "accent": Color(0.95, 0.72, 0.18), "bolt": Color(0.55, 0.60, 0.64), "floor_a": Color(0.30, 0.34, 0.38), "floor_b": Color(0.24, 0.28, 0.32), "deck": Color(0.14, 0.17, 0.20), "beam": Color(0.12, 0.15, 0.18)}
		"casino":
			return {"wall": Color(0.12, 0.06, 0.10), "plate": Color(0.28, 0.10, 0.16), "inner": Color(0.18, 0.07, 0.12), "edge": Color(0.72, 0.56, 0.24), "trim": Color(0.48, 0.32, 0.14), "accent": Color(0.95, 0.72, 0.28), "bolt": Color(0.82, 0.64, 0.28), "floor_a": Color(0.32, 0.08, 0.14), "floor_b": Color(0.22, 0.06, 0.10), "deck": Color(0.10, 0.04, 0.07), "beam": Color(0.08, 0.03, 0.06)}
		"station":
			return {"wall": Color(0.12, 0.13, 0.14), "plate": Color(0.22, 0.23, 0.24), "inner": Color(0.16, 0.17, 0.18), "edge": Color(0.42, 0.44, 0.46), "trim": Color(0.30, 0.32, 0.34), "accent": Color(0.35, 0.78, 0.95), "bolt": Color(0.50, 0.52, 0.54), "floor_a": Color(0.20, 0.21, 0.22), "floor_b": Color(0.15, 0.16, 0.17), "deck": Color(0.08, 0.09, 0.10), "beam": Color(0.07, 0.08, 0.09)}
		"dojo":
			return {"wall": Color(0.16, 0.10, 0.08), "plate": Color(0.32, 0.20, 0.14), "inner": Color(0.62, 0.56, 0.44), "edge": Color(0.42, 0.26, 0.16), "trim": Color(0.48, 0.22, 0.16), "accent": Color(0.78, 0.16, 0.14), "bolt": Color(0.55, 0.40, 0.22), "floor_a": Color(0.55, 0.48, 0.32), "floor_b": Color(0.46, 0.40, 0.26), "deck": Color(0.22, 0.16, 0.10), "beam": Color(0.12, 0.08, 0.06)}
		_:
			return {"wall": Color(0.28, 0.32, 0.36), "plate": Color(0.46, 0.50, 0.54), "inner": Color(0.38, 0.43, 0.47), "edge": Color(0.62, 0.68, 0.72), "trim": Color(0.30, 0.46, 0.46), "accent": Color(0.78, 0.62, 0.16), "bolt": Color(0.22, 0.28, 0.32), "floor_a": Color(0.40, 0.44, 0.48), "floor_b": Color(0.34, 0.38, 0.42), "deck": Color(0.22, 0.26, 0.28), "beam": Color(0.18, 0.22, 0.24)}

func _ensure_room() -> void:
	if _room_view != null:
		return
	_room_view = SubViewport.new()
	_room_view.own_world_3d = true
	_room_view.transparent_bg = false
	_room_view.handle_input_locally = false
	Graphics.follow(_room_view, Graphics.VIEW_GROUP)
	add_child(_room_view)
	_room_cam = Camera3D.new()
	# Inside the room, aimed at the back wall so the wall fills the top of the frame.
	_room_cam.fov = 48.0
	_room_cam.position = Vector3(1.15, 1.48, 0.55)
	_room_view.add_child(_room_cam)
	_room_cam.look_at(Vector3(0.15, -0.62, -6.0))
	var world := Environment.new()
	world.background_mode = Environment.BG_COLOR
	world.background_color = Color(0.015, 0.016, 0.02)
	world.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.ambient_light_color = Color(0.55, 0.56, 0.58)
	world.ambient_light_energy = 0.7
	world.tonemap_exposure = 1.05
	var env := WorldEnvironment.new()
	env.environment = world
	_room_view.add_child(env)
	_room_tex = TextureRect.new()
	_room_tex.texture = _room_view.get_texture()
	_room_tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_room_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_room_tex.stretch_mode = TextureRect.STRETCH_SCALE
	_room_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_room_tex)
	move_child(_room_tex, 0)
	_fit_room()

func _fit_room() -> void:
	if _room_view == null or size.x < 2.0 or size.y < 2.0:
		return
	_room_view.size = Vector2i(int(size.x), int(size.y))

## Builds a dressed fight room for this floor. No doors, so no door labels.
func _rebuild_room() -> void:
	if _room_view == null:
		return
	if _room_theme == theme_id and _room_root != null:
		return
	_room_theme = theme_id
	if _room_root != null:
		_room_root.free()
	_room_root = Node3D.new()
	_room_view.add_child(_room_root)
	# Same key and fill the rooms use, so EnvLights can set this floor's mood.
	var key := DirectionalLight3D.new()
	key.name = "KeyLight"
	key.rotation_degrees = Vector3(-48.0, -32.0, 0.0)
	key.light_energy = 0.7
	key.shadow_enabled = true
	_room_root.add_child(key)
	var fill := OmniLight3D.new()
	fill.name = "FillLight"
	fill.position = Vector3(-4.0, 2.6, 1.5)
	fill.light_energy = 1.4
	fill.omni_range = 12.0
	_room_root.add_child(fill)
	var biome := theme_id
	# Forge and the plant dress their fight rooms. Other floors use the biome as the theme.
	var theme := "fight" if biome == "forge" or biome == "plant" else biome
	var outline := EnvRoom.rectangle(16.0, 12.0)
	# Seed 2 keeps the undercity channel beside the robot, with its curb, grate and bridge.
	var seed_value := 2 if biome == "undercity" else 11
	EnvRoom.build(_room_root, outline, [], seed_value, theme, biome)
	_stage(biome)
	_lift_forge(biome)
	_lift_vault(biome)

## Places this floor's own props where the menu camera can see them.
func _stage(biome: String) -> void:
	if not STAGE.has(biome):
		return
	for item in STAGE[biome]:
		_stand(biome, str(item[0]), float(item[1]), float(item[2]), float(item[3]))

func _stand(biome: String, stem: String, x: float, z: float, yaw: float) -> void:
	var piece: Node3D
	if stem.begins_with("plant-") or Props.Later.FITTINGS.has(stem):
		piece = Props.later(stem)
		piece.scale = Vector3.ONE * (1.0 if stem.begins_with("plant-") else 1.15)
	elif Props.has(stem):
		piece = Props.build(stem)
		piece.scale = Vector3.ONE * 1.15
	else:
		var packed: PackedScene = Join.scene("res://assets/models/props/%s.glb" % stem)
		if packed == null:
			return
		piece = packed.instantiate() as Node3D
		# Same paints the fight rooms use for this floor's furniture.
		Props.paint_kit(piece, stem.begins_with("vault-"), biome == "forge")
		piece.scale = Vector3.ONE * 1.15
	piece.position = Vector3(x, 0.0, z)
	piece.rotation_degrees.y = yaw
	_room_root.add_child(piece)

## Forge walls stay readable on the menu without new panels.
func _lift_forge(biome: String) -> void:
	if biome != "forge":
		return
	var lit: Vector4 = EnvLights.shown
	EnvLights.shown = Vector4(maxf(lit.x, 1.05), maxf(lit.y, 0.98), maxf(lit.z, 0.92), lit.w)
	RenderingServer.global_shader_parameter_set("room_light", EnvLights.shown)
	var world := _room_view.get_world_3d()
	if world != null and world.environment != null:
		world.environment.ambient_light_energy = maxf(world.environment.ambient_light_energy, 0.95)
		world.environment.ambient_light_color = Color(0.42, 0.36, 0.32)
	var key := _room_root.get_node_or_null("KeyLight") as DirectionalLight3D
	if key != null:
		key.light_energy = maxf(key.light_energy, 0.85)
		key.light_color = Color(1.0, 0.86, 0.72)

## Vault racks stay dark in play. The menu lifts them so the staged cart and cases read.
func _lift_vault(biome: String) -> void:
	if biome != "vault":
		return
	var lit: Vector4 = EnvLights.shown
	EnvLights.shown = Vector4(maxf(lit.x, 0.92), maxf(lit.y, 0.86), maxf(lit.z, 0.8), lit.w)
	RenderingServer.global_shader_parameter_set("room_light", EnvLights.shown)
	var world := _room_view.get_world_3d()
	if world != null and world.environment != null:
		world.environment.ambient_light_energy = maxf(world.environment.ambient_light_energy, 0.88)
		world.environment.ambient_light_color = Color(0.42, 0.5, 0.62)
	var key := _room_root.get_node_or_null("KeyLight") as DirectionalLight3D
	if key != null:
		key.light_energy = maxf(key.light_energy, 0.8)
		key.light_color = Color(0.78, 0.86, 1.0)

func _draw_bay() -> void:
	# The room view draws the real walls and floor. This layer stays clear.
	pass

func _draw_live() -> void:
	var t := _time
	var k := size.y / 720.0 * _scale
	var look := _look()
	# Circle under the robot's feet. The outer ring stays gone.
	_live.draw_set_transform(size * _menu_spot(), 0.0, Vector2(1.0, 0.28) * k)
	_live.draw_arc(Vector2.ZERO, 118, 0, TAU, 48, Color(look.accent, 0.95), 5.0, true)
	_live.draw_arc(Vector2.ZERO, 96, 0, TAU, 48, Color(look.accent, 0.28 + sin(t * 2.2) * 0.10), 3.0, true)
	var pulse := fmod(t * 0.55, 1.0)
	_live.draw_arc(Vector2.ZERO, 118 + pulse * 70, 0, TAU, 48, Color(look.accent, (1.0 - pulse) * 0.45), 3.0, true)
	_live.draw_set_transform(Vector2.ZERO)

func _draw_front() -> void:
	var w := size.x
	var h := size.y
	var look := _look()
	var dark := Color(Art.SHADE, 0.88)
	_front.draw_rect(Rect2(0, 0, w * 0.3, h), dark)
	Art.fade(_front, Vector2(w * 0.3, 0), Vector2(w * 0.25, h), dark)
	if spot_at == ASIDE:
		var edge := w - 330.0
		_front.draw_rect(Rect2(edge, 0, 330, h), Color(dark, 0.8))
		Art.fade(_front, Vector2(edge, 0), Vector2(-140, h), Color(dark, 0.8))
	Art.brackets(_front, Rect2(Vector2.ZERO, size).grow(-22), 34, Color(look.accent, 0.75), 3.0)
	Art.slashes(_front, Vector2(w - 150, 40), 16, 6, look.accent)
	Art.slashes(_front, Vector2(48, h - 56), 16, 6, look.bolt)
	Art.fade(_front, Vector2(150, h - 49), Vector2(260, 2), Color(look.accent, 0.6))
	if dim:
		_front.draw_rect(Rect2(Vector2.ZERO, size), Color(Art.SHADE, 0.86))
