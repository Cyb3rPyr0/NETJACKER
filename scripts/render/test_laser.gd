extends CharacterBody3D
## Stands off and fires a laser beam. A beam costs a full heart.

signal died

const Scale := preload("res://scripts/render/world_scale.gd")
const Sfx := preload("res://scripts/render/test_sfx.gd")
const ART: String = "res://assets/sprites/laser/"
const SECTORS: Array[String] = ["e", "se", "s", "sw", "w", "nw", "n", "ne"]
const MAX_HEALTH: float = 3.0
const MOVE_SPEED: float = 55.0
const FIRE_INTERVAL: float = 2.8
const TELEGRAPH: float = 0.55
const BEAM_TIME: float = 0.28
const BEAM_RANGE: float = 9.0
const BEAM_DAMAGE: int = 2
const KEEP: float = 6.0

var health: float = MAX_HEALTH
var elite: bool = false
var _player: Node3D
var _dead: bool = false
var _fire_timer: float = 1.2
var _charge_left: float = 0.0
var _beam_left: float = 0.0
var _aim: Vector3 = Vector3.FORWARD
var _sprite: Sprite3D
var _metal: StandardMaterial3D
var _glow: Sprite3D
var _face: Vector2 = Vector2(0.0, 1.0)
var _shown: String = ""
var _beam: MeshInstance3D
var _hit_player: bool = false

func _ready() -> void:
	add_to_group("enemy")
	_sprite = $Body
	_paint_body()
	_show_facing()
	_beam = MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.08, 0.08, 1.0)
	_beam.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.55, 0.15, 1)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.45, 0.1, 1)
	mat.emission_energy_multiplier = 3.0
	_beam.material_override = mat
	_beam.visible = false
	add_child(_beam)
	_player = get_tree().get_first_node_in_group("player") as Node3D
	_fire_timer = randf_range(0.8, FIRE_INTERVAL)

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

func _face_move(move: Vector3) -> void:
	if move.length() > 0.05:
		_face = Vector2(move.x, move.z).normalized()
	elif _aim.length() > 0.05:
		_face = Vector2(_aim.x, _aim.z).normalized()
	_show_facing()

func _physics_process(delta: float) -> void:
	if _dead:
		return
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Node3D
	if _beam_left > 0.0:
		_beam_left -= delta
		_show_beam(0.12)
		_try_beam_hit()
		if _beam_left <= 0.0:
			_beam.visible = false
			_fire_timer = FIRE_INTERVAL
		velocity = Vector3.ZERO
		move_and_slide()
		_face_move(Vector3.ZERO)
		return
	if _charge_left > 0.0:
		_charge_left -= delta
		_lock_aim()
		_show_beam(0.04)
		if _charge_left <= 0.0:
			_beam_left = BEAM_TIME
			_hit_player = false
			Sfx.play(self, Sfx.SHOT, "LaserSfx")
		velocity = Vector3.ZERO
		move_and_slide()
		_face_move(Vector3.ZERO)
		return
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
	_face_move(move)
	_fire_timer -= delta
	if _fire_timer <= 0.0 and _player != null:
		_charge_left = TELEGRAPH
		_lock_aim()

func _lock_aim() -> void:
	if _player == null:
		return
	var aim := Vector3(_player.global_position.x - global_position.x, 0.0, _player.global_position.z - global_position.z)
	if aim.length() >= 0.05:
		_aim = aim.normalized()

func _show_beam(width: float) -> void:
	var length: float = BEAM_RANGE
	_beam.visible = true
	_beam.scale = Vector3(width / 0.08, width / 0.08, length)
	var origin: Vector3 = global_position + Vector3(0.0, 0.85, 0.0)
	_beam.global_position = origin + _aim * (length * 0.5)
	_beam.look_at(origin + _aim * length, Vector3.UP)

func _try_beam_hit() -> void:
	if _hit_player or _player == null or not is_instance_valid(_player):
		return
	var origin: Vector3 = global_position + Vector3(0.0, 0.85, 0.0)
	var point: Vector3 = _player.global_position + Vector3(0.0, 0.6, 0.0)
	var along: float = (point - origin).dot(_aim)
	if along < 0.2 or along > BEAM_RANGE:
		return
	var closest: Vector3 = origin + _aim * along
	if closest.distance_to(point) > 0.38:
		return
	_hit_player = true
	if _player.has_method("take_damage"):
		_player.call("take_damage", BEAM_DAMAGE, Vector2(_aim.x, _aim.z))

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
		if _beam != null:
			_beam.visible = false
		died.emit()
		await get_tree().create_timer(0.4).timeout
		queue_free()
