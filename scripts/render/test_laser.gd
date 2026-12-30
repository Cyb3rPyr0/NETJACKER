extends CharacterBody3D
## Stands off and fires a laser beam. A beam costs a full heart.

signal died

const Scale := preload("res://scripts/render/world_scale.gd")
const Rig := preload("res://scripts/render/test_enemy_model.gd")
const Fx := preload("res://scripts/render/foes/foe_fx.gd")
const Sfx := preload("res://scripts/render/test_sfx.gd")
const ART: String = "res://assets/sprites/laser/"
const SECTORS: Array[String] = ["e", "se", "s", "sw", "w", "nw", "n", "ne"]
const MAX_HEALTH: float = 3.0
const MOVE_SPEED: float = 55.0
const FIRE_INTERVAL: float = 2.8
const TELEGRAPH: float = 0.85
## The aim stops following for this last part of the lock-on, so the shot can be dodged.
const HOLD: float = 0.3
const BEAM_TIME: float = 0.32
## Only how far the beam is drawn when there is no room outline.
const OPEN_REACH: float = 80.0
## Height at which the beam looks for props in its way.
const BLOCK_HEIGHT: float = 0.3
const BEAM_DAMAGE: int = 2
const KEEP: float = 6.0
const GLOW := Color(1.0, 0.55, 0.16)
const MUZZLE_HEIGHT: float = 0.85
const MUZZLE_REACH: float = 0.46
const BEAM_COUNT: int = 9
const BEAM_WIDTH: float = 1.8
const AIM_WIDTH: float = 0.4
const SIGHT_GLOW := Color(1.0, 0.22, 0.1)
const HIT_RADIUS: float = 0.38
const BEAM_LIGHTS: int = 3

var health: float = MAX_HEALTH
var elite: bool = false
var _player: Node3D
var _dead: bool = false
var _fire_timer: float = 1.2
var _charge_left: float = 0.0
var _beam_left: float = 0.0
var _aim: Vector3 = Vector3.FORWARD
var _sprite: Sprite3D
var _rig: Rig
var _metal: StandardMaterial3D
var _glow: Sprite3D
var _face: Vector2 = Vector2(0.0, 1.0)
var _shown: String = ""
var _sight: MeshInstance3D
var _beam: MeshInstance3D
var _dot: MeshInstance3D
var _root: MeshInstance3D
var _tip: MeshInstance3D
var _length: float = 9.0
var _hit_player: bool = false
var _pull: GPUParticles3D
var _charge_light: OmniLight3D
var _beam_spot: SpotLight3D
var _beam_lights: Array[OmniLight3D] = []
var _pulling: bool = false
var _barrel_pixels: Dictionary = {}

func _ready() -> void:
	add_to_group("enemy")
	_sprite = $Body
	_rig = Rig.make("laser") as Rig
	if _rig != null:
		_sprite.visible = false
		add_child(_rig)
	else:
		_paint_body()
		_show_facing()
	_build_beams()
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

func _process(_delta: float) -> void:
	if _rig == null or _dead:
		return
	_rig.face = _face
	_rig.speed = velocity.length()
	_rig.charge = 1.0 - clampf(_charge_left / TELEGRAPH, 0.0, 1.0) if _charge_left > 0.0 else 0.0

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
	if _rig != null and _player != null and is_instance_valid(_player) and _charge_left <= 0.0 and _beam_left <= 0.0:
		# The model keeps its barrels on the player while it backs off.
		var to := _player.global_position - global_position
		if Vector2(to.x, to.z).length() > 0.05:
			_face = Vector2(to.x, to.z).normalized()
	elif move.length() > 0.05:
		_face = Vector2(move.x, move.z).normalized()
	elif _aim.length() > 0.05:
		_face = Vector2(_aim.x, _aim.z).normalized()
	_show_facing()

## Share of its pace the player's weapons leave it. Zero holds it still.
var drag := 1.0

