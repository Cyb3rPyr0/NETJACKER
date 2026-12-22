class_name Player
extends CharacterBody2D
## Top-down player: movement, mouse aim, dodge dash and camera.

signal dodged
signal dodge_charges_changed(charges: int)
## Health is in half-hearts (6 = 3 hearts).
signal health_changed(health: int, max_health: int)
## `progress` is 0.0 to 1.0 for the charge currently refreshing (1.0 when all charges are ready).
signal dodge_refresh_changed(progress: float, charges: int, max_charges: int)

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
var _stick_aiming: bool = false
var _last_mouse_pos: Vector2 = Vector2.ZERO

@onready var _aim_indicator: Node2D = $AimIndicator
@onready var _camera: Camera2D = $Camera2D


func _ready() -> void:
	add_to_group("player")
	if stats == null:
		stats = DEFAULT_STATS
	health = stats.max_health
	dodge_charges = stats.dodge_count
	_camera.enabled = true
	dodge_charges_changed.emit(dodge_charges)
	emit_state()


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


## Right stick aims while it is pushed. Otherwise the mouse aims, once it moves.
func _update_aim() -> void:
	var stick: Vector2 = Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down")
	var mouse_pos: Vector2 = get_viewport().get_mouse_position()
	if stick != Vector2.ZERO:
		_stick_aiming = true
		aim_direction = stick.normalized()
	elif mouse_pos != _last_mouse_pos:
		_stick_aiming = false
	if not _stick_aiming:
		var to_mouse: Vector2 = get_global_mouse_position() - global_position
		if to_mouse.length_squared() > 1.0:
			aim_direction = to_mouse.normalized()
	_last_mouse_pos = mouse_pos
	_aim_indicator.rotation = aim_direction.angle()


func _try_dodge(input_dir: Vector2) -> void:
	if invulnerable or dodge_charges <= 0:
		return
	_dodge_direction = input_dir if input_dir != Vector2.ZERO else aim_direction
	_dodge_time_left = DODGE_DURATION
	invulnerable = true
	dodge_charges -= 1
	dodge_charges_changed.emit(dodge_charges)
	_emit_dodge_refresh()
	dodged.emit()


func can_heal() -> bool:
	return health < stats.max_health


## Restores health in half-hearts, up to the maximum.
func heal(amount: int) -> void:
	health = mini(health + amount, stats.max_health)
	health_changed.emit(health, stats.max_health)


## Seconds for one dodge charge to refresh. Cybernetics and powerups will adjust this later.
func get_dodge_refresh_time() -> float:
	return stats.dodge_refresh_time


## Re-sends the current health and dodge state so a HUD can initialise itself.
func emit_state() -> void:
	health_changed.emit(health, stats.max_health)
	_emit_dodge_refresh()


func _emit_dodge_refresh() -> void:
	var progress: float = 1.0
	if dodge_charges < stats.dodge_count:
		progress = clampf(_refresh_progress / maxf(get_dodge_refresh_time(), 0.01), 0.0, 1.0)
	dodge_refresh_changed.emit(progress, dodge_charges, stats.dodge_count)


func _update_dodge_refresh(delta: float) -> void:
	if dodge_charges >= stats.dodge_count:
		_refresh_progress = 0.0
		return
	_refresh_progress += delta
	if _refresh_progress >= get_dodge_refresh_time():
		_refresh_progress = 0.0
		dodge_charges += 1
		dodge_charges_changed.emit(dodge_charges)
	_emit_dodge_refresh()
