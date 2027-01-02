extends MultiMeshInstance3D
## One pool of loose particles shared by every enemy effect in the room, drawn in a single call.

const SHADER: Shader = preload("res://scripts/render/foes/foe_bits.gdshader")
const Combat := preload("res://scripts/render/combat_mesh.gd")
const Graphics := preload("res://scripts/autoload/graphics.gd")
enum { SPARK, PUFF, CHUNK, MOTE, PLUS }
const MOST := 420

static var _pool: MultiMeshInstance3D
static var _paint: ShaderMaterial

var _at := PackedVector3Array()
var _v := PackedVector3Array()
var _age := PackedFloat32Array()
var _life := PackedFloat32Array()
var _size := PackedFloat32Array()
var _grav := PackedFloat32Array()
var _drag := PackedFloat32Array()
var _seed := PackedFloat32Array()
var _kind := PackedInt32Array()
var _col := PackedColorArray()
var _n := 0
var _linear := RenderingServer.get_current_rendering_method() != "gl_compatibility"

static func pool(host: Node):
	if is_instance_valid(_pool) and not _pool.is_queued_for_deletion() and _pool.get_parent() == host:
		return _pool
	_pool = load("res://scripts/render/foes/foe_bits.gd").new()
	_pool.name = "FoeBits"
	host.add_child(_pool)
	return _pool

static func count(n: int) -> int:
	return n if Graphics.full_effects else maxi(1, n / 2)

func _init() -> void:
	top_level = true
	if _paint == null:
		_paint = ShaderMaterial.new()
		_paint.shader = SHADER
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	multimesh.mesh = Combat.sphere()
	multimesh.instance_count = MOST
	multimesh.visible_instance_count = 0
	material_override = _paint
	layers = 2
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-200, -50, -200), Vector3(400, 100, 400))
	_at.resize(MOST)
	_v.resize(MOST)
	_age.resize(MOST)
	_life.resize(MOST)
	_size.resize(MOST)
	_grav.resize(MOST)
	_drag.resize(MOST)
	_seed.resize(MOST)
	_kind.resize(MOST)
	_col.resize(MOST)

func emit(kind: int, at: Vector3, v: Vector3, life: float, size: float, c: Color, grav := 0.0, drag := 2.0) -> void:
	var i := _n
	if _n >= MOST:
		i = randi() % MOST
	else:
		_n += 1
	_at[i] = at; _v[i] = v; _age[i] = 0.0; _life[i] = life; _size[i] = size
	_grav[i] = grav; _drag[i] = drag; _seed[i] = randf(); _kind[i] = kind
	_col[i] = c.srgb_to_linear() if _linear else c

func _process(delta: float) -> void:
	var i := 0
	while i < _n:
		_age[i] += delta
		if _age[i] >= _life[i]:
			_n -= 1
			if i < _n:
				_at[i] = _at[_n]; _v[i] = _v[_n]; _age[i] = _age[_n]; _life[i] = _life[_n]; _size[i] = _size[_n]
				_grav[i] = _grav[_n]; _drag[i] = _drag[_n]; _seed[i] = _seed[_n]; _kind[i] = _kind[_n]; _col[i] = _col[_n]
			continue
		var v := _v[i] * exp(-_drag[i] * delta)
		v.y -= _grav[i] * delta
		var p := _at[i] + v * delta
		if p.y < 0.08 and _grav[i] > 0.0:
			p.y = 0.08
			v = Vector3(v.x * 0.5, absf(v.y) * 0.35, v.z * 0.5)
		_at[i] = p; _v[i] = v
		var t := _age[i] / _life[i]
		var s := _size[i]
		var k := _kind[i]
		var b: Basis
		match k:
			SPARK:
				s *= 1.0 - t * 0.7
				var sp := v.length()
				var z := v / sp if sp > 0.01 else Vector3.UP
				# Sphere mesh, stretched along the flight so a spark reads as a solid needle.
				b = Combat.along(z) * Basis.from_scale(Vector3(s * 0.55, clampf(sp * 0.08, s, 1.2), s * 0.55))
			PUFF:
				b = Basis.from_scale(Vector3.ONE * s * (0.5 + 0.7 * sqrt(t)))
			_:
				b = Basis.from_scale(Vector3.ONE * s * minf(1.0, (1.0 - t) * 3.0))
		multimesh.set_instance_transform(i, Transform3D(b, p))
		multimesh.set_instance_color(i, _col[i])
		multimesh.set_instance_custom_data(i, Color(k, t, _seed[i], 0))
		i += 1
	multimesh.visible_instance_count = _n
