extends RefCounted
## Graphics options. Phones and tablets start on MEDIUM, with 2x anti-aliasing. Computers start on HIGH, with 4x.
## The browser build starts on WEB: no anti-aliasing, no shadows, 75% scale, fewer lights.
## Only options the player changed are saved, so the rest follow the defaults.

const SECTION := "graphics"
## Each option: its label, its choices and the names shown for them.
const OPTIONS: Dictionary = {
	"aa": ["ANTI-ALIASING", [0, 2, 4, 8], ["OFF", "2X", "4X", "8X"]],
	"scale": ["RENDER SCALE", [50, 67, 75, 85, 100], ["50%", "67%", "75%", "85%", "100%"]],
	"fsr": ["UPSCALING", [0, 1, 2], ["OFF", "FSR 1", "FSR 2"]],
	"shadows": ["SHADOWS", [0, 1, 2], ["OFF", "LOW", "HIGH"]],
	"lights": ["ROOM LIGHTS", [0, 1, 2], ["OFF", "FEWER", "ALL"]],
	"glow": ["GLOW", [false, true], ["OFF", "ON"]],
	"effects": ["EFFECTS", [0, 1], ["REDUCED", "FULL"]],
	"debris": ["DEBRIS", [false, true], ["OFF", "ON"]],
	"brightness": ["BRIGHTNESS", [80, 90, 100, 110, 120, 130, 140], ["80%", "90%", "100%", "110%", "120%", "130%", "140%"]],
	"fps": ["FRAME LIMIT", [30, 60, 90, 120, 144, 0], ["30", "60", "90", "120", "144", "NONE"]],
	"vsync": ["VSYNC", [false, true], ["OFF", "ON"]],
	"show_fps": ["SHOW FPS", [false, true], ["OFF", "ON"]],
	"shake": ["SCREEN SHAKE", [false, true], ["OFF", "ON"]],
	"zoom": ["CAMERA", [75, 85, 100, 115, 130], ["FAR", "WIDE", "NORMAL", "CLOSE", "NEAR"]],
	"pbr": ["PBR LOOK", [0, 100], ["0", "100"]],
}
## Browser builds use the Compatibility renderer, so they start lighter than the local game.
const WEB: Dictionary = {"aa": 0, "scale": 75, "shadows": 0, "lights": 1, "glow": true, "effects": 1, "debris": true}
const PRESETS: Dictionary = {
	"LOW": {"aa": 0, "scale": 75, "shadows": 0, "lights": 1, "glow": false, "effects": 0, "debris": false},
	"WEB": WEB,
	"MEDIUM": {"aa": 2, "scale": 100, "shadows": 1, "lights": 2, "glow": true, "effects": 1, "debris": true},
	"HIGH": {"aa": 4, "scale": 100, "shadows": 2, "lights": 2, "glow": true, "effects": 1, "debris": true},
}
const OTHERS: Dictionary = {"fsr": 0, "brightness": 100, "fps": 0, "vsync": true, "show_fps": false, "shake": true, "zoom": 100, "pbr": 0}
const PBR_MAX := 100
const MSAA: Dictionary = {0: Viewport.MSAA_DISABLED, 2: Viewport.MSAA_2X, 4: Viewport.MSAA_4X, 8: Viewport.MSAA_8X}
const UPSCALERS: Array[Viewport.Scaling3DMode] = [Viewport.SCALING_3D_MODE_BILINEAR, Viewport.SCALING_3D_MODE_FSR, Viewport.SCALING_3D_MODE_FSR2]
## Render scale taken when upscaling is switched on at full resolution, where it would do nothing.
const FSR_SCALE := 75
## Nodes that follow these options join one of these groups.
const LIGHTS_GROUP := "gfx_lights"
const EFFECTS_GROUP := "gfx_effects"
const DEBRIS_GROUP := "gfx_debris"
const VIEW_GROUP := "gfx_view"

## Read by effects and the camera as they run.
static var full_effects := true
static var shake := true
static var live: RefCounted

