extends CharacterBody3D
## 3D stand-in for the floor 1 boss. Same fight as BossEnemy: keep distance,
## telegraph a fan of shots, and from half health also charge.

signal died
signal health_changed(health: float, max_health: float)

const Scale := preload("res://scripts/render/world_scale.gd")
const SHOT: PackedScene = preload("res://scenes/render/test_enemy_shot.tscn")
const BODY: Texture2D = preload("res://assets/sprites/boss.png")
const BODY_N: String = "res://assets/sprites/boss_n.png"
const BODY_E: String = "res://assets/sprites/boss_e.png"
const MAX_HEALTH: float = 16.0
const MOVE_SPEED: float = 72.0
const PHASE2_SPEED: float = 98.0
const PREFERRED_DISTANCE: float = 240.0
const FIRE_INTERVAL: float = 2.1
const PHASE2_FIRE_INTERVAL: float = 1.45
const SHOT_WINDUP: float = 0.7
const BULLET_SPEED: float = 250.0
const PHASE2_BULLET_SPEED: float = 290.0
const CHARGE_INTERVAL: float = 3.4
const CHARGE_WINDUP: float = 0.8
const CHARGE_SPEED: float = 440.0
const CHARGE_TIME: float = 0.48
const RECOVER_TIME: float = 0.85
const CHARGE_DAMAGE: int = 2
const SHOT_DAMAGE: float = 2.0
const PHASE2_RATIO: float = 0.5
const KNOCKBACK_DECAY: float = 900.0
const KNOCKBACK_SCALE: float = 0.12
const CONTACT_REACH: float = 1.45
const SPRITE_Y: float = 0.92

enum State { APPROACH, SHOT_WINDUP, CHARGE_WINDUP, CHARGE, RECOVER, DEAD }

var health: float = MAX_HEALTH
var _state: State = State.APPROACH
var _timer: float = 0.0
var _fire_cd: float = 1.3
var _charge_cd: float = 2.6
var _aim: Vector3 = Vector3.LEFT
var _phase2: bool = false
var _hit_wall: bool = false
var _bob_time: float = 0.0
var _player: Node3D
var _sprite: Sprite3D
var _metal: StandardMaterial3D
var _glow: Sprite3D
var _knockback: Vector3 = Vector3.ZERO
var _flash_left: float = 0.0
var _warn: MeshInstance3D
var _warn_mat: StandardMaterial3D

func _ready() -> void:
	add_to_group("enemy")
	add_to_group("boss")
	_sprite = $Body
	_sprite.texture = BODY
	_sprite.shaded = true
	_sprite.layers = 2
	_metal = StandardMaterial3D.new()
	_metal.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	_metal.alpha_scissor_threshold = 0.5
	_metal.metallic = 0.93
	_metal.roughness = 0.7
	_metal.metallic_specular = 0.22
	_metal.albedo_texture = BODY
	_metal.normal_enabled = true
	_metal.emission_enabled = false
	_metal.cull_mode = BaseMaterial3D.CULL_DISABLED
	_metal.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	if ResourceLoader.exists(BODY_N):
		_metal.normal_texture = load(BODY_N)
	_sprite.material_override = _metal
	if ResourceLoader.exists(BODY_E):
		_glow = Sprite3D.new()
		_glow.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		_glow.shaded = false
		_glow.pixel_size = _sprite.pixel_size
		_glow.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		_glow.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		_glow.layers = 2
		_glow.texture = load(BODY_E)
		_sprite.add_child(_glow)
	_build_warning()
	_bob_time = randf() * TAU
	_paint(Color.WHITE)
	health_changed.emit(health, MAX_HEALTH)

func _build_warning() -> void:
	_warn_mat = StandardMaterial3D.new()
	_warn_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_warn_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_warn_mat.albedo_color = Color(1.0, 0.2, 0.25, 0.4)
	_warn_mat.emission_enabled = true
	_warn_mat.emission = Color(1.0, 0.2, 0.25)
	_warn_mat.emission_energy_multiplier = 2.0
	_warn_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_warn = MeshInstance3D.new()
	var strip := PlaneMesh.new()
	strip.size = Vector2(0.18, 1.0)
	_warn.mesh = strip
	_warn.material_override = _warn_mat
	_warn.visible = false
	add_child(_warn)

func _process(_delta: float) -> void:
	_face_camera()

