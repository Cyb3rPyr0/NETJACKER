extends CharacterBody3D
## One test-room spider. Walks, charges, jumps, and dies. No other enemies.

signal died

const Scale := preload("res://scripts/render/world_scale.gd")
const Sfx := preload("res://scripts/render/test_sfx.gd")
const PLAYER_REACH: float = 1.25
const REACH := {
	"s": 1.05,
	"se": 1.15,
	"e": 1.28,
	"ne": 1.06,
	"n": 1.08,
}
const WALK_SPEED: float = 60.0
const CHARGE_TIME: float = 0.55
const JUMP_SPEED: float = 460.0
const JUMP_TIME: float = 0.32
const RECOVER_TIME: float = 0.5
const MAX_HEALTH: float = 2.0
const KNOCKBACK_DECAY: float = 900.0
const HIT_DAMAGE: int = 1

enum State { WALK, CHARGE, JUMP, RECOVER, DEAD }

var health: float = MAX_HEALTH
var elite: bool = false
var hit_damage: int = HIT_DAMAGE
var _state: State = State.WALK
var _timer: float = 0.0
var _jump_dir: Vector3 = Vector3.RIGHT
var _player: Node3D
var _sprite: Sprite3D
var _metal: StandardMaterial3D
var _glow: Sprite3D
var _eye_light: SpotLight3D
var _leg_lights: Array[OmniLight3D] = []
var _draw_facing: String = "s"
var _flip: bool = false
var _face: Vector2 = Vector2(0.0, 1.0)
var _knockback: Vector3 = Vector3.ZERO
var _flash_left: float = 0.0
var _hit_player: bool = false
var _warn: MeshInstance3D
var _warn_mat: StandardMaterial3D
var _mark: MeshInstance3D
var _mark_mat: StandardMaterial3D
var _brightness: float = 0.82
var _look: Label
var _tint: Color = Color.WHITE

const SPIDER: String = "res://assets/sprites/spider/"
const SECTORS: Array[String] = ["e", "se", "s", "sw", "w", "nw", "n", "ne"]

func _ready() -> void:
	add_to_group("enemy")
	_sprite = $Body
	_metal = StandardMaterial3D.new()
	_metal.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	_metal.alpha_scissor_threshold = 0.5
	_metal.metallic = 0.93
	_metal.roughness = 0.7
	_metal.metallic_specular = 0.22
	_metal.normal_enabled = true
	_metal.emission_enabled = false
	_metal.cull_mode = BaseMaterial3D.CULL_DISABLED
	_metal.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_sprite.material_override = _metal
	_sprite.layers = 2
	_glow = Sprite3D.new()
	_glow.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	_glow.shaded = false
	_glow.pixel_size = _sprite.pixel_size
	_glow.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	_glow.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_glow.modulate = Color(1.15, 1.05, 0.95)
	_glow.layers = 2
	_sprite.add_child(_glow)
	_build_lights()
	_build_warning()
	_build_look_readout()
	_show_facing()
	_paint(Color.WHITE)

func _build_warning() -> void:
	_warn_mat = _glow_mat(Color(1.0, 0.45, 0.12, 0.0))
	_mark_mat = _glow_mat(Color(1.0, 0.55, 0.15, 0.0))
	_warn = MeshInstance3D.new()
	var strip := PlaneMesh.new()
	strip.size = Vector2(0.22, 1.0)
	_warn.mesh = strip
	_warn.material_override = _warn_mat
	_warn.visible = false
	add_child(_warn)
	_mark = MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 0.42
	disc.bottom_radius = 0.42
	disc.height = 0.02
	disc.radial_segments = 24
	_mark.mesh = disc
	_mark.material_override = _mark_mat
	_mark.visible = false
	add_child(_mark)

