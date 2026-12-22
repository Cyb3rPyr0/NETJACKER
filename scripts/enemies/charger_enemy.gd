class_name ChargerEnemy
extends Enemy
## Heavy enemy: wanders, then telegraphs and dashes in a straight line for a big hit.
## Stuns itself against walls, then recovers before charging again.

enum State { WANDER, TELEGRAPH, DASH, STUN, RECOVER }

@export var wander_speed: float = 45.0
@export var trigger_range: float = 450.0
@export var telegraph_time: float = 0.6
@export var dash_speed: float = 520.0
@export var dash_time: float = 0.5
@export var stun_time: float = 0.6
@export var recover_time: float = 1.0
@export var dash_damage: int = 2

var _state: State = State.WANDER
var _timer: float = 0.0
var _dash_dir: Vector2 = Vector2.RIGHT
var _hit_wall: bool = false

@onready var _body: CanvasItem = $Visual/Body
@onready var _aim_line: Line2D = $AimLine


func _ready() -> void:
	super._ready()
	contact_damage = dash_damage
	contact_active = false
	_aim_line.visible = false


func _think(delta: float) -> Vector2:
	_timer -= delta
	match _state:
		State.WANDER:
			var player: Node2D = get_player()
			if player != null and global_position.distance_to(player.global_position) <= trigger_range:
				_enter(State.TELEGRAPH, telegraph_time)
				_dash_dir = global_position.direction_to(player.global_position)
				return Vector2.ZERO
			return _wander(delta, wander_speed)
		State.TELEGRAPH:
			_update_telegraph()
			if _timer <= 0.0:
				_enter(State.DASH, dash_time)
			return Vector2.ZERO
		State.DASH:
			if _hit_wall:
				_enter(State.STUN, stun_time)
				return Vector2.ZERO
			if _timer <= 0.0:
				_enter(State.RECOVER, recover_time)
				return Vector2.ZERO
			return _dash_dir * dash_speed
		State.STUN:
			_visual.position = Vector2(randf_range(-1.5, 1.5), randf_range(-1.5, 1.5))
			if _timer <= 0.0:
				_enter(State.RECOVER, recover_time)
		State.RECOVER:
			if _timer <= 0.0:
				_enter(State.WANDER, 0.0)
	return Vector2.ZERO


func _after_move(clamped: bool) -> void:
	_hit_wall = _state == State.DASH and (clamped or get_slide_collision_count() > 0)


func _on_player_hit(_player: Node2D) -> void:
	# One big hit per dash.
	contact_active = false


func _enter(new_state: State, duration: float) -> void:
	_state = new_state
	_timer = duration
	_hit_wall = false
	_visual.position = Vector2.ZERO
	_aim_line.visible = new_state == State.TELEGRAPH
	contact_active = new_state == State.DASH
	_body.modulate = Color.WHITE
	if new_state == State.DASH:
		_face_dash()


func _update_telegraph() -> void:
	var t: float = 1.0 - clampf(_timer / telegraph_time, 0.0, 1.0)
	# Track the player for the first half, then lock the line in.
	if t < 0.5:
		var player: Node2D = get_player()
		if player != null:
			_dash_dir = global_position.direction_to(player.global_position)
	_face_dash()
	_visual.position = Vector2(randf_range(-2.5, 2.5), randf_range(-2.5, 2.5)) * (0.4 + t)
	_body.modulate = Color(1.0, 1.0, 1.0).lerp(Color(2.5, 2.0, 2.0), t)
	_aim_line.points = PackedVector2Array([_dash_dir * 30.0, _dash_dir * dash_speed * dash_time])
	_aim_line.default_color = Color(1.0, 0.15, 0.2, 0.25 + 0.6 * t)
	_aim_line.width = 3.0 + 5.0 * t


func _face_dash() -> void:
	# The brute art is drawn facing right, so flip it instead of spinning the sprite.
	_visual.rotation = 0.0
	var sprite: Sprite2D = _body as Sprite2D
	if sprite != null:
		sprite.flip_h = _dash_dir.x < 0.0
	else:
		_visual.rotation = _dash_dir.angle()
