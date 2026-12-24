extends Area3D
## Test-room bullet. Uses the pistol speed and range, converted into metres.

const Scale := preload("res://scripts/render/world_scale.gd")
const ShotFx := preload("res://scripts/render/test_shot_fx.gd")

var direction: Vector3 = Vector3.RIGHT
var speed: float = 700.0
var max_range: float = 700.0
var damage: float = 1.0
var knockback: float = 120.0

var _travelled: float = 0.0
var _hit: bool = false

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	monitoring = true

func _physics_process(delta: float) -> void:
	if _hit:
		return
	var step: float = Scale.metres(speed) * delta
	global_position += direction * step
	_travelled += step * Scale.PIXELS_PER_METRE
	if _travelled >= max_range:
		queue_free()

func _on_body_entered(body: Node) -> void:
	if _hit or body == get_parent():
		return
	if body.name == "Player" or body.name == "Floor":
		return
	_hit = true
	if body.has_method("take_damage"):
		var push := Vector2(direction.x, direction.z)
		body.call("take_damage", damage, push, knockback)
	if body.is_in_group("enemy") or ShotFx.is_metal_wall(body):
		ShotFx.sparks(get_parent(), global_position, direction)
	queue_free()
