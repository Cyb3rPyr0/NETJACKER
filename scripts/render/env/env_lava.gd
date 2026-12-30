extends RefCounted
## Animated lava: a flowing surface, bubbles that swell and pop on it, and embers rising off it.
## Fill one of these with surfaces and effects, then `finish` it into a node.

const Graphics := preload("res://scripts/autoload/graphics.gd")
const SURFACE: Shader = preload("res://scripts/render/env/env_lava.gdshader")
const EFFECTS: Shader = preload("res://scripts/render/env/env_lava_fx.gdshader")

static var _paints: Dictionary = {}

var _skin := SurfaceTool.new()
var _fx := SurfaceTool.new()
var _rng := RandomNumberGenerator.new()
var _skins := 0
var _pieces := 0
var _bounds := AABB()

func _init(seed_value: int = 1) -> void:
	_rng.seed = seed_value
	_skin.begin(Mesh.PRIMITIVE_TRIANGLES)
	_fx.begin(Mesh.PRIMITIVE_TRIANGLES)
	_fx.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_FLOAT)

## One corner of a surface. Lava flows toward +uv.x. `heat` runs from 0 at a cooled edge to 1.
func corner(at: Vector3, uv: Vector2, heat: float) -> void:
	_skin.set_color(Color(heat, 0, 0))
	_skin.set_uv(uv)
	_skin.set_normal(Vector3.UP)
	_skin.add_vertex(at)
	_skins += 1

## A round pool, hottest in the middle.
func pool(at: Vector3, radius: float, bubbles: int = 6, embers: int = 10, rise: float = 1.2) -> void:
	var n := 20
	for i in n:
		var a := Vector2.from_angle(TAU * i / n) * radius
		var b := Vector2.from_angle(TAU * (i + 1) / n) * radius
		var shift := Vector2(at.x, at.z) * 3.1
		corner(at, shift, 1.0)
		corner(at + Vector3(a.x, 0, a.y), shift + a, 0.35)
		corner(at + Vector3(b.x, 0, b.y), shift + b, 0.35)
	for i in bubbles:
		var p := Vector2.from_angle(_rng.randf() * TAU) * radius * 0.7 * sqrt(_rng.randf())
		bubble(at + Vector3(p.x, 0, p.y), radius * _rng.randf_range(0.1, 0.18))
	for i in embers:
		var p := Vector2.from_angle(_rng.randf() * TAU) * radius * 0.7 * sqrt(_rng.randf())
		ember(at + Vector3(p.x, 0, p.y), rise * _rng.randf_range(0.6, 1.2))

## A square pool of half size `half`, flowing along `flow`.
func trough(at: Vector3, half: Vector2, flow: Vector2, bubbles: int = 4, embers: int = 6, rise: float = 1.0) -> void:
	var n := 4
	for i in n:
		for j in n:
			for k in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var u := Vector2(i + k.x, j + k.y) / n * 2.0 - Vector2.ONE
				var p := u * half
				var uv := Vector2(p.dot(flow) + at.x * 3.1, p.dot(flow.orthogonal()) + at.z * 1.7)
				corner(at + Vector3(p.x, 0, p.y), uv, 1.0 - 0.6 * smoothstep(0.4, 1.0, maxf(absf(u.x), absf(u.y))))
	var small := minf(half.x, half.y)
	for i in bubbles + embers:
		var p := Vector2(_rng.randf_range(-0.75, 0.75), _rng.randf_range(-0.75, 0.75)) * half
		var spot := at + Vector3(p.x, 0, p.y)
		if i < bubbles:
			bubble(spot, minf(small * _rng.randf_range(0.18, 0.3), 0.09))
		else:
			ember(spot, rise * _rng.randf_range(0.6, 1.2))

## A sheet of lava pouring from one point down to another, `width` across.
func fall(from: Vector3, to: Vector3, width: float, turn: float = 0.0) -> void:
	var across := Vector3.RIGHT.rotated(Vector3.UP, turn) * width * 0.5
	var length := from.distance_to(to)
	var cols: Array[float] = [-1.0, -0.5, 0.5, 1.0]
	for i in 3:
		for k in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
			var u := cols[i + k.x]
			corner(from.lerp(to, k.y) + across * u, Vector2(length * k.y + from.x * 3.1, u * width * 0.5 + from.z), 1.0 if absf(u) < 0.9 else 0.6)

func bubble(at: Vector3, size: float) -> void:
	_begin(at, size, 0.0, _rng.randf_range(0.3, 0.6))
	var n := 7
	for i in n:
		var a := Vector3(cos(TAU * i / n), 0, sin(TAU * i / n))
		var b := Vector3(cos(TAU * (i + 1) / n), 0, sin(TAU * (i + 1) / n))
		var a2 := a * 0.72 + Vector3.UP * 0.7
		var b2 := b * 0.72 + Vector3.UP * 0.7
		for v in [a, b, b2, a, b2, a2, a2, b2, Vector3.UP]:
			_fx.add_vertex(at + v * size)

func ember(at: Vector3, rise: float, size: float = 0.028) -> void:
	_begin(at, size, rise, _rng.randf_range(0.35, 0.7))
	_bounds = _bounds.expand(at + Vector3(0.3, rise, 0.3)).expand(at - Vector3(0.3, 0, 0.3))
	var ring: Array[Vector3] = [Vector3.RIGHT, Vector3.BACK, Vector3.LEFT, Vector3.FORWARD]
	for i in 4:
		for tip in [Vector3.UP * 1.5, Vector3.DOWN * 1.5]:
			for v in [ring[i], ring[(i + 1) % 4], tip]:
				_fx.add_vertex(at + v * size)

func _begin(at: Vector3, size: float, rise: float, rate: float) -> void:
	_bounds = AABB(at, Vector3.ZERO) if _pieces == 0 else _bounds.expand(at)
	_pieces += 1
	_fx.set_custom(0, Color(at.x, at.y, at.z, _rng.randf()))
	_fx.set_uv(Vector2(rate, 0))
	_fx.set_uv2(Vector2(size, rise))
	_fx.set_normal(Vector3.UP)

## `look` holds shader settings: speed, scale, glow, crust.
func finish(id: String, look: Dictionary) -> Node3D:
	if not _paints.has(id):
		var skin := ShaderMaterial.new()
		skin.shader = SURFACE
		for key in look:
			skin.set_shader_parameter(key, look[key])
		var fx := ShaderMaterial.new()
		fx.shader = EFFECTS
		fx.set_shader_parameter("glow", look.get("glow", 1.0))
		_paints[id] = [skin, fx]
	var root := Node3D.new()
	root.name = "Lava"
	var tools: Array[SurfaceTool] = [_skin, _fx]
	for i in 2:
		if (_skins if i == 0 else _pieces) == 0:
			continue
		var drawn := MeshInstance3D.new()
		drawn.mesh = tools[i].commit()
		drawn.material_override = _paints[id][i]
		drawn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if i == 1:
			drawn.custom_aabb = _bounds.grow(0.3)
			Graphics.follow(drawn, Graphics.EFFECTS_GROUP)
		root.add_child(drawn)
	return root