var mobile := false
var web := false
var values: Dictionary = {}
## Session mute. ] turns this off and on. The slider value stays put.
var pbr_live := true
var _world: Node
## Whether switching upscaling on lowered the render scale.
var _lowered := false

func _init(on_mobile: Variant = null) -> void:
	mobile = is_mobile() if on_mobile == null else bool(on_mobile)
	web = OS.has_feature("web")
	values = defaults()

static func is_mobile() -> bool:
	if OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios"):
		return true
	if OS.has_feature("web"):
		# iPads call themselves Macs, but Macs have no touch screen.
		return bool(JavaScriptBridge.eval("/Android|iPhone|iPad|iPod|Mobile/i.test(navigator.userAgent) || (/Macintosh/.test(navigator.userAgent) && navigator.maxTouchPoints > 1)", true))
	return false

## Browsers pace frames themselves, and phones are always fullscreen. Only the Forward+ renderer has FSR.
static func offered(key: String) -> bool:
	if key == "fsr":
		return RenderingServer.get_current_rendering_method() == "forward_plus"
	return not (key == "vsync" and (OS.has_feature("web") or OS.has_feature("mobile")))

func defaults() -> Dictionary:
	var d: Dictionary = OTHERS.duplicate()
	if web:
		d.merge(WEB)
	else:
		d.merge(PRESETS["MEDIUM" if mobile else "HIGH"])
	return d

func load_from(cfg: ConfigFile) -> void:
	values = defaults()
	for key in OPTIONS:
		if cfg.has_section_key(SECTION, key):
			var v: Variant = cfg.get_value(SECTION, key)
			if key == "pbr":
				values.pbr = _pbr_from_saved(v)
			elif typeof(v) == typeof(values[key]) and v in OPTIONS[key][1]:
				values[key] = v

func save_to(cfg: ConfigFile) -> void:
	var usual := defaults()
	for key in values:
		if values[key] != usual[key]:
			cfg.set_value(SECTION, key, values[key])

## The preset these values match, or "CUSTOM".
func preset() -> String:
	for id in PRESETS:
		if PRESETS[id].keys().all(func(key: String) -> bool: return values[key] == PRESETS[id][key]):
			return id
	return "CUSTOM"

func use_preset(id: String) -> void:
	_lowered = false
	values.merge(PRESETS[id], true)

func step(key: String, by: int) -> void:
	var choices: Array = OPTIONS[key][1]
	values[key] = choices[posmod(choices.find(values[key]) + by, choices.size())]
	if key == "fsr":
		if values.fsr > 0 and values.scale == 100:
			values.scale = FSR_SCALE
			_lowered = true
		elif values.fsr == 0 and _lowered:
			values.scale = 100
			_lowered = false
	else:
		_lowered = _lowered and key != "scale"

func shown(key: String) -> String:
	if key == "pbr":
		return "OFF" if int(values.pbr) <= 0 else str(int(values.pbr))
	return OPTIONS[key][2][OPTIONS[key][1].find(values[key])]

func pbr_level() -> int:
	if not pbr_live:
		return 0
	return clampi(int(values.get("pbr", 0)), 0, PBR_MAX)

func set_pbr_slider(level: int) -> void:
	values.pbr = clampi(level, 0, PBR_MAX)
	pbr_live = true

func _pbr_from_saved(v: Variant) -> int:
	if typeof(v) == TYPE_BOOL:
		return PBR_MAX if bool(v) else 0
	if typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT:
		return clampi(int(v), 0, PBR_MAX)
	return 0

## The scene holding the world's environment and key light.
func attach(world: Node) -> void:
	_world = world
	apply()

