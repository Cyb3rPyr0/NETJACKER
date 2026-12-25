extends CharacterBody3D
## Runs at the player after a short wind-up. The charge hit costs a full heart.

signal died

const Scale := preload("res://scripts/render/world_scale.gd")
const Sfx := preload("res://scripts/render/test_sfx.gd")
const BODY: Texture2D = preload("res://assets/sprites/charger.png")
const BODY_N: Texture2D = preload("res://assets/sprites/charger_n.png")
const MAX_HEALTH: float = 3.0
const WALK_SPEED: float = 70.0
const CHARGE_SPEED: float = 420.0
const WINDUP: float = 0.45
const CHARGE_TIME: float = 0.38
const RECOVER: float = 0.55
const HIT_DAMAGE: int = 2
const REACH: float = 1.2

enum State { WALK, WINDUP, CHARGE, RECOVER, DEAD }

var health: float = MAX_HEALTH
var elite: bool = false
var _state: State = State.WALK
var _timer: float = 0.0
var _dir: Vector3 = Vector3.RIGHT
var _player: Node3D
var _sprite: Sprite3D
var _hit: bool = false

func _ready() -> void:
	add_to_group("enemy")
	_sprite = $Body
	_sprite.texture = BODY
	var metal := StandardMaterial3D.new()
	metal.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	metal.alpha_scissor_threshold = 0.5
	metal.metallic = 0.7
	metal.roughness = 0.65
	metal.albedo_texture = BODY
	metal.normal_enabled = true
	metal.normal_texture = BODY_N
	metal.cull_mode = BaseMaterial3D.CULL_DISABLED
	metal.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_sprite.material_override = metal
	_player = get_tree().get_first_node_in_group("player") as Node3D

func _physics_process(delta: float) -> void:
	if _state == State.DEAD:
		return
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Node3D
	_timer = maxf(_timer - delta, 0.0)
	var move := Vector3.ZERO
	match _state:
		State.WALK:
			move = _toward_player() * Scale.metres(WALK_SPEED)
			if _flat() < 3.4:
				_state = State.WINDUP
				_timer = WINDUP
				_dir = _toward_player()
		State.WINDUP:
			_dir = _toward_player()
			if _timer <= 0.0:
				_state = State.CHARGE
				_timer = CHARGE_TIME
				_hit = false
		State.CHARGE:
			move = _dir * Scale.metres(CHARGE_SPEED)
			_try_hit()
			if _timer <= 0.0:
				_state = State.RECOVER
				_timer = RECOVER
		State.RECOVER:
			if _timer <= 0.0:
				_state = State.WALK
	velocity = move
	move_and_slide()

func _toward_player() -> Vector3:
	if _player == null:
		return Vector3.RIGHT
	var delta := _player.global_position - global_position
	delta.y = 0.0
	if delta.length() < 0.05:
		return _dir
	return delta.normalized()

func _flat() -> float:
	if _player == null:
		return 99.0
	return Vector2(_player.global_position.x - global_position.x, _player.global_position.z - global_position.z).length()

func _try_hit() -> void:
	if _hit or _player == null or not _player.has_method("take_damage"):
		return
	if _flat() > REACH:
		return
	_hit = true
	var away := _player.global_position - global_position
	_player.take_damage(HIT_DAMAGE, Vector2(away.x, away.z))

func take_damage(amount: float, dir: Vector2 = Vector2.ZERO, knockback: float = 0.0) -> void:
	if _state == State.DEAD or amount <= 0.0:
		return
	health -= amount
	Sfx.play(self, Sfx.HIT, "HitSfx")
	if dir != Vector2.ZERO and knockback > 0.0 and _state != State.CHARGE:
		global_position += Vector3(dir.x, 0.0, dir.y).normalized() * 0.15
	if health <= 0.0:
		_die()

func _die() -> void:
	_state = State.DEAD
	health = 0.0
	died.emit()
	await get_tree().create_timer(0.45).timeout
	queue_free()
