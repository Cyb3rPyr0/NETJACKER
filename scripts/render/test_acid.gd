extends Area3D
## Acid spilled by a toxic barrel. Lasts five seconds, fades, and burns anything that walks through it.
## Drones fly over it.

const PUDDLE: Shader = preload("res://scripts/render/test_puddle.gdshader")
const RADIUS: float = 1.05
const LIFE: float = 5.0
const FADE: float = 1.2
const TICK: float = 0.7

var _age: float = 0.0
var _paint: ShaderMaterial
var _pool: MeshInstance3D
var _cool: Dictionary = {}

func _ready() -> void:
	collision_layer = 0
	collision_mask = 0
	monitoring = false
	var shape := CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.radius = RADIUS
	cylinder.height = 0.5
	shape.shape = cylinder
	shape.position = Vector3(0, 0.2, 0)
	add_child(shape)
	_pool = MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * 2.8
	_pool.mesh = plane
	_pool.position = Vector3(0, 0.04, 0)
	_pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_paint = ShaderMaterial.new()
	_paint.shader = PUDDLE
	_paint.set_shader_parameter("oil", Color(0.08, 0.28, 0.06))
	_paint.set_shader_parameter("thin_oil", Color(0.18, 0.48, 0.10))
	_paint.set_shader_parameter("shine", Color(0.62, 0.92, 0.28))
	_paint.set_shader_parameter("ink_color", Color(0.03, 0.08, 0.02))
	_paint.set_shader_parameter("spread", 1.0)
	_pool.material_override = _paint
	add_child(_pool)

func place(at: Vector3) -> void:
	global_position = Vector3(at.x, 0.0, at.z)
	_paint.set_shader_parameter("seed", fposmod(at.x * 3.7 + at.z * 5.3, TAU))

func _process(delta: float) -> void:
	_age += delta
	var fade: float = 1.0
	if _age > LIFE - FADE:
		fade = clampf((LIFE - _age) / FADE, 0.0, 1.0)
	_pool.transparency = 1.0 - fade
	if _age >= LIFE:
		queue_free()
		return
	if fade < 0.35:
		return
	_burn(delta)

func _burn(delta: float) -> void:
	var room := get_parent()
	if room == null:
		return
	var here := Vector2(global_position.x, global_position.z)
	var player: Node3D = room.get_node_or_null("Player") as Node3D
	if player == null:
		player = get_tree().get_first_node_in_group("player") as Node3D
	if player != null:
		_try_hit(player, here, delta, true)
	for enemy in get_tree().get_nodes_in_group("enemy"):
		if enemy is Node3D and not enemy.is_in_group("flyer"):
			_try_hit(enemy as Node3D, here, delta, false)

func _try_hit(body: Node3D, here: Vector2, delta: float, player: bool) -> void:
	var at := Vector2(body.global_position.x, body.global_position.z)
	var bulk: float = float(body.get("bulk")) if player and body.get("bulk") != null else 0.0
	if at.distance_to(here) > RADIUS + bulk:
		return
	var left: float = float(_cool.get(body, 0.0)) - delta
	if left > 0.0:
		_cool[body] = left
		return
	_cool[body] = TICK
	preload("res://scripts/render/test_sfx.gd").cue(get_parent(), "acid-burn", -10.0 if player else -14.0, 1.0, 0.1, 0.6)
	if body.has_method("take_damage"):
		if player:
			body.call("take_damage", 1, Vector2.ZERO, 0.0)
		else:
			body.call("take_damage", 1.0, Vector2.ZERO, 0.0)
