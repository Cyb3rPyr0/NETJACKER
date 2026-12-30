extends Area3D
## Test-room bullet. Uses the pistol speed and range, converted into metres.

const Scale := preload("res://scripts/render/world_scale.gd")
const ShotFx := preload("res://scripts/render/test_shot_fx.gd")
const Sfx := preload("res://scripts/render/test_sfx.gd")

const WIDTH: float = 0.08
## The drawn bolt never sinks closer to the floor than this.
const LOWEST: float = 0.12
## Width and length of the drawn bolt with its glow, in metres.
const BOLT_WIDTH: float = 0.40
const BOLT_LENGTH: float = 0.85
## How far the drawn nose leads the shot's own position.
const BOLT_NOSE: float = 0.12

var direction: Vector3 = Vector3.RIGHT
var speed: float = 700.0
var max_range: float = 700.0
var damage: float = 1.0
var knockback: float = 120.0
var homing: bool = false
var pierce: int = 0
## Height of the drawn bolt above the flight line. Hits stay on the line.
var lift: float = 0.0
## How much `lift` falls per metre. It never changes in flight, so the bolt is drawn along one straight line.
var lift_fall: float = 0.0
var bolt_size: float = 1.0
var bolt_glow: float = 0.75
var _struck: Array[Node] = []

var _travelled: float = 0.0
var _hit: bool = false
var _material: ShaderMaterial

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	monitoring = true
	collision_mask |= 16
	_material = ShotFx.bolt_material()
	_material.set_shader_parameter("glow", bolt_glow)
	$Mesh.material_override = _material
	_draw_bolt()

func _physics_process(delta: float) -> void:
	if _hit:
		return
	if _travelled == 0.0:
		ShotFx.reach_down(self, $Collision, WIDTH)
	if homing:
		_steer()
	_shoot_down()
	if _hit:
		return
	var step: float = Scale.metres(speed) * delta
	global_position += direction * step
	_travelled += step * Scale.PIXELS_PER_METRE
	lift = maxf(lift - lift_fall * step, LOWEST - global_position.y)
	_draw_bolt()
	if _travelled >= max_range:
		queue_free()

func _draw_bolt() -> void:
	var length: float = BOLT_LENGTH * bolt_size
	$Mesh.transform = Transform3D(Basis.looking_at(direction, Vector3.UP, true) * Basis.from_scale(Vector3(BOLT_WIDTH * bolt_size, 1.0, length)), Vector3(0.0, lift, 0.0) - direction * (length * 0.34 - BOLT_NOSE))
	_material.set_shader_parameter("flown", Scale.metres(_travelled) + BOLT_NOSE)

func _burst(body: Node) -> void:
	ShotFx.strike(get_parent(), global_position + Vector3(0.0, lift, 0.0), direction, body)
	if not body.has_method("take_damage"):
		Sfx.cue(get_parent(), "block-shield" if body.is_in_group("enemy") else "wall-hit", -10.0, 1.0, 0.15, 0.08)

func _steer() -> void:
	var best: Node3D = null
	var best_dist: float = 7.0
	for node in get_tree().get_nodes_in_group("enemy"):
		var body := node as Node3D
		if body == null:
			continue
		var dist: float = global_position.distance_to(body.global_position)
		if dist < best_dist:
			best_dist = dist
			best = body
	if best == null:
		return
	var want := Vector3(best.global_position.x - global_position.x, 0.0, best.global_position.z - global_position.z)
	if want.length() < 0.05:
		return
	direction = direction.lerp(want.normalized(), 0.12).normalized()


func _shoot_down() -> void:
	for node in get_tree().get_nodes_in_group("enemy_shot"):
		var shot := node as Node3D
		if shot == null or not is_instance_valid(shot):
			continue
		if global_position.distance_to(shot.global_position) <= 0.28:
			_hit = true
			ShotFx.sparks(get_parent(), shot.global_position, direction)
			Sfx.cue(get_parent(), "shot-pop", -8.0, 1.0, 0.1)
			shot.queue_free()
			queue_free()
			return


func _on_body_entered(body: Node) -> void:
	if _hit or body == get_parent() or _struck.has(body):
		return
	if body.name == "Player" or body.name == "Floor":
		return
	if body.has_method("take_damage"):
		var push := Vector2(direction.x, direction.z)
		body.call("take_damage", damage, push, knockback)
	_burst(body)
	if pierce > 0 and body.is_in_group("enemy"):
		pierce -= 1
		_struck.append(body)
		return
	_hit = true
	queue_free()