func apply() -> void:
	full_effects = values.effects == 1
	shake = values.shake
	var pbr_now := pbr_level()
	RenderingServer.global_shader_parameter_set("pbr_look", pbr_now > 0)
	RenderingServer.global_shader_parameter_set("pbr_amount", float(pbr_now) / float(PBR_MAX))
	_fit_solids()
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	var view := tree.root
	var fsr: int = values.fsr if offered("fsr") else 0
	# FSR 2 smooths edges itself.
	view.msaa_3d = Viewport.MSAA_DISABLED if fsr == 2 else MSAA[values.aa]
	view.scaling_3d_mode = UPSCALERS[fsr]
	if not view.size_changed.is_connected(fit_scale):
		view.size_changed.connect(fit_scale)
	fit_scale()
	view.mesh_lod_threshold = 3.0
	Engine.max_fps = values.fps
	if offered("vsync"):
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if values.vsync else DisplayServer.VSYNC_DISABLED)
	RenderingServer.directional_shadow_atlas_set_size(1024 if values.shadows == 1 else 2048, true)
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_HARD if values.shadows == 1 else RenderingServer.SHADOW_QUALITY_SOFT_LOW)
	for group in [LIGHTS_GROUP, EFFECTS_GROUP, DEBRIS_GROUP, VIEW_GROUP]:
		for node in tree.get_nodes_in_group(group):
			fit(node)
	if _world == null or not is_instance_valid(_world):
		return
	var key := _world.get_node_or_null("KeyLight") as DirectionalLight3D
	if key != null:
		key.shadow_enabled = values.shadows > 0
		# The camera keeps one distance, so a single tight shadow map covers the view.
		key.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
		key.directional_shadow_max_distance = 42.0
		key.directional_shadow_fade_start = 0.9
		key.shadow_bias = 0.08
		key.shadow_normal_bias = 1.4
	var holder := _world.get_node_or_null("WorldEnvironment") as WorldEnvironment
	if holder != null and holder.environment != null:
		holder.environment.glow_enabled = values.glow
		holder.environment.adjustment_enabled = values.brightness != 100
		holder.environment.adjustment_brightness = values.brightness / 100.0

## Most pixels the 3D view is drawn with, before the render scale.
const CAP := 1920.0 * 1080.0
const CAP_MOBILE := 1280.0 * 720.0

func fit_scale() -> void:
	var view := (Engine.get_main_loop() as SceneTree).root
	var pixels := float(view.size.x * view.size.y)
	var cap := CAP_MOBILE if mobile or web else CAP
	var fit := sqrt(cap / pixels) if pixels > cap else 1.0
	view.scaling_3d_scale = maxf(fit * values.scale / 100.0, 0.25)

## Puts a node under these options and applies them to it now.
static func follow(node: Node, group: String) -> void:
	node.add_to_group(group)
	if live != null:
		live.fit(node)

func fit(node: Node) -> void:
	if node.is_in_group(VIEW_GROUP):
		(node as SubViewport).msaa_3d = MSAA[mini(values.aa, 2)]
		return
	if node.is_in_group(EFFECTS_GROUP):
		(node as Node3D).visible = values.effects == 1
	elif node.is_in_group(DEBRIS_GROUP):
		(node as Node3D).visible = values.debris
	elif node.is_in_group(LIGHTS_GROUP):
		if node.has_method("bake"):
			node.bake(values.lights)
			return
		var i := 0
		for child in node.get_children():
			if child is OmniLight3D:
				child.visible = values.lights == 2 or (values.lights == 1 and i % 2 == 0)
				i += 1

## Plain materials that are not drawn by the room shaders.
func _fit_solids() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	if not tree.node_added.is_connected(_on_solid_added):
		tree.node_added.connect(_on_solid_added)
	_fit_node(tree.root)

func _on_solid_added(node: Node) -> void:
	_fit_node(node)

func _fit_node(node: Node) -> void:
	if node is MeshInstance3D:
		_fit_mesh(node as MeshInstance3D)
	for child in node.get_children():
		_fit_node(child)

func _player_body(mesh: MeshInstance3D) -> bool:
	var node: Node = mesh
	while node != null:
		if node.name == "Weapon":
			return false
		if node.name == "Player":
			return true
		node = node.get_parent()
	return false

func _shine_paint(paint: Material) -> void:
	var shader_paint := paint as ShaderMaterial
	if shader_paint != null and shader_paint.shader != null and shader_paint.shader.code.contains("player_shine"):
		shader_paint.set_shader_parameter("player_shine", true)

