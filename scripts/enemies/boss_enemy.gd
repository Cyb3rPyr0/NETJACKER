class_name BossEnemy
extends Enemy
## Floor 1 boss. Keeps its distance, telegraphs a fan of shots, and from half health
## also charges. Contact damage only lands during a charge, so the wind-up is the warning.

signal health_changed(health: float, max_health: float)

const PROJECTILE: PackedScene = preload("res://scenes/enemies/enemy_projectile.tscn")
const HEART_PICKUP: PackedScene = preload("res://scenes/pickups/heart_pickup.tscn")
const SCRAP_PICKUP: PackedScene = preload("res://scenes/pickups/scrap_pickup.tscn")
const ITEM_PICKUP: PackedScene = preload("res://scenes/pickups/item_pickup.tscn")
const ITEM_POOL: ItemPool = preload("res://data/items/floor_1_item_pool.tres")

enum State { APPROACH, SHOT_WINDUP, CHARGE_WINDUP, CHARGE, RECOVER }

@export var move_speed: float = 72.0
@export var phase2_speed: float = 98.0
@export var preferred_distance: float = 240.0
@export var fire_interval: float = 2.1
@export var phase2_fire_interval: float = 1.45
@export var shot_windup: float = 0.7
@export var bullet_speed: float = 250.0
@export var phase2_bullet_speed: float = 290.0
@export var charge_interval: float = 3.4
@export var charge_windup: float = 0.8
@export var charge_speed: float = 440.0
@export var charge_time: float = 0.48
@export var recover_time: float = 0.85
@export var charge_damage: int = 2
@export var phase2_ratio: float = 0.5
@export var scrap_reward: int = 8

var _state: State = State.APPROACH
var _timer: float = 0.0
var _fire_cd: float = 1.3
var _charge_cd: float = 2.6
var _aim: Vector2 = Vector2.LEFT
var _phase2: bool = false
var _hit_wall: bool = false
var _bob_time: float = 0.0

@onready var _body: Sprite2D = $Visual/Body
@onready var _aim_line: Line2D = $AimLine


func _ready() -> void:
	super._ready()
	add_to_group("boss")
	contact_damage = charge_damage
	contact_active = false
	_aim_line.visible = false
	_bob_time = randf() * TAU
	health_changed.emit(health, max_health)


func take_damage(amount: float, hit_direction: Vector2, knockback: float = 0.0) -> void:
	super.take_damage(amount, hit_direction, knockback)
	if health <= 0.0:
		return
	health_changed.emit(health, max_health)
	if not _phase2 and health <= max_health * phase2_ratio:
		_enter_phase2()


func _think(delta: float) -> Vector2:
	_timer -= delta
	_fire_cd -= delta
	_charge_cd -= delta
	_bob_time += delta * 2.4
	match _state:
		State.APPROACH:
			return _approach(delta)
		State.SHOT_WINDUP:
			_update_shot_windup()
			if _timer <= 0.0:
				_fire_fan()
				_enter(State.RECOVER, recover_time * 0.45)
			return Vector2.ZERO
		State.CHARGE_WINDUP:
			_update_charge_windup()
			if _timer <= 0.0:
				_enter(State.CHARGE, charge_time)
			return Vector2.ZERO
		State.CHARGE:
			if _hit_wall or _timer <= 0.0:
				_enter(State.RECOVER, recover_time)
				return Vector2.ZERO
			return _aim * charge_speed
		State.RECOVER:
			_reset_pose()
			if _timer <= 0.0:
				_enter(State.APPROACH, 0.0)
	return Vector2.ZERO


func _after_move(clamped: bool) -> void:
	_hit_wall = _state == State.CHARGE and (clamped or get_slide_collision_count() > 0)


func _on_player_hit(_player: Node2D) -> void:
	contact_active = false


func _die(hit_direction: Vector2) -> void:
	health_changed.emit(0.0, max_health)
	_drop_rewards()
	super._die(hit_direction)


func _approach(_delta: float) -> Vector2:
	var player: Node2D = get_player()
	if player == null:
		_reset_pose()
		return Vector2.ZERO

	_face(player.global_position)
	_reset_pose()
	_visual.position.y = sin(_bob_time) * 2.5

	if _phase2 and _charge_cd <= 0.0 and global_position.distance_to(player.global_position) < 460.0:
		_begin_charge(player)
		return Vector2.ZERO
	if _fire_cd <= 0.0:
		_begin_shot(player)
		return Vector2.ZERO

	var to_player: Vector2 = player.global_position - global_position
	var dist: float = to_player.length()
	var dir: Vector2 = to_player / maxf(dist, 0.001)
	var speed: float = phase2_speed if _phase2 else move_speed
	if dist > preferred_distance + 20.0:
		return dir * speed
	if dist < preferred_distance - 40.0:
		return -dir * speed * 0.7
	return dir.orthogonal() * speed * 0.45


