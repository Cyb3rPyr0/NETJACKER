extends Node
## Bakes a room's lamps into one light map, so dozens of lamps cost two texture reads.
## Also hands the few nearest moving lights to the shaders. See env_lamps.gdshaderinc.

const Graphics := preload("res://scripts/autoload/graphics.gd")
const SIZE := 64
const MOST := 6.0
const LIVE := 6
const LIVE_GROUP := "live_lamps"
const HIGH := 1.6

## Tells the shaders which colour space the renderer wants.
static func _space() -> float:
	return 2.0 if RenderingServer.get_current_rendering_method() == "gl_compatibility" else 1.0

## Each lamp: [position, linear colour * energy, reach, follows the lights option].
var lamps: Array = []
var _level := -1
var _stale := true
var _map: ImageTexture
var _shown := 0

## Makes a light cheap: it is drawn by the room shaders and not by the renderer.
static func live(light: Light3D) -> void:
	light.light_cull_mask = 0
	light.add_to_group(LIVE_GROUP)

func add(at: Vector3, colour: Color, energy: float, reach: float, optional: bool = true) -> void:
	var c := colour.srgb_to_linear()
	lamps.append([at, Vector3(c.r, c.g, c.b) * energy, reach, optional])
	_stale = true

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group(Graphics.LIGHTS_GROUP)

func _exit_tree() -> void:
	RenderingServer.global_shader_parameter_set("lamp_box", Vector4(0, 0, 1, 0))
	RenderingServer.global_shader_parameter_set("lamp_live", 0)
	RenderingServer.global_shader_parameter_set("live_col0", Vector4.ZERO)
	RenderingServer.global_shader_parameter_set("lamp_flicker", 1.0)

func bake(level: int) -> void:
	if level == _level and not _stale:
		return
	_stale = false
	_level = level
	var box := Rect2()
	var first := true
	for l in lamps:
		var r := Rect2(Vector2(l[0].x, l[0].z), Vector2.ZERO).grow(l[2])
		box = r if first else box.merge(r)
		first = false
	var side := maxf(maxf(box.size.x, box.size.y), 8.0)
	var cell := side / SIZE
	var sum := PackedVector3Array()
	sum.resize(SIZE * SIZE * 2)
	var i := -1
	for l in lamps:
		if l[3]:
			i += 1
			if level == 0 or (level == 1 and i % 2 == 1):
				continue
		var at: Vector3 = l[0]
		var col: Vector3 = l[1]
		var reach: float = l[2]
		var o := Vector2(at.x, at.z) - box.position
		var x0 := maxi(int((o.x - reach) / cell), 0)
		var x1 := mini(int((o.x + reach) / cell), SIZE - 1)
		var z0 := maxi(int((o.y - reach) / cell), 0)
		var z1 := mini(int((o.y + reach) / cell), SIZE - 1)
		var inv := 1.0 / (reach * reach)
		var h0 := at.y * at.y
		var h1 := (at.y - HIGH) * (at.y - HIGH)
		for z in range(z0, z1 + 1):
			var dz := (z + 0.5) * cell - o.y
			dz *= dz
			for x in range(x0, x1 + 1):
				var dx := (x + 0.5) * cell - o.x
				var flat := dx * dx + dz
				var k := x + z * SIZE
				var d2 := flat + h0
				var w := d2 * inv
				if w < 1.0:
					w = 1.0 - w * w
					sum[k] += col * (w * w * maxf(at.y, 0.0) / maxf(d2, 0.04))
				d2 = flat + h1
				w = d2 * inv
				if w < 1.0:
					w = 1.0 - w * w
					sum[k + SIZE * SIZE] += col * (w * w / sqrt(maxf(d2, 0.16)))
	var bytes := PackedByteArray()
	bytes.resize(SIZE * SIZE * 8)
	for k in sum.size():
		var c := sum[k] / MOST
		bytes[k * 4] = int(minf(sqrt(c.x), 1.0) * 255.0)
		bytes[k * 4 + 1] = int(minf(sqrt(c.y), 1.0) * 255.0)
		bytes[k * 4 + 2] = int(minf(sqrt(c.z), 1.0) * 255.0)
		bytes[k * 4 + 3] = 255
	var image := Image.create_from_data(SIZE, SIZE * 2, false, Image.FORMAT_RGBA8, bytes)
	if _map == null:
		_map = ImageTexture.create_from_image(image)
		RenderingServer.global_shader_parameter_set("lamp_map", _map)
	else:
		_map.update(image)
	RenderingServer.global_shader_parameter_set("lamp_box", Vector4(box.position.x, box.position.y, 1.0 / side, _space()))

var _held := false

## Hands the lamps to a cutscene, which then drives the moving lights itself.
func hold(on: bool) -> void:
	_held = on
	set_process(true)
	_shown = 0
	RenderingServer.global_shader_parameter_set("lamp_live", 0)
	RenderingServer.global_shader_parameter_set("live_col0", Vector4(0, 0, 0, 1.0 if on else 0.0))

func _flicker(delta: float) -> void:
	EnvLights.clock += delta
	var k: float = EnvLights.falter(EnvLights.clock)
	RenderingServer.global_shader_parameter_set("lamp_flicker", k)
	# The cutscene owns room_light while the lamps are held.
	if _held:
		return
	var shown: Vector4 = EnvLights.shown
	RenderingServer.global_shader_parameter_set("room_light", Vector4(shown.x * k, shown.y * k, shown.z * k, shown.w))
	var room := get_parent().get_parent() if get_parent() != null else null
	if room == null:
		return
	var key := room.get_node_or_null("KeyLight") as DirectionalLight3D
	if key != null:
		key.light_energy = EnvLights.key_rest * lerpf(1.0, k, 0.55)
	var world := get_viewport().get_world_3d()
	if world != null and world.environment != null:
		world.environment.ambient_light_energy = EnvLights.amb_rest * lerpf(1.0, k, 0.4)

func _process(delta: float) -> void:
	_flicker(delta)
	if _held:
		return
	var found: Array = []
	var cam := get_viewport().get_camera_3d()
	var eye := Vector3.ZERO
	if cam != null:
		eye = cam.global_position - cam.global_basis.z * 18.0
	for node in get_tree().get_nodes_in_group(LIVE_GROUP):
		var l := node as Light3D
		if l.light_energy <= 0.02 or not l.is_visible_in_tree():
			continue
		var gap := l.global_position.distance_squared_to(eye)
		if gap < 500.0:
			found.append([gap / (0.5 + l.light_energy), l])
	if found.size() > LIVE:
		found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var n := mini(found.size(), LIVE)
	for i in n:
		var l: Light3D = found[i][1]
		var at := l.global_position
		var reach := 3.0
		if l is OmniLight3D:
			reach = (l as OmniLight3D).omni_range
		elif l is SpotLight3D:
			reach = (l as SpotLight3D).spot_range * 0.7
			at -= l.global_basis.z * reach * 0.5
		var c := l.light_color.srgb_to_linear() * l.light_energy
		RenderingServer.global_shader_parameter_set("live_at%d" % i, Vector4(at.x, at.y, at.z, reach))
		RenderingServer.global_shader_parameter_set("live_col%d" % i, Vector4(c.r, c.g, c.b, 0.0))
	if n != _shown:
		_shown = n
		RenderingServer.global_shader_parameter_set("lamp_live", n)
