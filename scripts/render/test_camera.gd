extends Camera3D
## Fixed Hades-style angle. Follows the player. Does not orbit.

@export var target_path: NodePath
@export var follow_offset: Vector3 = Vector3(0.0, 14.0, 12.0)

const Graphics := preload("res://scripts/autoload/graphics.gd")
const JOLT_TIME: float = 0.22
const BASE_FOV: float = 40.0
## Player hurt: overlay slide and this pull share one ease window.
const HURT_ZOOM_DURATION := 0.20
const HURT_PULL_PEAK := 0.13

var _target: Node3D
var _jolt: float = 0.0
var _jolt_size: float = 0.0
var _kick := Vector3.ZERO
var _kick_size := 0.0
var _fov_punch := 0.0
var _fov_size := 0.0
var _hurt_zoom := 0.0
var _hurt_pull := HURT_PULL_PEAK
var _frame_point: Vector3 = Vector3.ZERO
var _frame_weight: float = 0.0
var _frame_left: float = 0.0
var _watch_at := Vector3.ZERO
var _watch_left := 0.0
var _watch := 0.0
## Current camera distance, eased toward the zoom setting.
var _zoom := 1.0

func _ready() -> void:
	_target = get_node(target_path) as Node3D
	current = true
	_snap()

func _unhandled_input(event: InputEvent) -> void:
	var wheel := event as InputEventMouseButton
	if wheel == null or not wheel.pressed:
		return
	if wheel.button_index != MOUSE_BUTTON_WHEEL_UP and wheel.button_index != MOUSE_BUTTON_WHEEL_DOWN:
		return
	var settings := get_node_or_null("/root/GameSettings")
	if settings == null:
		return
	var gfx: RefCounted = settings.get("graphics")
	var choices: Array = Graphics.OPTIONS.zoom[1]
	var at: int = choices.find(gfx.values.zoom)
	var next: int = clampi(at + (1 if wheel.button_index == MOUSE_BUTTON_WHEEL_UP else -1), 0, choices.size() - 1)
	if next == at:
		return
	gfx.values.zoom = choices[next]
	settings.call("graphics_changed")
	get_viewport().set_input_as_handled()

func _physics_process(delta: float) -> void:
	var settings := get_node_or_null("/root/GameSettings")
	var want := 1.0
	if settings != null:
		want = float(settings.get("graphics").values.zoom) / 100.0
	_zoom = lerpf(_zoom, want, 1.0 - exp(-delta * 10.0))
	_jolt = maxf(_jolt - delta / JOLT_TIME, 0.0)
	_kick_size = maxf(_kick_size - delta / 0.16, 0.0)
	_fov_punch = maxf(_fov_punch - delta / HURT_ZOOM_DURATION, 0.0)
	_hurt_zoom = maxf(_hurt_zoom - delta / HURT_ZOOM_DURATION, 0.0)
	if _frame_left > 0.0:
		_frame_left -= delta
		_frame_weight = minf(_frame_weight + delta / 0.45, 1.0)
	elif _frame_weight > 0.0:
		_frame_weight = maxf(_frame_weight - delta / 0.65, 0.0)
	_watch_left -= delta
	_watch = move_toward(_watch, 1.0 if _watch_left > 0.0 else 0.0, delta * 1.2)
	_snap()

## Pulls back and leans toward a boss while it keeps calling this.
func watch(at: Vector3) -> void:
	_watch_at = at
	_watch_left = 0.2

## Frames a boss at once, without easing in.
func watch_now(at: Vector3) -> void:
	watch(at)
	_watch = 1.0
	_frame_left = 0.0
	_frame_weight = 0.0
	_snap()

## One short knock of the view, `size` metres at its strongest.
func jolt(size: float) -> void:
	if not Graphics.shake:
		return
	_jolt = 1.0
	_jolt_size = size

## Camera kicks along the hit vector and decays. Screen shake off skips this.
func kick(dir: Vector3, size: float) -> void:
	if not Graphics.shake:
		return
	var flat := Vector3(dir.x, 0.0, dir.z)
	if flat.length() < 0.05:
		flat = Vector3.BACK
	_kick = flat.normalized()
	_kick_size = size

## Short FOV punch when the player is hit. Gunshots do not call this.
func fov_punch(size: float) -> void:
	_fov_punch = 1.0
	_fov_size = size

## Quick punch-in on player hurt; eases back over HURT_ZOOM_DURATION.
func hurt_zoom_pull(scale := 1.0) -> void:
	_hurt_zoom = 1.0
	_hurt_pull = HURT_PULL_PEAK * clampf(scale, 0.75, 1.35)

## Holds the view on a point in front of the boss portal, then returns to the player.
func frame_rise(at: Vector3, into_room: Vector3, seconds: float) -> void:
	var inward: Vector3 = into_room
	inward.y = 0.0
	if inward.length() < 0.01:
		inward = Vector3.BACK
	_frame_point = at + inward.normalized() * 1.6 + Vector3(0.0, 1.6, 0.0)
	_frame_left = seconds

## Lets a cutscene drive the view. Handing it back snaps to the player.
func cinema(on: bool) -> void:
	set_physics_process(not on)
	_watch = 0.0
	_watch_left = 0.0
	_frame_weight = 0.0
	_frame_left = 0.0
	_jolt = 0.0
	if not on:
		_snap()

func _snap() -> void:
	if _target == null:
		return
	var focus: Vector3 = _target.global_position
	var hurt_scale := 1.0 + _hurt_pull * _hurt_zoom * _hurt_zoom
	var offset: Vector3 = follow_offset / maxf(_zoom * hurt_scale, 0.5)
	if _watch > 0.0:
		var w := smoothstep(0.0, 1.0, _watch)
		focus += ((_watch_at - focus) * 0.3).limit_length(4.0) * w
		offset *= 1.0 + 0.5 * w
	if _frame_weight > 0.0:
		var eased: float = _frame_weight * _frame_weight * (3.0 - 2.0 * _frame_weight)
		focus = focus.lerp(_frame_point, eased)
		offset = follow_offset.lerp(Vector3(0.0, 12.4, 13.4), eased)
	global_position = focus + offset
	var aim: Vector3 = focus + Vector3(0.0, 1.15, 0.0)
	if _frame_weight > 0.0:
		aim = aim.lerp(focus + Vector3(0.0, 0.4, 0.0), _frame_weight)
	look_at(aim, Vector3.UP)
	fov = BASE_FOV + _fov_size * _fov_punch * _fov_punch
	if _jolt > 0.0:
		global_position += basis.y * sin(_jolt * TAU * 2.0) * _jolt * _jolt * _jolt_size
	if _kick_size > 0.0:
		global_position += _kick * _kick_size