func _physics_process(delta: float) -> void:
	if _dead:
		return
	if drag < 1.0 and preload("res://scripts/render/weapons/foe_status.gd").skips(self, "_knock", delta):
		return
	if _knock != Vector3.ZERO:
		move_and_collide(_knock * delta)
		_knock = _knock.move_toward(Vector3.ZERO, 20.0 * delta)
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Node3D
	if _beam_left > 0.0:
		_beam_left -= delta
		_show_beam()
		_show_beam_light()
		_try_beam_hit()
		if _beam_left <= 0.0:
			_hide_beams()
			_hide_fx()
			_fire_timer = FIRE_INTERVAL
		velocity = Vector3.ZERO
		move_and_slide()
		_face_move(Vector3.ZERO)
		return
	if _charge_left > 0.0:
		_charge_left -= delta
		if _charge_left > HOLD:
			_lock_aim()
		_show_sight()
		_show_charge()
		if _charge_left <= 0.0:
			_beam_left = BEAM_TIME
			_hit_player = false
			_stop_pull()
			_fire()
			Sfx.cue(get_parent(), "beam", -9.0, 1.1, 0.05, 0.1)
			if _rig != null:
				_rig.kick()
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
		Sfx.cue(get_parent(), "foe-wind", -11.0, 0.9, 0.05, 0.3)
		Sfx.cue(get_parent(), "lock-on", -13.0, 1.0, 0.05, 0.3)
		_lock_aim()
		if _rig != null:
			_rig.face = Vector2(_aim.x, _aim.z)
			_rig.snap()
		_show_charge()
		_show_sight()

func _lock_aim() -> void:
	if _player == null:
		return
	var aim := Vector3(_player.global_position.x - global_position.x, 0.0, _player.global_position.z - global_position.z)
	if aim.length() >= 0.05:
		_aim = aim.normalized()

func _build_beams() -> void:
	_sight = Fx.beam(self, Fx.AIM, SIGHT_GLOW, AIM_WIDTH, 1.0)
	_beam = Fx.beam(self, Fx.LASER, GLOW, BEAM_WIDTH, 1.0)
	_dot = Fx.glow(self, Fx.ORB, SIGHT_GLOW, 0.6)
	_root = Fx.glow(self, Fx.FLARE, GLOW, 2.2)
	_tip = Fx.glow(self, Fx.FLARE, GLOW, 2.0)
	for n in [_sight, _beam, _dot, _root, _tip]:
		n.top_level = true
	_hide_beams()

## How far the beam runs before a prop or wall stops it. It has no range of its own.
func _reach(from: Vector3, aim: Vector3) -> float:
	var best := OPEN_REACH
	var a := Vector2(from.x, from.z)
	var d := Vector2(aim.x, aim.z)
	var o = get_parent().get("_debris_outline") if get_parent() != null else null
	if o != null and (o as PackedVector2Array).size() >= 3:
		var outline: PackedVector2Array = o
		for i in outline.size():
			var hit = Geometry2D.segment_intersects_segment(a, a + d * OPEN_REACH, outline[i], outline[(i + 1) % outline.size()])
			if hit != null:
				best = minf(best, a.distance_to(hit))
	# Cast from the body, low enough to meet short props, in case the muzzle pokes into one.
	var start := Vector3(global_position.x, BLOCK_HEIGHT, global_position.z)
	var ahead := (from - global_position).dot(aim)
	var q := PhysicsRayQueryParameters3D.create(start, start + aim * (ahead + best), 1, Fx._bodies(self))
	var block := get_world_3d().direct_space_state.intersect_ray(q)
	if not block.is_empty():
		best = minf(best, ((block.position as Vector3) - from).dot(aim))
	return maxf(best, 0.1)

func _show_sight() -> void:
	var aim := _aim_dir()
	var from := _muzzle()
	var spent: float = 1.0 - clampf(_charge_left / TELEGRAPH, 0.0, 1.0)
	var locked := _charge_left <= HOLD
	var far := _reach(from, aim)
	var to := from + aim * far
	if not locked and _player != null:
		to = from + aim * clampf((_player.global_position - from).dot(aim), minf(0.5, far), far)
	var flick := 1.5 if locked and fmod(_charge_left, 0.1) < 0.05 else 1.0
	Fx.lay(_sight, from, to, AIM_WIDTH * (0.7 + 0.5 * spent) * flick)
	_dot.visible = true
	_dot.global_position = to
	_dot.scale = Vector3.ONE * (0.5 + 0.4 * spent) * flick
	_root.visible = true
	_root.global_position = from
	_root.scale = Vector3.ONE * (0.4 + 1.0 * spent)