func _physics_process(delta: float) -> void:
	if _state == State.DEAD:
		return
	if _player == null:
		_player = get_parent().get_node_or_null("Player") as Node3D
	if _flash_left > 0.0:
		_flash_left -= delta
		if _flash_left <= 0.0 and _state != State.SHOT_WINDUP and _state != State.CHARGE_WINDUP:
			_paint(_base_tint())
	_timer -= delta
	_fire_cd -= delta
	_charge_cd -= delta
	_bob_time += delta * 2.4
	var move := Vector3.ZERO
	match _state:
		State.APPROACH:
			move = _approach()
		State.SHOT_WINDUP:
			_update_shot_windup()
			if _timer <= 0.0:
				_fire_fan()
				_enter(State.RECOVER, RECOVER_TIME * 0.45)
		State.CHARGE_WINDUP:
			_update_charge_windup()
			if _timer <= 0.0:
				_enter(State.CHARGE, CHARGE_TIME)
		State.CHARGE:
			if _hit_wall or _timer <= 0.0:
				_enter(State.RECOVER, RECOVER_TIME)
			else:
				move = _aim * Scale.metres(CHARGE_SPEED)
		State.RECOVER:
			_reset_pose()
			if _timer <= 0.0:
				_enter(State.APPROACH, 0.0)
	_knockback = _knockback.move_toward(Vector3.ZERO, Scale.metres(KNOCKBACK_DECAY) * delta)
	velocity = move + _knockback
	velocity.y = 0.0
	move_and_slide()
	global_position.y = 0.0
	_hit_wall = _state == State.CHARGE and _hit_wall_now()
	_touch_player()

func take_damage(amount: float, dir: Vector2 = Vector2.ZERO, knockback: float = 0.0) -> void:
	if _state == State.DEAD or amount <= 0.0:
		return
	health -= amount
	health_changed.emit(maxf(health, 0.0), MAX_HEALTH)
	_flash_left = 0.12
	_paint(Color(2.2, 2.2, 2.2))
	if dir != Vector2.ZERO and knockback > 0.0:
		_knockback = Vector3(dir.x, 0.0, dir.y).normalized() * Scale.metres(knockback) * KNOCKBACK_SCALE
	if health <= 0.0:
		_die()
		return
	if not _phase2 and health <= MAX_HEALTH * PHASE2_RATIO:
		_enter_phase2()

func _approach() -> Vector3:
	if _player == null:
		_reset_pose()
		return Vector3.ZERO
	_face_player()
	_reset_pose()
	if _sprite != null:
		_sprite.position.y = SPRITE_Y + sin(_bob_time) * Scale.metres(2.5)
	var to_player := Vector3(_player.global_position.x - global_position.x, 0.0, _player.global_position.z - global_position.z)
	var dist: float = to_player.length()
	if _phase2 and _charge_cd <= 0.0 and dist < Scale.metres(460.0):
		_begin_charge()
		return Vector3.ZERO
	if _fire_cd <= 0.0:
		_begin_shot()
		return Vector3.ZERO
	var dir: Vector3 = to_player / maxf(dist, 0.001)
	if dist < 0.05:
		dir = Vector3(_aim.x, 0.0, _aim.z)
		if dir.length() < 0.05:
			dir = Vector3.RIGHT
		else:
			dir = dir.normalized()
	var speed: float = PHASE2_SPEED if _phase2 else MOVE_SPEED
	var prefer: float = Scale.metres(PREFERRED_DISTANCE)
	if dist > prefer + Scale.metres(20.0):
		return dir * Scale.metres(speed)
	if dist < prefer - Scale.metres(40.0):
		return -dir * Scale.metres(speed) * 0.7
	return Vector3(-dir.z, 0.0, dir.x) * Scale.metres(speed) * 0.45

func _begin_shot() -> void:
	_aim_at_player()
	_enter(State.SHOT_WINDUP, SHOT_WINDUP)

func _begin_charge() -> void:
	_aim_at_player()
	_charge_cd = CHARGE_INTERVAL
	_enter(State.CHARGE_WINDUP, CHARGE_WINDUP)

func _update_shot_windup() -> void:
	var t: float = 1.0 - clampf(_timer / SHOT_WINDUP, 0.0, 1.0)
	if t < 0.5:
		_aim_at_player()
		_face_player()
	if _sprite != null:
		_sprite.scale = Vector3.ONE * (1.0 + 0.08 * t)
	_paint(Color.WHITE.lerp(Color(1.8, 0.55, 0.45), t))
	_show_aim_line(Scale.metres(210.0 + 40.0 * t), t)

func _update_charge_windup() -> void:
	var t: float = 1.0 - clampf(_timer / CHARGE_WINDUP, 0.0, 1.0)
	if t < 0.5:
		_aim_at_player()
	_face_dir(_aim)
	if _sprite != null:
		var shake := Vector3(randf_range(-0.04, 0.04), randf_range(-0.04, 0.04), randf_range(-0.04, 0.04)) * (0.4 + t)
		_sprite.position = Vector3(shake.x, SPRITE_Y + shake.y, shake.z)
		_sprite.scale = Vector3(1.0 + 0.1 * t, 1.0 - 0.08 * t, 1.0)
	_paint(Color.WHITE.lerp(Color(2.2, 0.45, 0.4), t))
	_show_aim_line(Scale.metres(CHARGE_SPEED * CHARGE_TIME), t)

