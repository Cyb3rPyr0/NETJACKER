class_name BasicEnemy
extends Enemy
## Melee grunt. Wanders until it sees the player.
## Far away it crouches, then jumps. Very close it opens its mandibles, then bites.
## Contact damage only lands during the jump or the bite, so each wind-up is the warning.

enum State { WANDER, CHARGE, JUMP, BITE_WINDUP, BITE, RECOVER }

@export var wander_speed: float = 60.0
@export var detection_range: float = 380.0
@export var charge_time: float = 0.55
@export var jump_speed: float = 460.0
@export var jump_time: float = 0.32
@export var recover_time: float = 0.5
@export var jump_height: float = 14.0
## Close enough to bite instead of jumping.
@export var bite_range: float = 56.0
@export var bite_windup: float = 0.42
@export var bite_time: float = 0.2
@export var bite_lunge_speed: float = 170.0

var _state: State = State.WANDER
var _timer: float = 0.0
var _jump_dir: Vector2 = Vector2.RIGHT
var _hit_wall: bool = false

const STAND_TEXTURE: Texture2D = preload("res://assets/sprites/spider_stand.png")
const CROUCH_TEXTURE: Texture2D = preload("res://assets/sprites/spider_crouch.png")
const BITE_TEXTURE: Texture2D = preload("res://assets/sprites/spider_bite.png")

@onready var _body: Sprite2D = $Visual/Body
@onready var _aim_line: Line2D = $AimLine


func _ready() -> void:
	super._ready()
	contact_active = false
	_aim_line.visible = false
	_show_stand()


func _think(delta: float) -> Vector2:
	_timer -= delta
	match _state:
		State.WANDER:
			var player: Node2D = get_player()
			if player != null:
				var distance: float = global_position.distance_to(player.global_position)
				if distance <= bite_range:
					_begin_bite_windup()
					return Vector2.ZERO
				if distance <= detection_range:
					_begin_charge()
					return Vector2.ZERO
			_reset_pose()
			return _wander(delta, wander_speed)
		State.CHARGE:
			_update_charge()
			if _timer <= 0.0:
				_begin_jump()
			return Vector2.ZERO
		State.JUMP:
			_update_jump_pose()
			if _hit_wall or _timer <= 0.0:
				_begin_recover()
				return Vector2.ZERO
			return _jump_dir * jump_speed
		State.BITE_WINDUP:
			_update_bite_windup()
			if _timer <= 0.0:
				_begin_bite()
			return Vector2.ZERO
		State.BITE:
			_update_bite_pose()
			if _hit_wall or _timer <= 0.0:
				_begin_recover()
				return Vector2.ZERO
			return _jump_dir * bite_lunge_speed
		State.RECOVER:
			_reset_pose()
			if _timer <= 0.0:
				_choose_next_attack()
	return Vector2.ZERO


func _after_move(clamped: bool) -> void:
	var attacking: bool = _state == State.JUMP or _state == State.BITE
	_hit_wall = attacking and (clamped or get_slide_collision_count() > 0)


func _on_player_hit(_player: Node2D) -> void:
	# One hit per jump or bite.
	contact_active = false


func _choose_next_attack() -> void:
	var player: Node2D = get_player()
	if player != null:
		var distance: float = global_position.distance_to(player.global_position)
		if distance <= bite_range:
			_begin_bite_windup()
			return
		if distance <= detection_range:
			_begin_charge()
			return
	_enter(State.WANDER, 0.0)


func _begin_charge() -> void:
	_enter(State.CHARGE, charge_time)
	_face_player()


func _begin_jump() -> void:
	_enter(State.JUMP, jump_time)


func _begin_bite_windup() -> void:
	_enter(State.BITE_WINDUP, bite_windup)
	_face_player()


func _begin_bite() -> void:
	_enter(State.BITE, bite_time)


func _begin_recover() -> void:
	_enter(State.RECOVER, recover_time)
	_visual.rotation = 0.0


