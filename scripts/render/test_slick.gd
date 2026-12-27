extends Area3D
## Oil left by a broken barrel. Slows the player while they stand in it.

const PUDDLE: Shader = preload("res://scripts/render/test_puddle.gdshader")
const RADIUS: float = 0.95
const DRAWN_SIZE: float = 2.7
const SPREAD_TIME: float = 0.75

## A fresh puddle spreads out. One that was already there is drawn whole.
var fresh: bool = false

var _age: float = SPREAD_TIME
var _paint: ShaderMaterial
var _inside: Array[Node] = []

func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	monitoring = true
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	var shape := CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.radius = RADIUS
	cylinder.height = 0.4
	shape.shape = cylinder
	shape.position = Vector3(0, 0.2, 0)
	add_child(shape)
	var pool := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * DRAWN_SIZE
	pool.mesh = plane
	pool.position = Vector3(0, 0.035, 0)
	pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_paint = ShaderMaterial.new()
	_paint.shader = PUDDLE
	pool.material_override = _paint
	add_child(pool)
	if fresh:
		_age = 0.0
	_spread()

## Same spot, same outline, so the puddle looks the same when the player comes back.
func place(at: Vector3) -> void:
	global_position = Vector3(at.x, 0.0, at.z)
	_paint.set_shader_parameter("seed", fposmod(at.x * 3.7 + at.z * 5.3, TAU))

func _process(delta: float) -> void:
	if _age < SPREAD_TIME:
		_age += delta
		_spread()

func _spread() -> void:
	var t: float = clampf(_age / SPREAD_TIME, 0.0, 1.0)
	_paint.set_shader_parameter("spread", 0.15 + 0.85 * (1.0 - pow(1.0 - t, 3.0)))

func _exit_tree() -> void:
	for body in _inside:
		if is_instance_valid(body):
			body.call("remove_oil")
	_inside.clear()

func _on_body_entered(body: Node) -> void:
	if body.has_method("add_oil") and not _inside.has(body):
		_inside.append(body)
		body.call("add_oil")

func _on_body_exited(body: Node) -> void:
	if _inside.has(body):
		_inside.erase(body)
		body.call("remove_oil")