func _fire_fan() -> void:
	var count: int = 5 if _phase2 else 3
	var spread: float = deg_to_rad(12.0 if _phase2 else 14.0)
	var speed: float = PHASE2_BULLET_SPEED if _phase2 else BULLET_SPEED
	var start: float = -spread * float(count - 1) * 0.5
	var parent: Node = get_parent()
	if parent == null:
		return
	for i: int in count:
		var dir: Vector3 = _aim.rotated(Vector3.UP, start + spread * float(i))
		var bullet: Area3D = SHOT.instantiate() as Area3D
		parent.add_child(bullet)
		bullet.global_position = global_position + Vector3(0.0, SPRITE_Y, 0.0) + dir * Scale.metres(52.0)
		bullet.set("direction", dir)
		bullet.set("speed", speed)
		bullet.set("damage", SHOT_DAMAGE)
	_fire_cd = PHASE2_FIRE_INTERVAL if _phase2 else FIRE_INTERVAL

func _enter_phase2() -> void:
	_phase2 = true
	_fire_cd = minf(_fire_cd, 0.4)
	_charge_cd = 0.6
	_paint(_base_tint())

func _enter(new_state: State, duration: float) -> void:
	_state = new_state
	_timer = duration
	_hit_wall = false
	if new_state != State.CHARGE:
		if _sprite != null:
			_sprite.position = Vector3(0.0, SPRITE_Y, 0.0)
			_sprite.scale = Vector3.ONE
	if new_state != State.SHOT_WINDUP and new_state != State.CHARGE_WINDUP:
		_hide_aim_line()
		if _flash_left <= 0.0:
			_paint(_base_tint())

func _reset_pose() -> void:
	_hide_aim_line()
	if _sprite == null:
		return
	_sprite.position = Vector3(0.0, SPRITE_Y, 0.0)
	_sprite.scale = Vector3.ONE

func _touch_player() -> void:
	if _state != State.CHARGE:
		return
	if _player == null or not _player.has_method("take_damage"):
		return
	var away := _player.global_position - global_position
	away.y = 0.0
	if away.length() > CONTACT_REACH:
		return
	_player.take_damage(CHARGE_DAMAGE, Vector2(away.x, away.z))
	_enter(State.RECOVER, RECOVER_TIME)

func _die() -> void:
	_state = State.DEAD
	health = 0.0
	velocity = Vector3.ZERO
	_hide_aim_line()
	_paint(Color(0.3, 0.3, 0.3))
	if _glow != null:
		_glow.visible = false
	died.emit()
	await get_tree().create_timer(0.8).timeout
	queue_free()

func _aim_at_player() -> void:
	if _player == null:
		return
	var to_player := Vector3(_player.global_position.x - global_position.x, 0.0, _player.global_position.z - global_position.z)
	if to_player.length() < 0.05:
		return
	_aim = to_player.normalized()
	_face_dir(_aim)

func _face_player() -> void:
	if _player == null:
		return
	var to_player := Vector3(_player.global_position.x - global_position.x, 0.0, _player.global_position.z - global_position.z)
	_face_dir(to_player)

func _face_dir(direction: Vector3) -> void:
	if _sprite == null:
		return
	# Art faces right, so flip when the player is on the left.
	_sprite.flip_h = direction.x < 0.0
	if _glow != null:
		_glow.flip_h = _sprite.flip_h

func _show_aim_line(length: float, t: float) -> void:
	if _warn == null:
		return
	_warn.visible = true
	_warn.scale = Vector3(1.0, 1.0, maxf(length, 0.2))
	_warn.rotation = Vector3(0.0, atan2(_aim.x, _aim.z), 0.0)
	_warn.position = _aim * (length * 0.5) + Vector3(0.0, 0.04, 0.0)
	_warn_mat.albedo_color = Color(1.0, 0.2, 0.25, 0.28 + 0.55 * t)

func _hide_aim_line() -> void:
	if _warn != null:
		_warn.visible = false

func _hit_wall_now() -> bool:
	for i in range(get_slide_collision_count()):
		var col := get_slide_collision(i)
		if absf(col.get_normal().y) < 0.55:
			return true
	return false

func _base_tint() -> Color:
	return Color(1.25, 0.75, 0.72, 1.0) if _phase2 else Color.WHITE

func _paint(color: Color) -> void:
	if _sprite != null:
		_sprite.modulate = Color.WHITE
	if _metal != null:
		_metal.albedo_color = color

func _face_camera() -> void:
	if _sprite == null:
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var facing := cam.global_transform.basis.orthonormalized()
	_sprite.global_transform = Transform3D(facing.scaled(_sprite.scale), _sprite.global_position)