func _begin_shot(player: Node2D) -> void:
	_aim = global_position.direction_to(player.global_position)
	_enter(State.SHOT_WINDUP, shot_windup)


func _begin_charge(player: Node2D) -> void:
	_aim = global_position.direction_to(player.global_position)
	_charge_cd = charge_interval
	_enter(State.CHARGE_WINDUP, charge_windup)


func _update_shot_windup() -> void:
	var t: float = 1.0 - clampf(_timer / shot_windup, 0.0, 1.0)
	if t < 0.5:
		var player: Node2D = get_player()
		if player != null:
			_aim = global_position.direction_to(player.global_position)
			_face(player.global_position)
	_visual.scale = Vector2.ONE * (1.0 + 0.08 * t)
	_body.modulate = Color.WHITE.lerp(Color(1.8, 0.55, 0.45), t)
	_show_aim_line(210.0 + 40.0 * t, t)


func _update_charge_windup() -> void:
	var t: float = 1.0 - clampf(_timer / charge_windup, 0.0, 1.0)
	if t < 0.5:
		var player: Node2D = get_player()
		if player != null:
			_aim = global_position.direction_to(player.global_position)
	_face_dir(_aim)
	_visual.position = Vector2(randf_range(-2.0, 2.0), randf_range(-2.0, 2.0)) * (0.4 + t)
	_visual.scale = Vector2(1.0 + 0.1 * t, 1.0 - 0.08 * t)
	_body.modulate = Color.WHITE.lerp(Color(2.2, 0.45, 0.4), t)
	_show_aim_line(charge_speed * charge_time, t)


func _fire_fan() -> void:
	var count: int = 5 if _phase2 else 3
	var spread: float = deg_to_rad(12.0 if _phase2 else 14.0)
	var speed: float = phase2_bullet_speed if _phase2 else bullet_speed
	var start: float = -spread * float(count - 1) * 0.5
	for i: int in count:
		var dir: Vector2 = _aim.rotated(start + spread * float(i))
		var bullet: EnemyProjectile = PROJECTILE.instantiate() as EnemyProjectile
		bullet.direction = dir
		bullet.speed = speed
		bullet.damage = 2
		bullet.rotation = dir.angle()
		_spawn_in_world(bullet, global_position + dir * 52.0)
	_fire_cd = phase2_fire_interval if _phase2 else fire_interval


func _enter_phase2() -> void:
	_phase2 = true
	_fire_cd = minf(_fire_cd, 0.4)
	_charge_cd = 0.6
	_body.modulate = Color(1.25, 0.75, 0.72, 1.0)


func _enter(new_state: State, duration: float) -> void:
	_state = new_state
	_timer = duration
	_hit_wall = false
	contact_active = new_state == State.CHARGE
	_aim_line.visible = new_state == State.SHOT_WINDUP or new_state == State.CHARGE_WINDUP
	if new_state != State.CHARGE:
		_visual.position = Vector2.ZERO
		_visual.scale = Vector2.ONE
	if new_state != State.SHOT_WINDUP and new_state != State.CHARGE_WINDUP:
		_body.modulate = Color(1.25, 0.75, 0.72, 1.0) if _phase2 else Color.WHITE


func _reset_pose() -> void:
	_visual.position = Vector2.ZERO
	_visual.scale = Vector2.ONE
	_aim_line.visible = false


func _face(world_pos: Vector2) -> void:
	_face_dir(global_position.direction_to(world_pos))


func _face_dir(direction: Vector2) -> void:
	# Art faces right, so flip when the player is on the left.
	_body.flip_h = direction.x < 0.0


func _show_aim_line(length: float, t: float) -> void:
	_aim_line.visible = true
	_aim_line.points = PackedVector2Array([_aim * 36.0, _aim * length])
	_aim_line.default_color = Color(1.0, 0.2, 0.25, 0.28 + 0.55 * t)
	_aim_line.width = 3.0 + 4.0 * t


func _drop_rewards() -> void:
	var heart: Pickup = HEART_PICKUP.instantiate() as Pickup
	heart.require_interact = true
	_spawn_in_world(heart, global_position + Vector2(-28, 8))
	var scrap: Pickup = SCRAP_PICKUP.instantiate() as Pickup
	scrap.amount = scrap_reward
	scrap.require_interact = true
	_spawn_in_world(scrap, global_position + Vector2(28, 8))
	_drop_item_reward()


## One random weapon or cybernetic, on top of the heart and scrap.
func _drop_item_reward() -> void:
	var choices: Array[Dictionary] = ITEM_POOL.pick_choices(1, Run.rng)
	if choices.is_empty():
		return
	var pickup: ItemPickup = ITEM_PICKUP.instantiate() as ItemPickup
	if pickup == null:
		return
	pickup.require_interact = true
	pickup.setup(choices[0])
	_spawn_in_world(pickup, global_position + Vector2(0, 42))
