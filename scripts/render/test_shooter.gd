extends CharacterBody3D
## Keeps distance and fires. A shot costs half a heart.

signal died

const Scale := preload("res://scripts/render/world_scale.gd")
const Sfx := preload("res://scripts/render/test_sfx.gd")
const SHOT: PackedScene = preload("res://scenes/render/test_enemy_shot.tscn")
const BODY: Texture2D = preload("res://assets/sprites/shooter.png")
const BODY_N: Texture2D = preload("res://assets/sprites/shooter_n.png")
const MAX_HEALTH: float = 2.0
const MOVE_SPEED: float = 80.0
const FIRE_INTERVAL: float = 1.7
const BULLET_SPEED: float = 240.0
const BULLET_DAMAGE: float = 1.0
const KEEP: float = 5.0

var health: float = MAX_HEALTH
var elite: bool = false
var _player: Node3D
var _dead: bool = false
var _fire_timer: float = 1.0
var _sprite: Sprite3D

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
	_fire_timer = randf_range(0.6, FIRE_INTERVAL)

func _physics_process(delta: float) -> void:
	if _dead:
		return
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Node3D
	var away := Vector3.ZERO
	if _player != null:
		away = global_position - _player.global_position
		away.y = 0.0
	var dist: float = away.length()
	var move := Vector3.ZERO
	if dist > 0.05:
		if dist < KEEP - 0.6:
			move = away.normalized() * Scale.metres(MOVE_SPEED)
		elif dist > KEEP + 0.8:
			move = -away.normalized() * Scale.metres(MOVE_SPEED)
	velocity = move
	move_and_slide()
	_fire_timer -= delta
	if _fire_timer <= 0.0 and _player != null:
		_fire_timer = FIRE_INTERVAL
		_shoot()

func _shoot() -> void:
	var aim := Vector3(_player.global_position.x - global_position.x, 0.0, _player.global_position.z - global_position.z)
	if aim.length() < 0.05:
		return
	aim = aim.normalized()
	var shot: Area3D = SHOT.instantiate() as Area3D
	get_parent().add_child(shot)
	shot.global_position = global_position + Vector3(0.0, 0.8, 0.0) + aim * 0.6
	shot.set("direction", aim)
	shot.set("speed", BULLET_SPEED)
	shot.set("damage", BULLET_DAMAGE)

func take_damage(amount: float, dir: Vector2 = Vector2.ZERO, knockback: float = 0.0) -> void:
	if _dead or amount <= 0.0:
		return
	health -= amount
	Sfx.play(self, Sfx.HIT, "HitSfx")
	if dir != Vector2.ZERO and knockback > 0.0:
		global_position += Vector3(dir.x, 0.0, dir.y).normalized() * 0.12
	if health <= 0.0:
		_dead = true
		health = 0.0
		died.emit()
		await get_tree().create_timer(0.4).timeout
		queue_free()
