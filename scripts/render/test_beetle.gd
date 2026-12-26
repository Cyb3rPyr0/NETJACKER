extends CharacterBody3D
## Walks, keeps distance, and fires three shots in a spread.

signal died

const Scale := preload("res://scripts/render/world_scale.gd")
const Sfx := preload("res://scripts/render/test_sfx.gd")
const SHOT: PackedScene = preload("res://scenes/render/test_enemy_shot.tscn")
const ART: String = "res://assets/sprites/beetle/"
const SECTORS: Array[String] = ["e", "se", "s", "sw", "w", "nw", "n", "ne"]
const MAX_HEALTH: float = 3.0
const MOVE_SPEED: float = 70.0
const FIRE_INTERVAL: float = 2.1
const BULLET_SPEED: float = 230.0
const BULLET_DAMAGE: float = 1.0
const KEEP: float = 5.2
const SPREAD: float = 0.28

var health: float = MAX_HEALTH
var elite: bool = false
var _player: Node3D
var _dead: bool = false
var _fire_timer: float = 1.0
var _sprite: Sprite3D
var _metal: StandardMaterial3D
var _glow: Sprite3D
var _face: Vector2 = Vector2(0.0, 1.0)
var _shown: String = ""

func _ready() -> void:
	add_to_group("enemy")
	_sprite = $Body
	_paint_body()
	_player = get_tree().get_first_node_in_group("player") as Node3D
	_fire_timer = randf_range(0.7, FIRE_INTERVAL)
	_show_facing()

func _paint_body() -> void:
	var metal := StandardMaterial3D.new()
	metal.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	metal.alpha_scissor_threshold = 0.5
	metal.metallic = 0.93
	metal.roughness = 0.7
	metal.metallic_specular = 0.22
	metal.normal_enabled = true
	metal.emission_enabled = false
	metal.cull_mode = BaseMaterial3D.CULL_DISABLED
	metal.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_metal = metal
	_sprite.material_override = metal
	_glow = Sprite3D.new()
	_glow.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_glow.shaded = false
	_glow.pixel_size = _sprite.pixel_size
	_glow.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	_glow.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_sprite.add_child(_glow)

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
	var key: String = facing + ("f" if flip else "")
	if key == _shown:
		return
	_shown = key
	_sprite.texture = load(ART + facing + ".png")
	_sprite.flip_h = flip
	_metal.albedo_texture = _sprite.texture
	_metal.normal_texture = load(ART + facing + "_n.png")
	_glow.texture = load(ART + facing + "_e.png")
	_glow.flip_h = flip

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
	if move.length() > 0.05:
		_face = Vector2(move.x, move.z).normalized()
	elif _player != null:
		var look := Vector2(_player.global_position.x - global_position.x, _player.global_position.z - global_position.z)
		if look.length() > 0.05:
			_face = look.normalized()
	_show_facing()
	_fire_timer -= delta
	if _fire_timer <= 0.0 and _player != null:
		_fire_timer = FIRE_INTERVAL
		_shoot()

func _shoot() -> void:
	var aim := Vector3(_player.global_position.x - global_position.x, 0.0, _player.global_position.z - global_position.z)
	if aim.length() < 0.05:
		return
	aim = aim.normalized()
	for angle in [-SPREAD, 0.0, SPREAD]:
		var dir: Vector3 = aim.rotated(Vector3.UP, angle)
		var shot: Area3D = SHOT.instantiate() as Area3D
		get_parent().add_child(shot)
		shot.global_position = global_position + Vector3(0.0, 0.9, 0.0) + dir * 0.7
		shot.set("direction", dir)
		shot.set("speed", BULLET_SPEED)
		shot.set("damage", BULLET_DAMAGE)

func make_elite() -> void:
	elite = true
	health = 5.0
	if _sprite != null:
		_sprite.scale = Vector3(1.2, 1.2, 1.2)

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
