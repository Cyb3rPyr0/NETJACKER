extends CharacterBody3D
## One test-room spider. Walks, charges, jumps, and dies. No other enemies.

signal died

const Scale := preload("res://scripts/render/world_scale.gd")
const DETECT: float = 380.0
const WALK_SPEED: float = 60.0
const CHARGE_TIME: float = 0.55
const JUMP_SPEED: float = 460.0
const JUMP_TIME: float = 0.32
const RECOVER_TIME: float = 0.5
const MAX_HEALTH: float = 2.0

enum State { WALK, CHARGE, JUMP, RECOVER, DEAD }

var health: float = MAX_HEALTH
var _state: State = State.WALK
var _timer: float = 0.0
var _jump_dir: Vector3 = Vector3.RIGHT
var _player: Node3D
var _sprite: Sprite3D
var _face: Vector2 = Vector2(0.0, 1.0)

const SPIDER: String = "res://assets/sprites/spider/"
const SECTORS: Array[String] = ["e", "se", "s", "sw", "w", "nw", "n", "ne"]

func _ready() -> void:
	_sprite = $Body
	_show_facing()

func _show_facing() -> void:
	if _sprite == null:
		return
	var sector: int = int(round(_face.angle() / (PI / 4.0))) % 8
	if sector < 0:
		sector += 8
	var facing: String = SECTORS[sector]
	var flip: bool = facing in ["w", "sw", "nw"]
	if facing == "w":
		facing = "e"
	elif facing == "sw":
		facing = "se"
	elif facing == "nw":
		facing = "ne"
	_sprite.texture = load(SPIDER + "walk_" + facing + ".png")
	_sprite.flip_h = flip

func _aim(dir: Vector3) -> void:
	var flat := Vector2(dir.x, dir.z)
	if flat.length() > 0.05:
		_face = flat.normalized()
	_show_facing()

func _physics_process(delta: float) -> void:
	if _state == State.DEAD:
		return
	if _player == null:
		_player = get_parent().get_node_or_null("Player") as Node3D
	_timer -= delta
	match _state:
		State.WALK:
			_walk()
		State.CHARGE:
			velocity = Vector3.ZERO
			if _timer <= 0.0:
				_start_jump()
		State.JUMP:
			velocity = _jump_dir * Scale.metres(JUMP_SPEED)
			if _timer <= 0.0:
				_state = State.RECOVER
				_timer = RECOVER_TIME
				velocity = Vector3.ZERO
				_show_facing()
		State.RECOVER:
			velocity = Vector3.ZERO
			if _timer <= 0.0:
				_state = State.WALK
	move_and_slide()
	if _state == State.JUMP and _player != null and global_position.distance_to(_player.global_position) < 0.7:
		if _player.has_method("take_damage"):
			_player.take_damage(2)

func take_damage(amount: float, _dir: Vector2 = Vector2.ZERO, _knockback: float = 0.0) -> void:
	if _state == State.DEAD or amount <= 0.0:
		return
	health -= amount
	if health <= 0.0:
		_die()

func _walk() -> void:
	if _player != null and global_position.distance_to(_player.global_position) <= Scale.metres(DETECT):
		_state = State.CHARGE
		_timer = CHARGE_TIME
		velocity = Vector3.ZERO
		_show_facing()
		return
	var drift: Vector3 = Vector3(sin(Time.get_ticks_msec() * 0.001), 0.0, cos(Time.get_ticks_msec() * 0.0013))
	velocity = drift.normalized() * Scale.metres(WALK_SPEED)
	_aim(velocity)

func _start_jump() -> void:
	_state = State.JUMP
	_timer = JUMP_TIME
	if _player != null:
		_jump_dir = _player.global_position - global_position
		_jump_dir.y = 0.0
		if _jump_dir.length() < 0.01:
			_jump_dir = Vector3.RIGHT
		_jump_dir = _jump_dir.normalized()
	_aim(_jump_dir)

func _die() -> void:
	_state = State.DEAD
	velocity = Vector3.ZERO
	_show_facing()
	if _sprite != null:
		_sprite.modulate = Color(0.3, 0.3, 0.3, 1)
	died.emit()
	await get_tree().create_timer(0.8).timeout
	queue_free()