func _show_beam() -> void:
	var aim := _aim_dir()
	var from := _muzzle()
	# Measured again each frame, in case a prop in the way breaks.
	_length = _reach(from, aim)
	var to := from + aim * _length
	var age := BEAM_TIME - _beam_left
	var out := clampf(_beam_left / 0.12, 0.0, 1.0)
	_sight.visible = false
	_dot.visible = false
	Fx.lay(_beam, from, to, BEAM_WIDTH)
	(_beam.material_override as ShaderMaterial).set_shader_parameter("power", out * (1.0 + 0.6 * maxf(0.0, 1.0 - age / 0.12)))
	_root.visible = true
	_root.global_position = from
	_root.scale = Vector3.ONE * 2.4 * maxf(out, 0.05)
	_tip.visible = true
	_tip.global_position = to
	_tip.scale = Vector3.ONE * 2.2 * maxf(out, 0.05)
	if randf() < 0.4:
		Fx.spray(get_parent(), to, GLOW, 2, 8.0, -aim)

func _fire() -> void:
	var aim := _aim_dir()
	var from := _muzzle()
	Fx.flash(get_parent(), from, GLOW, 3.0, 0.2)
	Fx.spray(get_parent(), from, GLOW, 8, 9.0, aim)
	_show_beam()

func _hide_beams() -> void:
	for n in [_sight, _beam, _dot, _root, _tip]:
		if n != null:
			n.visible = false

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
	preload("res://scripts/render/env/env_lamp_map.gd").live(_charge_light)
	_beam_spot = SpotLight3D.new()
	_beam_spot.name = "BeamSpot"
	_beam_spot.light_color = GLOW
	_beam_spot.light_energy = 0.0
	_beam_spot.spot_range = 11.0
	_beam_spot.spot_angle = 22.0
	_beam_spot.shadow_enabled = false
	_beam_spot.visible = false
	add_child(_beam_spot)
	preload("res://scripts/render/env/env_lamp_map.gd").live(_beam_spot)
	for i in range(BEAM_LIGHTS):
		var lamp := OmniLight3D.new()
		lamp.name = "BeamLight%d" % i
		lamp.light_color = GLOW
		lamp.light_energy = 0.0
		lamp.omni_range = 3.5
		lamp.shadow_enabled = false
		lamp.visible = false
		add_child(lamp)
		preload("res://scripts/render/env/env_lamp_map.gd").live(lamp)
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
	var barrels: Array[Vector3] = _barrels()
	if barrels.is_empty():
		return global_position + Vector3(0.0, MUZZLE_HEIGHT, 0.0) + _aim_dir() * MUZZLE_REACH
	var center := Vector3.ZERO
	for barrel in barrels:
		center += barrel
	return center / float(barrels.size())

func _barrels() -> Array[Vector3]:
	if _rig != null:
		_rig.face = Vector2(_aim_dir().x, _aim_dir().z)
		return _rig.barrels()
	var points: Array[Vector3] = []
	var pixels: Array[Vector2] = _glow_pixels()
	if pixels.size() == BEAM_COUNT:
		for pixel in pixels:
			points.append(_pixel_world(pixel))
		return points
	return _fallback_barrels()

func _glow_pixels() -> Array[Vector2]:
	var empty: Array[Vector2] = []
	if _glow == null or _glow.texture == null:
		return empty
	var key: String = _glow.texture.resource_path
	if _barrel_pixels.has(key):
		return _barrel_pixels[key]
	var image: Image = _glow.texture.get_image()
	if image == null:
		return empty
	var found: Array[Vector2] = _find_glows(image)
	_barrel_pixels[key] = found
	return found

func _find_glows(image: Image) -> Array[Vector2]:
	var width: int = image.get_width()
	var height: int = image.get_height()
	var seen := PackedByteArray()
	seen.resize(width * height)
	var blobs: Array[Vector2] = []
	for y in range(height):
		for x in range(width):
			var index: int = y * width + x
			if seen[index] == 1:
				continue
			var color: Color = image.get_pixel(x, y)
			if color.a < 0.16 or color.r < 0.31:
				continue
			var stack: Array[Vector2i] = [Vector2i(x, y)]
			seen[index] = 1
			var sum := Vector2.ZERO
			var count: int = 0
			while not stack.is_empty():
				var cell: Vector2i = stack.pop_back()
				sum += Vector2(cell)
				count += 1
				for step in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var next: Vector2i = cell + step
					if next.x < 0 or next.y < 0 or next.x >= width or next.y >= height:
						continue
					var next_index: int = next.y * width + next.x
					if seen[next_index] == 1:
						continue
					var next_color: Color = image.get_pixel(next.x, next.y)
					if next_color.a < 0.16 or next_color.r < 0.31:
						continue
					seen[next_index] = 1
					stack.append(next)
			if count >= 4:
				blobs.append(sum / float(count))
	blobs.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.y < b.y or (is_equal_approx(a.y, b.y) and a.x < b.x))
	return blobs