func _fit_mesh(mesh: MeshInstance3D) -> void:
	var amount := float(pbr_level()) / float(PBR_MAX)
	var on := amount > 0.0
	if _player_body(mesh):
		_shine_paint(mesh.material_override)
		if mesh.mesh != null:
			for i in mesh.mesh.get_surface_count():
				_shine_paint(mesh.get_surface_override_material(i))
	if mesh.material_override != null:
		_fit_material(mesh.material_override, on, amount)
	elif on and mesh.mesh != null and mesh.get_surface_override_material_count() == 0 and mesh.mesh.get_surface_count() > 0 and mesh.mesh.surface_get_material(0) == null:
		var Maps := preload("res://scripts/render/pbr_maps.gd")
		var paint := StandardMaterial3D.new()
		paint.albedo_color = Color(0.55, 0.57, 0.62)
		paint.metallic = 0.55
		paint.roughness = 0.5
		Maps.bind_solid(paint, true)
		mesh.material_override = paint
		mesh.set_meta("pbr_fallback", true)
	elif not on and mesh.has_meta("pbr_fallback"):
		mesh.material_override = null
		mesh.remove_meta("pbr_fallback")
	if mesh.mesh == null:
		return
	for i in mesh.mesh.get_surface_count():
		var over := mesh.get_surface_override_material(i)
		if over != null:
			_fit_material(over, on, amount)
		var own := mesh.mesh.surface_get_material(i)
		if own != null:
			_fit_material(own, on, amount)
		elif on and over == null and mesh.material_override == null:
			var Maps := preload("res://scripts/render/pbr_maps.gd")
			var paint := StandardMaterial3D.new()
			var src := mesh.mesh.surface_get_material(i) as StandardMaterial3D
			paint.albedo_color = src.albedo_color if src != null else Color(0.55, 0.57, 0.62)
			if src != null and src.albedo_texture != null:
				paint.albedo_texture = src.albedo_texture
			if src != null and src.normal_texture != null:
				paint.normal_enabled = true
				paint.normal_texture = src.normal_texture
			Maps.bind_solid(paint, true)
			mesh.set_surface_override_material(i, paint)
			mesh.set_meta("pbr_fallback", true)
		elif not on and mesh.has_meta("pbr_fallback") and over is StandardMaterial3D and (over as StandardMaterial3D).roughness_texture != null:
			mesh.set_surface_override_material(i, null)

func _fit_material(material: Material, on: bool, amount: float = 1.0) -> void:
	var Maps := preload("res://scripts/render/pbr_maps.gd")
	var shaded := material as ShaderMaterial
	if shaded != null:
		if shaded.shader != null and shaded.shader.code.contains("pbr_finish"):
			Maps.bind(shaded, true)
		return
	var solid := material as StandardMaterial3D
	if solid == null:
		return
	if solid.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or solid.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED:
		return
	if on:
		if not solid.has_meta("pbr_saved"):
			solid.set_meta("pbr_saved", {
				"metallic": solid.metallic,
				"roughness": solid.roughness,
				"specular": solid.metallic_specular,
				"albedo": solid.albedo_texture,
				"normal": solid.normal_texture,
				"rough_tex": solid.roughness_texture,
				"metal_tex": solid.metallic_texture,
				"normal_on": solid.normal_enabled,
			})
		var saved: Dictionary = solid.get_meta("pbr_saved")
		solid.metallic = lerpf(float(saved.metallic), 0.55, amount)
		solid.roughness = lerpf(float(saved.roughness), 0.5, amount)
		solid.metallic_specular = lerpf(float(saved.specular), 0.4, amount)
		Maps.bind_solid(solid, float(saved.metallic) >= 0.4 or amount >= 0.5)
	elif solid.has_meta("pbr_saved"):
		var saved: Dictionary = solid.get_meta("pbr_saved")
		solid.metallic = saved.metallic
		solid.roughness = saved.roughness
		solid.metallic_specular = saved.specular
		solid.albedo_texture = saved.albedo
		solid.normal_texture = saved.normal
		solid.roughness_texture = saved.rough_tex
		solid.metallic_texture = saved.metal_tex
		solid.normal_enabled = saved.normal_on
		solid.remove_meta("pbr_saved")