func _glow_mat(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = Color(color.r, color.g, color.b)
	mat.emission_energy_multiplier = 2.4
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return mat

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
	_draw_facing = facing
	_flip = flip
	if _metal != null:
		_metal.albedo_texture = _sprite.texture
		_metal.normal_texture = load(SPIDER + "walk_" + facing + "_n.png")
	if _glow != null:
		_glow.texture = load(SPIDER + "walk_" + facing + "_e.png")
		_glow.flip_h = flip

func _build_look_readout() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	_look = Label.new()
	_look.position = Vector2(526, 694)
	_look.add_theme_font_size_override("font_size", 14)
	_look.add_theme_color_override("font_color", Color(0.75, 0.78, 0.72))
	layer.add_child(_look)
	_refresh_look()

func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed:
		return
	var key := event as InputEventKey
	match key.physical_keycode:
		KEY_BRACKETLEFT:
			_brightness = clampf(_brightness - 0.04, 0.35, 1.4)
		KEY_BRACKETRIGHT:
			_brightness = clampf(_brightness + 0.04, 0.35, 1.4)
		KEY_SEMICOLON:
			_metal.metallic = clampf(_metal.metallic - 0.05, 0.0, 1.0)
		KEY_APOSTROPHE:
			_metal.metallic = clampf(_metal.metallic + 0.05, 0.0, 1.0)
		KEY_0:
			_brightness = 0.82
			_metal.metallic = 0.93
		_:
			return
	_paint(_tint)
	_refresh_look()
	get_viewport().set_input_as_handled()

func _refresh_look() -> void:
	if _look == null or _metal == null:
		return
	_look.text = "bright %.2f  metal %.2f    [ ] brightness    ; ' metal    0 reset" % [_brightness, _metal.metallic]

func _paint(color: Color) -> void:
	_tint = color
	if _sprite != null:
		_sprite.modulate = Color.WHITE
	if _metal != null:
		_metal.albedo_color = color * Color(_brightness, _brightness, minf(_brightness + 0.02, 1.4))

func _aim(dir: Vector3) -> void:
	var flat := Vector2(dir.x, dir.z)
	if flat.length() > 0.05:
		_face = flat.normalized()
	_show_facing()

func _process(_delta: float) -> void:
	_face_camera()
	_place_lights()

const GLOW := Color(1.0, 0.55, 0.16)
const EYES := {
	"s": Vector2(130, 74),
	"se": Vector2(156, 71),
	"e": Vector2(192, 67),
	"ne": Vector2(184, 80),
}
const LEGS := {
	"s": [Vector2(63, 126), Vector2(203, 88), Vector2(17, 67), Vector2(59, 163)],
	"se": [Vector2(130, 126), Vector2(20, 80), Vector2(131, 161), Vector2(226, 83)],
	"e": [Vector2(24, 99), Vector2(212, 117), Vector2(65, 100), Vector2(7, 140)],
	"ne": [Vector2(104, 124), Vector2(16, 91), Vector2(199, 86), Vector2(6, 127)],
	"n": [Vector2(181, 124), Vector2(45, 124), Vector2(18, 64), Vector2(208, 63)],
}

func _build_lights() -> void:
	_eye_light = SpotLight3D.new()
	_eye_light.light_color = GLOW
	_eye_light.light_energy = 1.6
	_eye_light.spot_range = 3.4
	_eye_light.spot_angle = 38.0
	_eye_light.shadow_enabled = false
	_eye_light.light_cull_mask = 1
	add_child(_eye_light)
	for i in range(4):
		var leg := OmniLight3D.new()
		leg.light_color = GLOW
		leg.light_energy = 0.35
		leg.omni_range = 0.42
		leg.light_cull_mask = 1
		leg.shadow_enabled = false
		add_child(leg)
		_leg_lights.append(leg)

func _pixel_world(pixel: Vector2) -> Vector3:
	var tex: Vector2 = _sprite.texture.get_size()
	var local := Vector3((pixel.x - tex.x * 0.5) * _sprite.pixel_size, (tex.y * 0.5 - pixel.y) * _sprite.pixel_size, 0.03)
	if _flip:
		local.x = -local.x
	return _sprite.global_transform * local

func _place_lights() -> void:
	if _sprite == null or _eye_light == null or _state == State.DEAD:
		return
	var eye_pixel: Vector2 = EYES.get(_draw_facing, Vector2(_sprite.texture.get_width() * 0.5, 72.0))
	var eye_at: Vector3 = _pixel_world(eye_pixel)
	if _draw_facing == "n":
		eye_at += Vector3(_face.x, 0.0, _face.y) * 0.22
	_eye_light.global_position = eye_at
	var aim := eye_at + Vector3(_face.x, -0.28, _face.y)
	if eye_at.distance_to(aim) > 0.01:
		_eye_light.look_at(aim, Vector3.UP)
	var legs: Array = LEGS.get(_draw_facing, [])
	for i in range(_leg_lights.size()):
		if i >= legs.size():
			_leg_lights[i].visible = false
			continue
		_leg_lights[i].visible = true
		_leg_lights[i].global_position = _pixel_world(legs[i]) + Vector3(0, 0.02, 0)

func _set_lights(on: bool) -> void:
	if _eye_light != null:
		_eye_light.visible = on
	for leg in _leg_lights:
		leg.visible = on

func _face_camera() -> void:
	if _sprite == null:
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var facing := cam.global_transform.basis.orthonormalized()
	_sprite.global_transform = Transform3D(facing.scaled(_sprite.scale), _sprite.global_position)

func _physics_process(delta: float) -> void:
	if _state == State.DEAD:
		return
	if _player == null:
		_player = get_parent().get_node_or_null("Player") as Node3D
	if _flash_left > 0.0:
		_flash_left -= delta
		if _sprite != null and _state != State.DEAD:
			_paint(Color(2.2, 2.2, 2.2) if _flash_left > 0.0 else Color.WHITE)
	_timer -= delta
	var move := Vector3.ZERO
	match _state:
		State.WALK:
			move = _walk()
		State.CHARGE:
			_update_charge()
			if _timer <= 0.0:
				_start_jump()
		State.JUMP:
			move = _jump_dir * Scale.metres(JUMP_SPEED)
			_update_jump_pose()
			if _timer <= 0.0:
				_begin_recover()
		State.RECOVER:
			if _timer <= 0.0:
				_state = State.WALK
				_reset_pose()
	_knockback = _knockback.move_toward(Vector3.ZERO, Scale.metres(KNOCKBACK_DECAY) * delta)
	velocity = move + _knockback
	move_and_slide()
	_touch_player()

func _contact_reach() -> float:
	var reach: float = float(REACH.get(_draw_facing, 1.1))
	if _sprite != null:
		reach *= maxf(_sprite.scale.x, _sprite.scale.y)
	return reach + PLAYER_REACH

func _touch_player() -> void:
	if _player == null or not _player.has_method("take_damage"):
		return
	var away := _player.global_position - global_position
	away.y = 0.0
	if away.length() > _contact_reach():
		return
	_player.take_damage(hit_damage, Vector2(away.x, away.z))
	if _state == State.JUMP:
		_hit_player = true

func make_elite() -> void:
	elite = true
	health = 5.0
	hit_damage = 2
	if _sprite != null:
		_sprite.scale = Vector3(1.22, 1.22, 1.22)
	_paint(Color(1.35, 0.85, 0.55))


func make_miniboss() -> void:
	elite = true
	health = 8.0
	hit_damage = 2
	if _sprite != null:
		_sprite.scale = Vector3(1.4, 1.4, 1.4)
	_paint(Color(1.45, 0.55, 0.4))


func take_damage(amount: float, dir: Vector2 = Vector2.ZERO, knockback: float = 0.0) -> void:
	if _state == State.DEAD or amount <= 0.0:
		return
	health -= amount
	Sfx.play(self, Sfx.HIT, "HitSfx")
	_flash_left = 0.12
	if _sprite != null:
		_paint(Color(2.2, 2.2, 2.2))
	if dir != Vector2.ZERO and knockback > 0.0:
		_knockback = Vector3(dir.x, 0.0, dir.y).normalized() * Scale.metres(knockback)
	if health <= 0.0:
		_die()

func _walk() -> Vector3:
	if _in_jump_range():
		_begin_charge()
		return Vector3.ZERO
	var drift: Vector3 = Vector3(sin(Time.get_ticks_msec() * 0.001), 0.0, cos(Time.get_ticks_msec() * 0.0013))
	var move: Vector3 = drift.normalized() * Scale.metres(WALK_SPEED)
	_aim(move)
	return move

func _jump_reach() -> float:
	return Scale.metres(JUMP_SPEED * JUMP_TIME) + _contact_reach()

func _in_jump_range() -> bool:
	if _player == null:
		return false
	var flat := Vector2(_player.global_position.x - global_position.x, _player.global_position.z - global_position.z)
	return flat.length() <= _jump_reach()

func _begin_charge() -> void:
	_state = State.CHARGE
	_timer = CHARGE_TIME
	_face_player()
	_set_warning(true)

func _face_player() -> void:
	if _player == null:
		return
	_jump_dir = _player.global_position - global_position
	_jump_dir.y = 0.0
	if _jump_dir.length() < 0.01:
		_jump_dir = Vector3.RIGHT
	_jump_dir = _jump_dir.normalized()
	_aim(_jump_dir)

func _update_charge() -> void:
	var t: float = 1.0 - clampf(_timer / CHARGE_TIME, 0.0, 1.0)
	if t < 0.5:
		_face_player()
	if _sprite != null:
		var crouch: float = 1.0 - 0.18 * t
		_sprite.scale = Vector3(1.0 + 0.12 * t, crouch, 1.0)
		_paint(Color.WHITE.lerp(Color(1.7, 0.75, 0.35), t))
	_place_warning(t)

func _place_warning(t: float) -> void:
	var reach: float = Scale.metres(JUMP_SPEED * JUMP_TIME) * (0.35 + 0.65 * t)
	var yaw: float = atan2(_jump_dir.x, _jump_dir.z)
	_warn.visible = true
	_warn.scale = Vector3(1.0, 1.0, reach)
	_warn.rotation = Vector3(0.0, yaw, 0.0)
	_warn.position = _jump_dir * (reach * 0.5) + Vector3(0.0, 0.04, 0.0)
	var pulse: float = 0.35 + 0.5 * t + 0.15 * sin(Time.get_ticks_msec() * 0.02)
	_warn_mat.albedo_color = Color(1.0, 0.42, 0.1, pulse)
	_warn_mat.emission_energy_multiplier = 1.6 + 2.2 * t
	_mark.visible = true
	_mark.position = _jump_dir * reach + Vector3(0.0, 0.03, 0.0)
	var grow: float = 0.7 + 0.45 * t
	_mark.scale = Vector3(grow, 1.0, grow)
	_mark_mat.albedo_color = Color(1.0, 0.55, 0.16, 0.25 + 0.55 * t)

func _set_warning(on: bool) -> void:
	if _warn != null:
		_warn.visible = on
	if _mark != null:
		_mark.visible = on

func _start_jump() -> void:
	_state = State.JUMP
	_timer = JUMP_TIME
	_hit_player = false
	_set_warning(false)
	_aim(_jump_dir)

func _update_jump_pose() -> void:
	if _sprite == null:
		return
	var t: float = 1.0 - clampf(_timer / JUMP_TIME, 0.0, 1.0)
	var hop: float = sin(t * PI)
	_sprite.position.y = 0.7 + 0.35 * hop
	_sprite.scale = Vector3(1.0 + 0.08 * hop, 1.0 - 0.05 * hop, 1.0)
	_paint(Color.WHITE)

func _begin_recover() -> void:
	_state = State.RECOVER
	_timer = RECOVER_TIME
	_reset_pose()

func _reset_pose() -> void:
	_set_warning(false)
	if _sprite == null:
		return
	_sprite.position.y = 0.7
	_sprite.scale = Vector3.ONE
	if _flash_left <= 0.0:
		_paint(Color.WHITE)
	_show_facing()

func _die() -> void:
	_state = State.DEAD
	velocity = Vector3.ZERO
	_set_warning(false)
	_show_facing()
	if _sprite != null:
		_paint(Color(0.3, 0.3, 0.3, 1))
		if _glow != null:
			_glow.visible = false
	_set_lights(false)
	died.emit()
	await get_tree().create_timer(0.8).timeout
	queue_free()
