class_name BasicEnemy
extends CharacterBody2D
## Simple placeholder enemy: wanders inside its room and chases the player when close.
## It has no attack yet.

signal died

@export var max_health: float = 3.0
@export var wander_speed: float = 60.0
@export var chase_speed: float = 90.0
@export var detection_range: float = 350.0
@export var wander_distance: float = 150.0
@export var wall_margin: float = 48.0
@export var knockback_decay: float = 900.0

var health: float
var _room: Room
var _wander_target: Vector2
var _wander_timer: float = 0.0
var _knockback: Vector2 = Vector2.ZERO

@onready var _visual: Node2D = $Visual


func _ready() -> void:
	health = max_health
	var node: Node = get_parent()
	while node != null and _room == null:
		_room = node as Room
		node = node.get_parent()
	_wander_target = global_position


func _physics_process(delta: float) -> void:
	var player: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	var move_velocity: Vector2 = Vector2.ZERO

	if player != null and global_position.distance_to(player.global_position) <= detection_range:
		move_velocity = global_position.direction_to(player.global_position) * chase_speed
	else:
		_wander_timer -= delta
		if _wander_timer <= 0.0 or global_position.distance_to(_wander_target) < 6.0:
			_pick_wander_target()
		if global_position.distance_to(_wander_target) >= 6.0:
			move_velocity = global_position.direction_to(_wander_target) * wander_speed

	_knockback = _knockback.move_toward(Vector2.ZERO, knockback_decay * delta)
	velocity = move_velocity + _knockback
	move_and_slide()
	_clamp_to_room()


## `knockback` is the push strength in px/s, set by the weapon that hit.
func take_damage(amount: float, hit_direction: Vector2, knockback: float = 0.0) -> void:
	if health <= 0.0:
		return
	health -= amount
	if health <= 0.0:
		died.emit()
		queue_free()
		return
	_knockback = hit_direction.normalized() * knockback
	_flash()


func _pick_wander_target() -> void:
	_wander_timer = randf_range(1.0, 2.0)
	var offset: Vector2 = Vector2.from_angle(randf() * TAU) * randf_range(wander_distance * 0.4, wander_distance)
	_wander_target = _clamp_point(global_position + offset)


func _clamp_point(point: Vector2) -> Vector2:
	if _room == null:
		return point
	var bounds: Rect2 = _room.get_bounds().grow(-wall_margin)
	return Vector2(
		clampf(point.x, bounds.position.x, bounds.end.x),
		clampf(point.y, bounds.position.y, bounds.end.y)
	)


func _clamp_to_room() -> void:
	global_position = _clamp_point(global_position)


func _flash() -> void:
	_visual.modulate = Color(2.5, 0.2, 0.2, 1.0)
	var tween: Tween = create_tween()
	tween.tween_property(_visual, "modulate", Color.WHITE, 0.15)
