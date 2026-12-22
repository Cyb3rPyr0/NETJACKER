class_name ShooterEnemy
extends Enemy
## Keeps its distance from the player, strafes, and fires slow aimed bullets after a short telegraph.

const PROJECTILE: PackedScene = preload("res://scenes/enemies/enemy_projectile.tscn")

@export var min_distance: float = 280.0
@export var max_distance: float = 350.0
@export var move_speed: float = 110.0
@export var strafe_speed: float = 55.0
@export var fire_interval: float = 1.8
@export var telegraph_time: float = 0.4
@export var bullet_speed: float = 260.0
@export var bullet_damage: int = 1

var _fire_timer: float
var _charge_left: float = 0.0
var _charging: bool = false
var _strafe_sign: float = 1.0
var _strafe_timer: float = 0.0
var _blocked: bool = false

@onready var _core: CanvasItem = $Visual/Body
var _hover_time: float = 0.0


func _ready() -> void:
	super._ready()
	_fire_timer = randf_range(0.8, fire_interval)
	_hover_time = randf() * TAU


func _think(delta: float) -> Vector2:
	var player: Node2D = get_player()
	if player == null:
		return Vector2.ZERO

	_update_firing(delta, player)
	_hover_time += delta * 3.2
	_visual.position.y = sin(_hover_time) * 3.0
	var sprite: Sprite2D = _core as Sprite2D
	if sprite != null:
		# Art faces left, so flip when the player is on the right.
		sprite.flip_h = player.global_position.x > global_position.x

	_strafe_timer -= delta
	if _strafe_timer <= 0.0:
		_strafe_timer = randf_range(1.2, 2.4)
		_strafe_sign = -_strafe_sign

	var to_player: Vector2 = player.global_position - global_position
	var dist: float = to_player.length()
	var dir: Vector2 = to_player / maxf(dist, 0.001)
	var side: Vector2 = dir.orthogonal() * _strafe_sign
	var result: Vector2 = side * strafe_speed
	if dist < min_distance:
		result += -dir * move_speed
		if _blocked:
			# Backed into a wall: slide sideways instead of sticking.
			result = side * move_speed
	elif dist > max_distance:
		result += dir * move_speed
	# Plant the feet while charging a shot.
	return result * (0.3 if _charging else 1.0)


func _after_move(clamped: bool) -> void:
	_blocked = clamped or get_slide_collision_count() > 0


func _update_firing(delta: float, player: Node2D) -> void:
	if _charging:
		_charge_left -= delta
		var t: float = 1.0 - clampf(_charge_left / telegraph_time, 0.0, 1.0)
		_core.modulate = Color(1.0, 1.0, 1.0).lerp(Color(4.0, 3.0, 4.0), t)
		_visual.scale = Vector2.ONE * (1.0 + 0.25 * t)
		if _charge_left <= 0.0:
			_charging = false
			_core.modulate = Color.WHITE
			_visual.scale = Vector2.ONE
			_fire(player)
			_fire_timer = fire_interval
		return
	_fire_timer -= delta
	if _fire_timer <= 0.0:
		_charging = true
		_charge_left = telegraph_time


func _fire(player: Node2D) -> void:
	var bullet: EnemyProjectile = PROJECTILE.instantiate() as EnemyProjectile
	bullet.direction = global_position.direction_to(player.global_position)
	bullet.speed = bullet_speed
	bullet.damage = bullet_damage
	bullet.rotation = bullet.direction.angle()
	_spawn_in_world(bullet, global_position + bullet.direction * 24.0)
