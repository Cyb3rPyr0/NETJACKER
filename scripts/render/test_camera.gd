extends Camera3D
## Fixed Hades-style angle. Follows the player. Does not orbit.

@export var target_path: NodePath
@export var follow_offset: Vector3 = Vector3(0.0, 14.0, 12.0)

const Graphics := preload("res://scripts/autoload/graphics.gd")
const JOLT_TIME: float = 0.22

var _target: Node3D
var _jolt: float = 0.0
var _jolt_size: float = 0.0
var _frame_point: Vector3 = Vector3.ZERO
var _frame_weight: float = 0.0
var _frame_left: float = 0.0

func _ready() -> void:
	_target = get_node(target_path) as Node3D
	current = true
	_snap()

func _physics_process(delta: float) -> void:
	_jolt = maxf(_jolt - delta / JOLT_TIME, 0.0)
	if _frame_left > 0.0:
		_frame_left -= delta
		_frame_weight = minf(_frame_weight + delta / 0.45, 1.0)
	elif _frame_weight > 0.0:
		_frame_weight = maxf(_frame_weight - delta / 0.65, 0.0)
	_snap()

## One short knock of the view, `size` metres at its strongest.
func jolt(size: float) -> void:
	if not Graphics.shake:
		return
	_jolt = 1.0
	_jolt_size = size

## Holds the view on a point in front of the boss portal, then returns to the player.
func frame_rise(at: Vector3, into_room: Vector3, seconds: float) -> void:
	var inward: Vector3 = into_room
	inward.y = 0.0
	if inward.length() < 0.01:
		inward = Vector3.BACK
	_frame_point = at + inward.normalized() * 1.6 + Vector3(0.0, 1.6, 0.0)
	_frame_left = seconds

func _snap() -> void:
	if _target == null:
		return
	var focus: Vector3 = _target.global_position
	var offset: Vector3 = follow_offset
	if _frame_weight > 0.0:
		var eased: float = _frame_weight * _frame_weight * (3.0 - 2.0 * _frame_weight)
		focus = focus.lerp(_frame_point, eased)
		offset = follow_offset.lerp(Vector3(0.0, 12.4, 13.4), eased)
	global_position = focus + offset
	var aim: Vector3 = focus + Vector3(0.0, 1.15, 0.0)
	if _frame_weight > 0.0:
		aim = aim.lerp(focus + Vector3(0.0, 0.4, 0.0), _frame_weight)
	look_at(aim, Vector3.UP)
	if _jolt > 0.0:
		global_position += basis.y * sin(_jolt * TAU * 2.0) * _jolt * _jolt * _jolt_size