func _enter(new_state: State, duration: float) -> void:
	_state = new_state
	_timer = duration
	_hit_wall = false
	contact_active = new_state == State.JUMP or new_state == State.BITE
	_aim_line.visible = new_state == State.CHARGE or new_state == State.BITE_WINDUP
	if new_state != State.JUMP and new_state != State.BITE:
		_visual.position = Vector2.ZERO
		_visual.scale = Vector2.ONE
	_apply_state_texture()
	_body.modulate = Color.WHITE


func _apply_state_texture() -> void:
	match _state:
		State.CHARGE:
			_set_texture(CROUCH_TEXTURE)
		State.BITE_WINDUP, State.BITE:
			_set_texture(BITE_TEXTURE)
		_:
			_set_texture(STAND_TEXTURE)


func _set_texture(texture: Texture2D) -> void:
	_body.texture = texture
	_body.flip_h = _jump_dir.x < 0.0


func _face_player() -> void:
	var player: Node2D = get_player()
	if player != null:
		_jump_dir = global_position.direction_to(player.global_position)
		_body.flip_h = _jump_dir.x < 0.0


func _update_charge() -> void:
	var t: float = 1.0 - clampf(_timer / charge_time, 0.0, 1.0)
	# Track for the first half of the wind-up, then lock so the jump can be dodged.
	if t < 0.5:
		_face_player()
	_set_texture(CROUCH_TEXTURE)
	# Legs fold in as the wind-up builds, then the crouch sprite holds the low pose.
	_visual.scale = Vector2(1.0 + 0.16 * t, 1.0 - 0.22 * t)
	_visual.position = Vector2(randf_range(-1.2, 1.2), 4.0 * t) * t
	_body.modulate = Color.WHITE.lerp(Color(1.6, 0.7, 1.3), t)
	var reach: float = jump_speed * jump_time
	_aim_line.points = PackedVector2Array([_jump_dir * 22.0, _jump_dir * reach])
	_aim_line.default_color = Color(1.0, 0.75, 0.25, 0.25 + 0.55 * t)
	_aim_line.width = 2.0 + 3.0 * t


func _update_bite_windup() -> void:
	var t: float = 1.0 - clampf(_timer / bite_windup, 0.0, 1.0)
	# Track briefly, then lock so a close dodge still works.
	if t < 0.5:
		_face_player()
	_set_texture(BITE_TEXTURE)
	# Mandibles stay open while the body pulls back, then the bite lunges.
	_visual.scale = Vector2(1.0 - 0.08 * t, 1.0 + 0.06 * t)
	_visual.position = -_jump_dir * (5.0 * t) + Vector2(randf_range(-0.8, 0.8), randf_range(-0.8, 0.8)) * t
	_body.modulate = Color.WHITE.lerp(Color(1.7, 0.85, 0.45), t)
	var reach: float = bite_lunge_speed * bite_time + 18.0
	_aim_line.points = PackedVector2Array([_jump_dir * 16.0, _jump_dir * reach])
	_aim_line.default_color = Color(1.0, 0.45, 0.2, 0.3 + 0.55 * t)
	_aim_line.width = 2.0 + 2.5 * t


func _update_jump_pose() -> void:
	var t: float = 1.0 - clampf(_timer / jump_time, 0.0, 1.0)
	var hop: float = sin(t * PI)
	_set_texture(STAND_TEXTURE)
	_visual.position = Vector2(0.0, -jump_height * hop)
	_visual.scale = Vector2(1.0 + 0.08 * hop, 1.0 - 0.06 * hop)


func _update_bite_pose() -> void:
	var t: float = 1.0 - clampf(_timer / bite_time, 0.0, 1.0)
	var snap: float = sin(t * PI)
	_set_texture(BITE_TEXTURE)
	_visual.position = _jump_dir * (6.0 * snap)
	_visual.scale = Vector2(1.0 + 0.1 * snap, 1.0 - 0.04 * snap)


func _show_stand() -> void:
	_set_texture(STAND_TEXTURE)
	_body.modulate = Color.WHITE


func _reset_pose() -> void:
	_visual.position = Vector2.ZERO
	_visual.scale = Vector2.ONE
	_visual.rotation = 0.0
	_show_stand()
	_aim_line.visible = false
