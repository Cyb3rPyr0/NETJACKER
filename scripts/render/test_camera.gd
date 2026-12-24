extends Camera3D
## Fixed Hades-style angle. Follows the player. Does not orbit.

@export var target_path: NodePath
@export var follow_offset: Vector3 = Vector3(0.0, 14.0, 12.0)

var _target: Node3D

func _ready() -> void:
	_target = get_node(target_path) as Node3D
	current = true
	_snap()

func _physics_process(_delta: float) -> void:
	_snap()

func _snap() -> void:
	if _target == null:
		return
	global_position = _target.global_position + follow_offset
	look_at(_target.global_position + Vector3(0.0, 1.0, 0.0), Vector3.UP)
