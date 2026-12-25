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
const GLOW := Color(1.0, 0.55, 0.16)
const MUZZLE_HEIGHT: float = 0.85
const MUZZLE_REACH: float = 0.46
const BEAM_LIGHTS: int = 4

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
var _pull: GPUParticles3D
var _charge_light: OmniLight3D
var _beam_spot: SpotLight3D
var _beam_lights: Array[OmniLight3D] = []
var _pulling: bool = false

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
	_build_fx()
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
		_show_beam_light()
		_try_beam_hit()
		if _beam_left <= 0.0:
			_beam.visible = false
			_hide_fx()
			_fire_timer = FIRE_INTERVAL
		velocity = Vector3.ZERO
		move_and_slide()
		_face_move(Vector3.ZERO)
		return
	if _charge_left > 0.0:
		_charge_left -= delta
		_lock_aim()
		_show_beam(0.04)
		_show_charge()
		if _charge_left <= 0.0:
			_beam_left = BEAM_TIME
			_hit_player = false
			_stop_pull()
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
		_show_charge()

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

func _build_fx() -> void:
	_pull = GPUParticles3D.new()
	_pull.name = "ChargePull"
	_pull.amount = 52
	_pull.lifetime = 0.42
	_pull.preprocess = 0.28
	_pull.explosiveness = 0.0
	_pull.local_coords = true
	_pull.emitting = false
	_pull.visibility_aabb = AABB(Vector3(-2.2, -1.6, -2.2), Vector3(4.4, 3.2, 4.4))
	_pull.process_material = _pull_process()
	_pull.draw_pass_1 = _pull_mesh()
	add_child(_pull)
	_charge_light = OmniLight3D.new()
	_charge_light.name = "ChargeLight"
	_charge_light.light_color = GLOW
	_charge_light.light_energy = 0.0
	_charge_light.omni_range = 2.6
	_charge_light.shadow_enabled = false
	_charge_light.visible = false
	add_child(_charge_light)
	_beam_spot = SpotLight3D.new()
	_beam_spot.name = "BeamSpot"
	_beam_spot.light_color = GLOW
	_beam_spot.light_energy = 0.0
	_beam_spot.spot_range = 10.0
	_beam_spot.spot_angle = 32.0
	_beam_spot.shadow_enabled = false
	_beam_spot.visible = false
	add_child(_beam_spot)
	for i in range(BEAM_LIGHTS):
		var lamp := OmniLight3D.new()
		lamp.name = "BeamLight%d" % i
		lamp.light_color = GLOW
		lamp.light_energy = 0.0
		lamp.omni_range = 3.2
		lamp.shadow_enabled = false
		lamp.visible = false
		add_child(lamp)
		_beam_lights.append(lamp)

func _pull_process() -> ParticleProcessMaterial:
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	process.emission_sphere_radius = 1.05
	process.direction = Vector3(0.0, 0.0, -1.0)
	process.spread = 180.0
	process.initial_velocity_min = 0.01
	process.initial_velocity_max = 0.04
	process.radial_velocity_min = -3.1
	process.radial_velocity_max = -1.8
	process.gravity = Vector3.ZERO
	process.damping_min = 0.05
	process.damping_max = 0.2
	process.scale_min = 0.9
	process.scale_max = 1.35
	process.color = GLOW
	var fade := Curve.new()
	fade.add_point(Vector2(0.0, 1.0))
	fade.add_point(Vector2(0.72, 0.7))
	fade.add_point(Vector2(1.0, 0.05))
	var fade_tex := CurveTexture.new()
	fade_tex.curve = fade
	process.scale_curve = fade_tex
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.7, 1.0])
	ramp.colors = PackedColorArray([
		Color(1.0, 0.72, 0.28, 0.85),
		Color(1.0, 0.5, 0.12, 1.0),
		Color(1.0, 0.38, 0.08, 0.0),
	])
	var ramp_tex := GradientTexture1D.new()
	ramp_tex.gradient = ramp
	process.color_ramp = ramp_tex
	return process

func _pull_mesh() -> SphereMesh:
	var mesh := SphereMesh.new()
	mesh.radius = 0.045
	mesh.height = 0.09
	mesh.radial_segments = 8
	mesh.rings = 4
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = GLOW
	mat.emission_enabled = true
	mat.emission = GLOW
	mat.emission_energy_multiplier = 5.5
	mat.vertex_color_use_as_albedo = true
	mat.disable_receive_shadows = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.material = mat
	return mesh

func _aim_dir() -> Vector3:
	var aim := _aim
	aim.y = 0.0
	if aim.length() < 0.05:
		aim = Vector3(_face.x, 0.0, _face.y)
	if aim.length() < 0.05:
		return Vector3.FORWARD
	return aim.normalized()

func _muzzle() -> Vector3:
	return global_position + Vector3(0.0, MUZZLE_HEIGHT, 0.0) + _aim_dir() * MUZZLE_REACH

func _show_charge() -> void:
	var muzzle: Vector3 = _muzzle()
	_pull.global_position = muzzle
	var ahead: Vector3 = muzzle + _aim_dir()
	if muzzle.distance_to(ahead) > 0.01:
		_pull.look_at(ahead, Vector3.UP)
	if not _pulling:
		_pulling = true
		_pull.emitting = true
		_pull.restart()
	var spent: float = 1.0 - clampf(_charge_left / TELEGRAPH, 0.0, 1.0)
	_charge_light.visible = true
	_charge_light.global_position = muzzle
	_charge_light.light_energy = lerpf(0.45, 1.15, spent)
	_charge_light.omni_range = lerpf(2.1, 2.8, spent)

func _stop_pull() -> void:
	_pulling = false
	if _pull != null:
		_pull.emitting = false
	if _charge_light != null:
		_charge_light.visible = false
		_charge_light.light_energy = 0.0

func _show_beam_light() -> void:
	var aim: Vector3 = _aim_dir()
	var origin: Vector3 = global_position + Vector3(0.0, MUZZLE_HEIGHT, 0.0)
	_beam_spot.visible = true
	_beam_spot.light_energy = 2.4
	_beam_spot.global_position = origin + aim * 0.2
	var target: Vector3 = origin + aim * 6.0
	if _beam_spot.global_position.distance_to(target) > 0.01:
		_beam_spot.look_at(target, Vector3.UP)
	for i in range(_beam_lights.size()):
		var lamp: OmniLight3D = _beam_lights[i]
		var along: float = BEAM_RANGE * (float(i) + 0.5) / float(BEAM_LIGHTS)
		lamp.visible = true
		lamp.light_energy = 1.35
		lamp.global_position = origin + aim * along + Vector3(0.0, -0.15, 0.0)

func _hide_fx() -> void:
	_stop_pull()
	if _beam_spot != null:
		_beam_spot.visible = false
		_beam_spot.light_energy = 0.0
	for lamp in _beam_lights:
		lamp.visible = false
		lamp.light_energy = 0.0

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
		_hide_fx()
		died.emit()
		await get_tree().create_timer(0.4).timeout
		queue_free()
