class_name Player
extends CharacterBody2D
## Top-down player: movement, mouse aim, dodge dash and camera.

signal dodged
signal dodge_charges_changed(charges: int)
## Health is in half-hearts (6 = 3 hearts).
signal health_changed(health: int, max_health: int)
## `progress` is 0.0 to 1.0 for the charge currently refreshing (1.0 when all charges are ready).
signal dodge_refresh_changed(progress: float, charges: int, max_charges: int)
## Emitted once when health reaches 0.
signal died

const BASE_SPEED: float = 240.0
const ACCELERATION: float = 2200.0
const FRICTION: float = 2600.0
const DODGE_DURATION: float = 0.2
const DODGE_SPEED: float = 620.0
const HIT_INVULNERABLE_TIME: float = 1.0
const HIT_FLASH_TIME: float = 0.18
const BLINK_INTERVAL: float = 0.08
const KNOCKBACK_SPEED: float = 280.0
const KNOCKBACK_DECAY: float = 1400.0
const HIT_COLOR: Color = Color(1.0, 0.2, 0.2, 1.0)
const DEFAULT_STATS: CharacterStats = preload("res://data/characters/basic.tres")
const IDLE_TEXTURE: Texture2D = preload("res://assets/sprites/player_idle.png")
const WALK_TEXTURE: Texture2D = preload("res://assets/sprites/player_walk.png")
const FRONT_TEXTURE: Texture2D = preload("res://assets/sprites/player_front.png")
const BACK_TEXTURE: Texture2D = preload("res://assets/sprites/player_back.png")

@export var stats: CharacterStats = DEFAULT_STATS

## Current health in half-hearts.
var health: int = 0
var aim_direction: Vector2 = Vector2.RIGHT
## True only during the dodge dash.
var invulnerable: bool = false
## True for a short time after being hit (separate from the dodge flag).
var hit_invulnerable: bool = false
var dead: bool = false
var dodge_charges: int = 0

var _move_velocity: Vector2 = Vector2.ZERO
var _knockback: Vector2 = Vector2.ZERO
var _hit_invuln_left: float = 0.0
var _hit_flash_left: float = 0.0

var _dodge_time_left: float = 0.0
var _dodge_direction: Vector2 = Vector2.ZERO
var _refresh_progress: float = 0.0
var _stick_aiming: bool = false
var _last_mouse_pos: Vector2 = Vector2.ZERO
## Body art faces right. Flip it when aiming left so the character stays upright.
var _facing_left: bool = false
var _anim_time: float = 0.0

@onready var _aim_indicator: Node2D = $AimIndicator
@onready var _body_sprite: Sprite2D = $Body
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
	_update_dodge_refresh(delta)
	_update_hit_state(delta)
	_knockback = _knockback.move_toward(Vector2.ZERO, KNOCKBACK_DECAY * delta)

	if dead:
		_move_velocity = _move_velocity.move_toward(Vector2.ZERO, FRICTION * delta)
	else:
		_update_aim()
		var input_dir: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
		if Input.is_action_just_pressed("dodge"):
			_try_dodge(input_dir)

		if invulnerable:
			_dodge_time_left -= delta
			_move_velocity = _dodge_direction * DODGE_SPEED
			if _dodge_time_left <= 0.0:
				invulnerable = false
		else:
			var target: Vector2 = input_dir * BASE_SPEED * stats.speed_multiplier
			var rate: float = ACCELERATION if input_dir != Vector2.ZERO else FRICTION
			_move_velocity = _move_velocity.move_toward(target, rate * delta)

	velocity = _move_velocity + _knockback
	move_and_slide()
	# Keep walls from building up hidden speed in either component.
	_move_velocity = velocity - _knockback
	_update_body_anim(delta)


