extends CharacterBody3D
## One test-room drone. Hovers, strafes, and fires after a short charge.

signal died

const Scale := preload("res://scripts/render/world_scale.gd")
const Rig := preload("res://scripts/render/test_enemy_model.gd")
const Sfx := preload("res://scripts/render/test_sfx.gd")
const SHOT: PackedScene = preload("res://scenes/render/test_enemy_shot.tscn")
const DRONE: String = "res://assets/sprites/drone/"
const SECTORS: Array[String] = ["e", "se", "s", "sw", "w", "nw", "n", "ne"]
const MAX_HEALTH: float = 2.0
const MOVE_SPEED: float = 110.0
const STRAFE_SPEED: float = 55.0
const MIN_DIST: float = 4.2
const MAX_DIST: float = 5.4
const FIRE_INTERVAL: float = 1.8
const TELEGRAPH: float = 0.4
const BULLET_SPEED: float = 260.0
const BULLET_DAMAGE: float = 1.0
const HOVER: float = 1.15
const KNOCKBACK_DECAY: float = 900.0

var health: float = MAX_HEALTH
var elite: bool = false
var _player: Node3D
var _sprite: Sprite3D
var _rig: Rig
var _metal: StandardMaterial3D
var _glow: Sprite3D
var _eye_light: SpotLight3D
var _lamp_lights: Array[OmniLight3D] = []
var _draw_facing: String = "s"
var _flip: bool = false
var _face: Vector2 = Vector2(0.0, 1.0)
var _knockback: Vector3 = Vector3.ZERO
var _flash_left: float = 0.0
var _fire_timer: float = 0.8
var _charge_left: float = 0.0
var _charging: bool = false
var _strafe_sign: float = 1.0
var _strafe_timer: float = 1.4
var _hover_time: float = 0.0
var _dead: bool = false
var _brightness: float = 0.82

func _ready() -> void:
	add_to_group("enemy")
	add_to_group("flyer")
	_sprite = $Body
	_rig = Rig.make("drone") as Rig
	if _rig != null:
		_sprite.visible = false
		_rig.position.y = HOVER
		add_child(_rig)
		_build_lights()
		_eye_light.light_color = _rig.light
		for lamp in _lamp_lights:
			lamp.light_color = _rig.light
		_fire_timer = randf_range(0.7, FIRE_INTERVAL)
		_hover_time = randf() * TAU
		return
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
	_fire_timer = randf_range(0.7, FIRE_INTERVAL)
	_hover_time = randf() * TAU
	_show_facing()
	_paint(Color.WHITE)

func _process(_delta: float) -> void:
	if _rig != null:
		_rig.face = _face
		_rig.drift = velocity
		_rig.charge = 1.0 - clampf(_charge_left / TELEGRAPH, 0.0, 1.0) if _charging else 0.0
		_rig.position.y = HOVER + sin(_hover_time) * 0.06
		_place_rig_lights()
		return
	_face_camera()
	_place_lights()

## Share of its pace the player's weapons leave it. Zero holds it still.
var drag := 1.0

func _physics_process(delta: float) -> void:
	if _dead:
		return
	if drag < 1.0 and preload("res://scripts/render/weapons/foe_status.gd").skips(self, "_knockback", delta):
		return
	if _player == null:
		_player = get_parent().get_node_or_null("Player") as Node3D
	if _flash_left > 0.0:
		_flash_left -= delta
		_paint(Color(2.2, 2.2, 2.2) if _flash_left > 0.0 else Color.WHITE)
	_hover_time += delta * 3.2
	if _sprite != null:
		_sprite.position.y = HOVER + sin(_hover_time) * 0.06
	var move := Vector3.ZERO
	if _player != null:
		_update_fire(delta)
		move = _steer()
	_knockback = _knockback.move_toward(Vector3.ZERO, Scale.metres(KNOCKBACK_DECAY) * delta)
	velocity = move + _knockback
	velocity.y = 0.0
	move_and_slide()
	global_position.y = 0.0

