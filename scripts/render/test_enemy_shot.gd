extends Area3D
## Drone bullet. Hits the player and the room, and ignores other enemies.

const Scale := preload("res://scripts/render/world_scale.gd")

var direction: Vector3 = Vector3.RIGHT
var speed: float = 260.0
var max_range: float = 520.0
var damage: float = 1.0

var _travelled: float = 0.0
var _hit: bool = false

func _ready() -> void:
	add_to_group("enemy_shot")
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
	if _hit:
		return
	if body.is_in_group("enemy") or body.name == "Floor":
		return
	_hit = true
	if body.name == "Player" and body.has_method("take_damage"):
		body.call("take_damage", int(damage), Vector2(direction.x, direction.z))
	queue_free()
