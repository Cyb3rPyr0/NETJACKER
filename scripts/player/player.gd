class_name Player
extends CharacterBody2D
## Top-down player: movement, mouse aim, dodge dash and camera.

signal dodged
signal dodge_charges_changed(charges: int)

const BASE_SPEED: float = 220.0
const ACCELERATION: float = 2200.0
const FRICTION: float = 2600.0
const DODGE_DURATION: float = 0.2
const DODGE_SPEED: float = 560.0
const DEFAULT_STATS: CharacterStats = preload("res://data/characters/basic.tres")

@export var stats: CharacterStats = DEFAULT_STATS

## Current health in half-hearts.
var health: int = 0
var aim_direction: Vector2 = Vector2.RIGHT
var invulnerable: bool = false
var dodge_charges: int = 0

var _dodge_time_left: float = 0.0
var _dodge_direction: Vector2 = Vector2.ZERO
var _refresh_progress: float = 0.0

@onready var _aim_indicator: Node2D = $AimIndicator
@onready var _camera: Camera2D = $Camera2D


func _ready() -> void:
	if stats == null:
		stats = DEFAULT_STATS
	health = stats.max_health
	dodge_charges = stats.dodge_count
	_camera.enabled = true
	dodge_charges_changed.emit(dodge_charges)


func _physics_process(delta: float) -> void:
	_update_aim()
	_update_dodge_refresh(delta)

	var input_dir: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")

	if Input.is_action_just_pressed("dodge"):
		_try_dodge(input_dir)

	if invulnerable:
		_dodge_time_left -= delta
		velocity = _dodge_direction * DODGE_SPEED
		if _dodge_time_left <= 0.0:
			invulnerable = false
	else:
		var target: Vector2 = input_dir * BASE_SPEED * stats.speed_multiplier
		var rate: float = ACCELERATION if input_dir != Vector2.ZERO else FRICTION
		velocity = velocity.move_toward(target, rate * delta)

	move_and_slide()


## Moves the player instantly and snaps the camera to the new position.
func teleport_to(pos: Vector2) -> void:
	global_position = pos
	_camera.reset_smoothing()


func set_camera_limits(rect: Rect2) -> void:
	_camera.limit_left = int(rect.position.x)
	_camera.limit_top = int(rect.position.y)
	_camera.limit_right = int(rect.end.x)
	_camera.limit_bottom = int(rect.end.y)


func _update_aim() -> void:
	var to_mouse: Vector2 = get_global_mouse_position() - global_position
	if to_mouse.length_squared() > 1.0:
		aim_direction = to_mouse.normalized()
	_aim_indicator.rotation = aim_direction.angle()


func _try_dodge(input_dir: Vector2) -> void:
	if invulnerable or dodge_charges <= 0:
		return
	_dodge_direction = input_dir if input_dir != Vector2.ZERO else aim_direction
	_dodge_time_left = DODGE_DURATION
	invulnerable = true
	dodge_charges -= 1
	dodge_charges_changed.emit(dodge_charges)
	dodged.emit()


func _update_dodge_refresh(delta: float) -> void:
	if dodge_charges >= stats.dodge_count:
		_refresh_progress = 0.0
		return
	_refresh_progress += delta
	if _refresh_progress >= stats.dodge_refresh_time:
		_refresh_progress = 0.0
		dodge_charges += 1
		dodge_charges_changed.emit(dodge_charges)