func _steer() -> Vector3:
	var to_player := Vector3(_player.global_position.x - global_position.x, 0.0, _player.global_position.z - global_position.z)
	var dist: float = to_player.length()
	var dir: Vector3 = to_player / maxf(dist, 0.001)
	_face_dir(dir)
	_strafe_timer -= get_physics_process_delta_time()
	if _strafe_timer <= 0.0:
		_strafe_timer = randf_range(1.2, 2.4)
		_strafe_sign = -_strafe_sign
	var side := Vector3(-dir.z, 0.0, dir.x) * _strafe_sign
	var result: Vector3 = side * Scale.metres(STRAFE_SPEED)
	if dist < MIN_DIST:
		result += -dir * Scale.metres(MOVE_SPEED)
	elif dist > MAX_DIST:
		result += dir * Scale.metres(MOVE_SPEED)
	if _charging:
		result *= 0.3
	return result

func _update_fire(delta: float) -> void:
	if _charging:
		_charge_left -= delta
		var t: float = 1.0 - clampf(_charge_left / TELEGRAPH, 0.0, 1.0)
		_paint(Color.WHITE.lerp(Color(1.7, 0.75, 0.35), t))
		if _sprite != null:
			_sprite.scale = Vector3.ONE * (1.0 + 0.12 * t)
		if _charge_left <= 0.0:
			_charging = false
			_paint(Color.WHITE)
			if _sprite != null:
				_sprite.scale = Vector3.ONE
			_shoot()
			_fire_timer = FIRE_INTERVAL
		return
	_fire_timer -= delta
	if _rig != null and EnvPanels.biome == "station" and _fire_timer <= 0.0 and randf() < 0.5:
		_fire_timer = FIRE_INTERVAL + 1.0
		var way := Vector3(_player.global_position.x - global_position.x, 0, _player.global_position.z - global_position.z).normalized()
		var s := 1.0 if randf() < 0.5 else -1.0
		preload("res://scripts/render/foes/foe_zone.gd").make(get_parent(), global_position, way.rotated(Vector3.UP, -0.7 * s), {"shape": 1, "length": 9.0, "width": 0.5, "warn": 0.7, "live": 1.4, "spin": s, "beam": 1.0, "colour": Color(1, 0.25, 0.2), "follow": self})
		return
	if _fire_timer <= 0.0 and _player != null:
		_charging = true
		_charge_left = TELEGRAPH
		Sfx.cue(get_parent(), "foe-wind", -14.0, 1.25, 0.05, 0.4)

func _shoot() -> void:
	if _player == null:
		return
	var aim := Vector3(_player.global_position.x - global_position.x, 0.0, _player.global_position.z - global_position.z)
	if aim.length() < 0.05:
		return
	aim = aim.normalized()
	var shot: Area3D = SHOT.instantiate() as Area3D
	get_parent().add_child(shot)
	Sfx.cue(get_parent(), "drone-shot", -12.0, 1.0, 0.07, 0.1)
	shot.global_position = global_position + Vector3(0.0, HOVER, 0.0) + aim * 0.7
	shot.set("direction", aim)
	shot.set("speed", BULLET_SPEED)
	shot.set("damage", BULLET_DAMAGE)
	if _rig != null:
		_rig.kick()

func make_elite() -> void:
	elite = true
	health = 4.0
	if _sprite != null:
		_sprite.scale = Vector3(1.2, 1.2, 1.2)
	if _rig != null:
		_rig.scale = Vector3.ONE * 1.2
	_paint(Color(1.3, 0.9, 0.55))


func take_damage(amount: float, dir: Vector2 = Vector2.ZERO, knockback: float = 0.0) -> void:
	if _dead or amount <= 0.0:
		return
	health -= amount
	Sfx.cue(get_parent(), "foe-hit", -7.0, 1.0, 0.07, 0.05)
	_flash_left = 0.12
	_paint(Color(2.2, 2.2, 2.2))
	if _rig != null:
		_rig.hit()
	if dir != Vector2.ZERO and knockback > 0.0:
		_knockback = Vector3(dir.x, 0.0, dir.y).normalized() * Scale.metres(knockback)
	if health <= 0.0:
		_die()

func give() -> float:
	return 1.0

func touch_reach() -> float:
	return 1.0

## Pushes the drone away without hurting it.
func knock(dir: Vector2, push: float) -> void:
	if not _dead:
		_knockback = Vector3(dir.x, 0.0, dir.y).normalized() * Scale.metres(push)

