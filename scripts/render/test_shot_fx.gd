extends Node3D
## Drawn flash at the barrel and spark burst on a hit, blue for the player and orange for enemies. Frees itself when done.

const BOLT: Shader = preload("res://scripts/render/test_bolt.gdshader")
const STAR: Shader = preload("res://scripts/render/test_burst_star.gdshader")
const DRAW_LAYER: int = 2

const FLASH_LIFE: float = 0.07
const FLASH_SIZE: float = 0.62
const STAR_LIFE: float = 0.12
const STAR_SIZE: float = 0.95
const SPARK_LIFE: float = 0.30
const SPARKS: int = 11
const SPARK_LENGTH: float = 0.46
const SPARK_WIDTH: float = 0.17
## A shot that hits a wall or a prop bursts this far above the floor.
const LOW_BURST: float = 0.42
const REACH_LOW: float = 0.15
const GRAVITY: float = 15.0
const SLOWDOWN: float = 3.5

## Middle and body colour of the drawing.
const PLAYER: Array[Color] = [Color(0.88, 1.0, 1.0), Color(0.12, 0.72, 0.86)]
const ENEMY: Array[Color] = [Color(1.0, 0.95, 0.78), Color(1.0, 0.42, 0.08)]

static var _spark_materials: Dictionary = {}

var _age: float = 0.0
var _life: float = 0.0
var _star_life: float = 0.0
var _star: MeshInstance3D
var _sparks: MultiMesh
var _at: PackedVector3Array = []
var _speed: PackedVector3Array = []
var _size: PackedFloat32Array = []

static func muzzle(host: Node, at: Vector3, direction: Vector3) -> void:
	_spawn(host, at + direction.normalized() * 0.08, "MuzzleFlash", FLASH_LIFE, FLASH_SIZE, 4.0)

static func sparks(host: Node, at: Vector3, shot_dir: Vector3, colours: Array[Color] = PLAYER) -> void:
	var burst: Node3D = _spawn(host, at - shot_dir.normalized() * 0.1, "HitSparks", STAR_LIFE, STAR_SIZE, 6.0, colours)
	if burst != null:
		burst._throw_sparks((-shot_dir.normalized() + Vector3(0.0, 0.7, 0.0)).normalized(), colours)

## A burst on the room itself sits low, on the part of a wall or prop the player sees.
static func strike(host: Node, at: Vector3, shot_dir: Vector3, body: Node, colours: Array[Color] = PLAYER) -> void:
	if body == null or not (body.is_in_group("enemy") or body.is_in_group("player")):
		at.y = minf(at.y, LOW_BURST)
	sparks(host, at, shot_dir, colours)

## Makes a shot hit things that are lower than its flight line.
static func reach_down(shot: Node3D, shape: CollisionShape3D, width: float) -> void:
	var column := CylinderShape3D.new()
	column.radius = width
	column.height = maxf(shot.global_position.y - REACH_LOW, 0.0) + width
	shape.shape = column
	shape.position.y = width - column.height * 0.5

static func bolt_material() -> ShaderMaterial:
	return _drawn(BOLT, PLAYER)

static func _drawn(shader: Shader, colours: Array[Color]) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("core_color", colours[0])
	material.set_shader_parameter("body_color", colours[1])
	return material

static func _spawn(host: Node, at: Vector3, node_name: String, star_life: float, star_size: float, points: float, colours: Array[Color] = PLAYER) -> Node3D:
	if host == null or not host.is_inside_tree():
		return null
	var effect = new()
	effect.name = node_name
	effect._star_life = star_life
	effect._life = star_life
	effect._star = _quad()
	var material := _drawn(STAR, colours)
	material.set_shader_parameter("points", points)
	material.set_shader_parameter("turn", randf() * TAU)
	effect._star.material_override = material
	effect._star.scale = Vector3.ONE * star_size
	effect.add_child(effect._star)
	host.add_child(effect)
	effect.global_position = at
	return effect

static func _quad() -> MeshInstance3D:
	var quad := MeshInstance3D.new()
	quad.mesh = QuadMesh.new()
	quad.layers = DRAW_LAYER
	quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	quad.extra_cull_margin = 1.0
	return quad

func _throw_sparks(bounce: Vector3, colours: Array[Color]) -> void:
	if not _spark_materials.has(colours):
		_spark_materials[colours] = _drawn(BOLT, colours)
		_spark_materials[colours].set_shader_parameter("glow", 0.5)
	_life = SPARK_LIFE
	_sparks = MultiMesh.new()
	_sparks.transform_format = MultiMesh.TRANSFORM_3D
	_sparks.mesh = QuadMesh.new()
	_sparks.instance_count = SPARKS
	for i in SPARKS:
		var loose := Vector3(randf_range(-1.0, 1.0), randf_range(-0.5, 1.0), randf_range(-1.0, 1.0))
		_speed.append((bounce + loose * 0.95).normalized() * randf_range(3.4, 7.6))
		_at.append(_speed[i] * 0.012)
		_size.append(randf_range(0.6, 1.15))
	var drawn := MultiMeshInstance3D.new()
	drawn.multimesh = _sparks
	drawn.material_override = _spark_materials[colours]
	drawn.layers = DRAW_LAYER
	drawn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	drawn.extra_cull_margin = 3.0
	add_child(drawn)
	_place_sparks()

func _process(delta: float) -> void:
	_age += delta
	if _age >= _life:
		queue_free()
		return
	_star.visible = _age < _star_life
	(_star.material_override as ShaderMaterial).set_shader_parameter("age", minf(_age / _star_life, 1.0))
	if _sparks == null:
		return
	for i in _at.size():
		_speed[i] = _speed[i] * exp(-SLOWDOWN * delta) + Vector3.DOWN * GRAVITY * delta
		_at[i] += _speed[i] * delta
		if global_position.y + _at[i].y < 0.04:
			_at[i].y = 0.04 - global_position.y
			_speed[i].y = absf(_speed[i].y) * 0.4
	_place_sparks()

func _place_sparks() -> void:
	var left: float = 1.0 - _age / SPARK_LIFE
	for i in _at.size():
		var size: float = _size[i] * sqrt(left)
		var along := Basis.looking_at(_speed[i], Vector3.UP if absf(_speed[i].normalized().y) < 0.98 else Vector3.RIGHT, true)
		_sparks.set_instance_transform(i, Transform3D(along * Basis.from_scale(Vector3(SPARK_WIDTH * size, 1.0, SPARK_LENGTH * size)), _at[i]))