func _pixel_world(pixel: Vector2) -> Vector3:
	var texture: Texture2D = _glow.texture
	var size: Vector2 = texture.get_size()
	var local_x: float = (pixel.x - size.x * 0.5) * _sprite.pixel_size * _sprite.scale.x
	var local_y: float = (size.y * 0.5 - pixel.y) * _sprite.pixel_size * _sprite.scale.y
	if _glow.flip_h:
		local_x = -local_x
	var right := Vector3.RIGHT
	var up := Vector3.UP
	var cam := get_viewport().get_camera_3d()
	if cam != null:
		right = cam.global_transform.basis.x
		up = cam.global_transform.basis.y
	return _sprite.global_position + right * local_x + up * local_y

func _fallback_barrels() -> Array[Vector3]:
	var points: Array[Vector3] = []
	var aim: Vector3 = _aim_dir()
	var right: Vector3 = aim.cross(Vector3.UP)
	if right.length() < 0.05:
		right = Vector3.RIGHT
	else:
		right = right.normalized()
	var center: Vector3 = global_position + Vector3(0.0, MUZZLE_HEIGHT, 0.0) + aim * MUZZLE_REACH
	for row in range(-1, 2):
		for col in range(-1, 2):
			points.append(center + right * float(col) * 0.22 + Vector3.UP * float(row) * 0.22)
	return points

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
	var origin: Vector3 = _muzzle()
	_beam_spot.visible = true
	_beam_spot.light_energy = 1.7
	_beam_spot.global_position = origin + aim * 0.15
	var target: Vector3 = origin + aim * _length
	if _beam_spot.global_position.distance_to(target) > 0.01:
		_beam_spot.look_at(target, Vector3.UP)
	for i in range(_beam_lights.size()):
		var lamp: OmniLight3D = _beam_lights[i]
		var along: float = minf(_length, 18.0) * (float(i) + 0.5) / float(BEAM_LIGHTS)
		lamp.visible = true
		lamp.light_energy = 0.38
		lamp.global_position = origin + aim * along + Vector3(0.0, -0.45, 0.0)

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
	var aim: Vector3 = _aim_dir()
	var point: Vector3 = _player.global_position + Vector3(0.0, 0.6, 0.0)
	var hit: bool = false
	# A prop stops the beam before it reaches the player.
	if (_player.global_position - _muzzle()).dot(aim) - 0.2 > _length:
		return
	var bulk: float = float(_player.get("bulk")) if _player.get("bulk") != null else 0.0
	# The model's barrels sit higher, so hits are judged from the same grid the sprite used.
	for origin in (_fallback_barrels() if _rig != null else _barrels()):
		var along: float = (point - origin).dot(aim)
		if along < 0.2:
			continue
		var closest: Vector3 = origin + aim * along
		if closest.distance_to(point) <= HIT_RADIUS + bulk:
			hit = true
			break
	if not hit:
		return
	_hit_player = true
	if _player.has_method("take_damage"):
		_player.call("take_damage", _player.call("foe_hit", BEAM_DAMAGE), Vector2(_aim.x, _aim.z))

func make_elite() -> void:
	elite = true
	health = 5.0
	if _sprite != null:
		_sprite.scale = Vector3(1.2, 1.2, 1.2)
	if _rig != null:
		_rig.scale = Vector3.ONE * 1.2

var _knock := Vector3.ZERO

func give() -> float:
	return 0.5

func touch_reach() -> float:
	return 1.3

## Pushes it away without hurting it.
func knock(dir: Vector2, push: float) -> void:
	if not _dead:
		_knock = Vector3(dir.x, 0.0, dir.y).normalized() * Scale.metres(push) * 0.7

func take_damage(amount: float, dir: Vector2 = Vector2.ZERO, knockback: float = 0.0) -> void:
	if _dead or amount <= 0.0:
		return
	health -= amount
	Sfx.cue(get_parent(), "foe-hit", -7.0, 1.0, 0.07, 0.05)
	if _rig != null:
		_rig.hit()
	if dir != Vector2.ZERO and knockback > 0.0:
		global_position += Vector3(dir.x, 0.0, dir.y).normalized() * 0.12
	if health <= 0.0:
		_dead = true
		health = 0.0
		_hide_beams()
		_hide_fx()
		if _rig != null:
			_rig.die()
		died.emit()
		await get_tree().create_timer(0.4).timeout
		queue_free()