## Damage in half-hearts (standard hit = 1, big hit = 2). `from_direction` points from the
## attacker towards the player, so knockback pushes along it.
func take_damage(amount: int, from_direction: Vector2 = Vector2.ZERO) -> void:
	if dead or invulnerable or hit_invulnerable or amount <= 0:
		return
	health = maxi(health - amount, 0)
	health_changed.emit(health, stats.max_health)
	_knockback = from_direction.normalized() * KNOCKBACK_SPEED
	hit_invulnerable = true
	_hit_invuln_left = HIT_INVULNERABLE_TIME
	_hit_flash_left = HIT_FLASH_TIME
	if health <= 0:
		_die()


## Brings the player back at full health with everything reset.
func revive() -> void:
	health = stats.max_health
	dead = false
	invulnerable = false
	hit_invulnerable = false
	_hit_invuln_left = 0.0
	_hit_flash_left = 0.0
	_knockback = Vector2.ZERO
	_move_velocity = Vector2.ZERO
	_dodge_time_left = 0.0
	_refresh_progress = 0.0
	dodge_charges = stats.dodge_count
	modulate = Color.WHITE
	var weapons: Node = get_node_or_null("WeaponController")
	if weapons != null:
		weapons.process_mode = Node.PROCESS_MODE_INHERIT
		var current_weapon: Variant = weapons.get("weapon")
		if current_weapon != null:
			weapons.call("set_weapon", current_weapon)
	dodge_charges_changed.emit(dodge_charges)
	emit_state()


func _die() -> void:
	dead = true
	invulnerable = false
	hit_invulnerable = false
	_hit_invuln_left = 0.0
	_dodge_time_left = 0.0
	var weapons: Node = get_node_or_null("WeaponController")
	if weapons != null:
		weapons.process_mode = Node.PROCESS_MODE_DISABLED
	modulate = Color(1.0, 1.0, 1.0, 0.45)
	died.emit()


## Runs the post-hit timer plus the red flash and blink.
func _update_hit_state(delta: float) -> void:
	if dead or not hit_invulnerable:
		return
	_hit_invuln_left -= delta
	if _hit_invuln_left <= 0.0:
		hit_invulnerable = false
		modulate = Color.WHITE
		return
	if _hit_flash_left > 0.0:
		_hit_flash_left -= delta
		modulate = HIT_COLOR
	else:
		var visible_phase: bool = int(_hit_invuln_left / BLINK_INTERVAL) % 2 == 0
		modulate = Color(1.0, 1.0, 1.0, 1.0 if visible_phase else 0.3)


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
	if absf(aim_direction.x) > 0.05:
		_facing_left = aim_direction.x < 0.0
	# The pistol is drawn in the character art, so the old separate gun stays hidden.
	_aim_indicator.scale.y = -1.0 if _facing_left else 1.0


## Smooth idle breath and walk bob. The held pistol stays in the sprite.
func _update_body_anim(delta: float) -> void:
	var moving: bool = not dead and _move_velocity.length() > 24.0 and not invulnerable
	_body_sprite.texture = _texture_for_aim(moving)
	_body_sprite.flip_h = _facing_left and absf(aim_direction.x) >= absf(aim_direction.y)
	_anim_time += delta * (11.0 if moving else 2.4)
	var bob: float = sin(_anim_time) * (2.4 if moving else 1.0)
	var lean: float = 0.0
	if moving:
		lean = clampf(_move_velocity.x / BASE_SPEED, -1.0, 1.0) * 0.06
	_body_sprite.position = Vector2(0.0, -34.0 + bob)
	_body_sprite.rotation = lean
	if invulnerable:
		_body_sprite.scale = Vector2(1.08, 0.9)
	else:
		_body_sprite.scale = Vector2.ONE


func _texture_for_aim(moving: bool) -> Texture2D:
	if absf(aim_direction.y) > absf(aim_direction.x):
		return FRONT_TEXTURE if aim_direction.y > 0.0 else BACK_TEXTURE
	return WALK_TEXTURE if moving else IDLE_TEXTURE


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