func _die() -> void:
	_dead = true
	health = 0.0
	velocity = Vector3.ZERO
	_paint(Color(0.3, 0.3, 0.3))
	if _glow != null:
		_glow.visible = false
	_set_lights(false)
	if _rig != null:
		_rig.die()
	died.emit()
	await get_tree().create_timer(0.6).timeout
	queue_free()

func _face_dir(dir: Vector3) -> void:
	var flat := Vector2(dir.x, dir.z)
	if flat.length() > 0.05:
		_face = flat.normalized()
	_show_facing()

func _show_facing() -> void:
	if _sprite == null or _rig != null:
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
	_sprite.texture = load(DRONE + facing + ".png")
	_sprite.flip_h = flip
	_draw_facing = facing
	_flip = flip
	if _metal != null:
		_metal.albedo_texture = _sprite.texture
		_metal.normal_texture = load(DRONE + facing + "_n.png")
	if _glow != null:
		_glow.texture = load(DRONE + facing + "_e.png")
		_glow.flip_h = flip

const GLOW := Color(1.0, 0.55, 0.16)
const EYE := {
	"s": Vector2(80, 76),
	"se": Vector2(120, 88),
	"e": Vector2(128, 86),
	"ne": Vector2(124, 72),
	"n": Vector2(135, 84),
}
const LAMPS := {
	"s": [Vector2(17, 88), Vector2(142, 88), Vector2(37, 107), Vector2(123, 105)],
	"se": [Vector2(15, 98), Vector2(76, 135)],
	"e": [Vector2(14, 98), Vector2(79, 133)],
	"ne": [Vector2(14, 113), Vector2(83, 134)],
	"n": [Vector2(17, 84), Vector2(23, 134), Vector2(129, 134)],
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
	preload("res://scripts/render/env/env_lamp_map.gd").live(_eye_light)
	for i in range(0):
		var lamp := OmniLight3D.new()
		lamp.light_color = GLOW
		lamp.light_energy = 0.35
		lamp.omni_range = 0.42
		lamp.shadow_enabled = false
		lamp.light_cull_mask = 1
		add_child(lamp)
		_lamp_lights.append(lamp)

func _pixel_world(pixel: Vector2) -> Vector3:
	var tex: Vector2 = _sprite.texture.get_size()
	var local := Vector3((pixel.x - tex.x * 0.5) * _sprite.pixel_size, (tex.y * 0.5 - pixel.y) * _sprite.pixel_size, 0.03)
	if _flip:
		local.x = -local.x
	return _sprite.global_transform * local

func _place_rig_lights() -> void:
	if _dead:
		return
	var at := _rig.global_transform
	_eye_light.global_position = at * Vector3(0, 0.1, 0.55)
	_eye_light.look_at(at * Vector3(0, -0.2, 1.55), Vector3.UP)
	for i in _lamp_lights.size():
		_lamp_lights[i].visible = i < 2
		_lamp_lights[i].global_position = at * Vector3(0.66 if i == 0 else -0.66, -0.3, 0.0)

func _place_lights() -> void:
	if _sprite == null or _eye_light == null or _dead or _sprite.texture == null:
		return
	var eye_at: Vector3 = _pixel_world(EYE.get(_draw_facing, Vector2(80, 76)))
	_eye_light.global_position = eye_at
	var aim := eye_at + Vector3(_face.x, -0.28, _face.y)
	if eye_at.distance_to(aim) > 0.01:
		_eye_light.look_at(aim, Vector3.UP)
	var lamps: Array = LAMPS.get(_draw_facing, [])
	for i in range(_lamp_lights.size()):
		if i >= lamps.size():
			_lamp_lights[i].visible = false
			continue
		_lamp_lights[i].visible = true
		_lamp_lights[i].global_position = _pixel_world(lamps[i]) + Vector3(0, 0.02, 0)

func _set_lights(on: bool) -> void:
	if _eye_light != null:
		_eye_light.visible = on
	for lamp in _lamp_lights:
		lamp.visible = on

func _face_camera() -> void:
	if _sprite == null:
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var facing := cam.global_transform.basis.orthonormalized()
	_sprite.global_transform = Transform3D(facing.scaled(_sprite.scale), _sprite.global_position)

func _paint(color: Color) -> void:
	if _sprite != null:
		_sprite.modulate = Color.WHITE
	if _metal != null:
		_metal.albedo_color = color * Color(_brightness, _brightness, minf(_brightness + 0.02, 1.4))
