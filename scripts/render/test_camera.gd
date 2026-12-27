extends Camera3D
## Fixed Hades-style angle. Follows the player. Does not orbit.

@export var target_path: NodePath
@export var follow_offset: Vector3 = Vector3(0.0, 14.0, 12.0)

const JOLT_TIME: float = 0.22

var _target: Node3D
var _jolt: float = 0.0
var _jolt_size: float = 0.0

func _ready() -> void:
	_target = get_node(target_path) as Node3D
	current = true
	_snap()

func _physics_process(delta: float) -> void:
	_jolt = maxf(_jolt - delta / JOLT_TIME, 0.0)
	_snap()

## One short knock of the view, `size` metres at its strongest.
func jolt(size: float) -> void:
	_jolt = 1.0
	_jolt_size = size

func _snap() -> void:
	if _target == null:
		return
	global_position = _target.global_position + follow_offset
	look_at(_target.global_position + Vector3(0.0, 1.0, 0.0), Vector3.UP)
	if _jolt > 0.0:
		global_position += basis.y * sin(_jolt * TAU * 2.0) * _jolt * _jolt * _jolt_size
