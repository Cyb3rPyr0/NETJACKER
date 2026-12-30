extends CharacterBody3D
## One test-room spider. Walks, charges, jumps, and dies. No other enemies.

signal died

const Scale := preload("res://scripts/render/world_scale.gd")
const Rig := preload("res://scripts/render/test_enemy_model.gd")
const Sfx := preload("res://scripts/render/test_sfx.gd")
## Added to the body's reach for contact. Kept short enough for every blade to hit first.
const PLAYER_REACH: float = 0.2
## Blades and blasts reach the spider this much sooner, for its wide legs.
const BULK: float = 0.4
const REACH := {
	"s": 1.05,
	"se": 1.15,
	"e": 1.28,
	"ne": 1.06,
	"n": 1.08,
}
const WALK_SPEED: float = 60.0
const CHARGE_TIME: float = 0.55
const JUMP_SPEED: float = 580.0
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
var _body: Node3D
var _rig: Rig
var _size := 1.0
var _parts: Array[MeshInstance3D] = []
## Laid over the model to flash or colour it. Its own paint is never changed.
var _tint: StandardMaterial3D
var _eye_light: SpotLight3D
var _leg_lights: Array[OmniLight3D] = []
var _draw_facing: String = "s"
var _face: Vector2 = Vector2(0.0, 1.0)
var _knockback: Vector3 = Vector3.ZERO
var _flash_left: float = 0.0
var _hit_player: bool = false
var _warn: MeshInstance3D
var _warn_mat: StandardMaterial3D
var _mark: MeshInstance3D
var _mark_mat: StandardMaterial3D
var _core_light: OmniLight3D
## Wandering: the heading wanted, how fast it goes now, and the time left in this walk or pause.
var _heading := Vector3.ZERO
var _pace := 0.0
var _roam_left := 0.0
var _resting := false
const DRAW_LAYER: int = 2
## The sides mirror each other, so west shares the reach of east.
const SECTORS: Array[String] = ["e", "se", "s", "se", "e", "ne", "n", "ne"]
const TURN_SPEED: float = 16.0

func _ready() -> void:
	add_to_group("enemy")
	set_meta("reach", BULK)
	_body = $Body
	_rig = Rig.make("spider") as Rig
	if _rig != null:
		var old: Node = $Body/Model
		_body.remove_child(old)
		old.queue_free()
		_build_core_light()
		_build_warning()
		_body.add_child(_rig)
		_face = Vector2.from_angle(randf() * TAU)
		_heading = Vector3(_face.x, 0.0, _face.y)
		_roam_left = randf_range(1.0, 2.5)
		_show_facing()
		_body.rotation.y = _yaw()
		return
	_tint = StandardMaterial3D.new()
	_tint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_tint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for part in _body.find_children("*", "MeshInstance3D", true, false):
		part.layers = DRAW_LAYER
		_parts.append(part)
	_build_lights()
	_build_warning()
	_show_facing()
	_body.rotation.y = _yaw()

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
	_draw_facing = SECTORS[posmod(roundi(_face.angle() / (PI / 4.0)), 8)]

## The model is built facing south.
func _yaw() -> float:
	return atan2(_face.x, _face.y)

func _paint(color: Color, strength: float = 0.0) -> void:
	if _rig != null:
		return
	_tint.albedo_color = Color(color, strength)
	for part in _parts:
		part.material_overlay = _tint if strength > 0.0 else null

func _aim(dir: Vector3) -> void:
	var flat := Vector2(dir.x, dir.z)
	if flat.length() > 0.05:
		_face = flat.normalized()
	_show_facing()

func _process(delta: float) -> void:
	if _state != State.DEAD:
		if _rig == null:
			_body.rotation.y = lerp_angle(_body.rotation.y, _yaw(), minf(1.0, TURN_SPEED * delta))
			return
		# Turns on its feet while wandering and snaps round to pounce.
		var rate := 3.2 if _state == State.WALK else 14.0
		var gap := angle_difference(_body.rotation.y, _yaw())
		_body.rotation.y += clampf(gap * minf(1.0, delta * (5.0 if _state == State.WALK else 16.0)), -rate * delta, rate * delta)
		_rig.speed = velocity.length() if _state == State.WALK else 0.0
		_rig.charge = 1.0 - clampf(_timer / CHARGE_TIME, 0.0, 1.0) if _state == State.CHARGE else 0.0
		_rig.air = 1.0 - clampf(_timer / JUMP_TIME, 0.0, 1.0) if _state == State.JUMP else -1.0
		_rig.leap = sin(_rig.air * PI) if _state == State.JUMP else 0.0
		_rig.hover = _body.position.y
		var flicker := 0.08 * sin(Time.get_ticks_msec() * 0.0032 + _rig._time)
		_core_light.light_energy = 1.1 + flicker + 1.8 * maxf(_rig.charge, _rig.leap * 0.6)

const GLOW := Color(1.0, 0.55, 0.16)
const FLASH: float = 0.6
const HIT := Color(1.0, 1.0, 1.0)
const CHARGED := Color(1.0, 0.42, 0.1)
const BURNT := Color(0.01, 0.01, 0.015)
## The optic and the lamps on the four feet, on the model.
const EYE := Vector3(0.0, 0.72, 0.60)
const FEET: Array[Vector3] = [Vector3(-1.02, 0.21, 0.72), Vector3(1.02, 0.21, 0.72), Vector3(-1.03, 0.18, -0.60), Vector3(1.03, 0.18, -0.60)]

func _build_lights() -> void:
	_eye_light = SpotLight3D.new()
	_eye_light.light_color = GLOW
	_eye_light.light_energy = 1.6
	_eye_light.spot_range = 3.4
	_eye_light.spot_angle = 38.0
	_eye_light.shadow_enabled = false
	_eye_light.light_cull_mask = 1
	_eye_light.position = EYE
	_eye_light.rotation = Vector3(-0.27, PI, 0.0)
	_body.add_child(_eye_light)
	preload("res://scripts/render/env/env_lamp_map.gd").live(_eye_light)
	for foot in FEET.slice(0, 0):
		var leg := OmniLight3D.new()
		leg.light_color = GLOW
		leg.light_energy = 0.35
		leg.omni_range = 0.42
		leg.light_cull_mask = 1
		leg.shadow_enabled = false
		leg.position = foot
		_body.add_child(leg)
		_leg_lights.append(leg)

## One warm light from the furnace. The rest of the glow is painted by the rig.
func _build_core_light() -> void:
	_core_light = OmniLight3D.new()
	_core_light.light_color = _rig.light
	_core_light.light_energy = 1.1
	_core_light.omni_range = 3.6
	_core_light.omni_attenuation = 1.4
	_core_light.light_cull_mask = 1
	_core_light.shadow_enabled = false
	_core_light.position = Vector3(0.0, 1.5, 0.5)
	_body.add_child(_core_light)
	preload("res://scripts/render/env/env_lamp_map.gd").live(_core_light)
	_leg_lights.append(_core_light)

func _set_lights(on: bool) -> void:
	if _eye_light != null:
		_eye_light.visible = on
	for leg in _leg_lights:
		leg.visible = on

## Share of its pace the player's weapons leave it. Zero holds it still.
var drag := 1.0

func _physics_process(delta: float) -> void:
	if _state == State.DEAD:
		return
	if drag < 1.0 and preload("res://scripts/render/weapons/foe_status.gd").skips(self, "_knockback", delta):
		return
	if _player == null:
		_player = get_parent().get_node_or_null("Player") as Node3D
	if _flash_left > 0.0:
		_flash_left -= delta
		_paint(HIT, FLASH if _flash_left > 0.0 else 0.0)
	_timer -= delta
	var move := Vector3.ZERO
	match _state:
		State.WALK:
			move = _walk(delta)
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
	reach *= maxf(_body.scale.x, _body.scale.y)
	return reach + PLAYER_REACH + (float(_player.get("bulk")) if _player != null and _player.get("bulk") != null else 0.0)

func give() -> float:
	return 1.0

func touch_reach() -> float:
	return _contact_reach()

## Pushes the spider away without hurting it. Knocks it out of a jump.
func knock(dir: Vector2, push: float) -> void:
	if _state == State.DEAD:
		return
	if _state == State.JUMP:
		_begin_recover()
	_knockback = Vector3(dir.x, 0.0, dir.y).normalized() * Scale.metres(push)

func _touch_player() -> void:
	if _player == null or not _player.has_method("take_damage"):
		return
	var away := _player.global_position - global_position
	away.y = 0.0
	if away.length() > _contact_reach():
		return
	_player.take_damage(_player.call("foe_hit", hit_damage), Vector2(away.x, away.z))
	if _state == State.JUMP:
		_hit_player = true

func make_elite() -> void:
	elite = true
	health = 5.0
	hit_damage = 2
	_body.scale = Vector3.ONE * 1.22
	_size = 1.22
	set_meta("reach", BULK + 1.1 * 0.22)
	_paint(Color(1.0, 0.6, 0.25), 0.14)


func make_miniboss() -> void:
	elite = true
	health = 8.0
	hit_damage = 2
	_body.scale = Vector3.ONE * 1.4
	_size = 1.4
	set_meta("reach", BULK + 1.1 * 0.4)
	_paint(Color(1.0, 0.25, 0.15), 0.16)


func take_damage(amount: float, dir: Vector2 = Vector2.ZERO, knockback: float = 0.0) -> void:
	if _state == State.DEAD or amount <= 0.0:
		return
	health -= amount
	Sfx.cue(get_parent(), "foe-hit", -7.0, 1.0, 0.07, 0.05)
	_flash_left = 0.12
	_paint(HIT, FLASH)
	if _rig != null:
		_rig.hit()
	if dir != Vector2.ZERO and knockback > 0.0:
		_knockback = Vector3(dir.x, 0.0, dir.y).normalized() * Scale.metres(knockback)
	if health <= 0.0:
		_die()

func _walk(delta: float) -> Vector3:
	if _in_jump_range():
		_begin_charge()
		return Vector3.ZERO
	if _rig != null:
		return _roam(delta)
	var drift: Vector3 = Vector3(sin(Time.get_ticks_msec() * 0.001), 0.0, cos(Time.get_ticks_msec() * 0.0013))
	var move: Vector3 = drift.normalized() * Scale.metres(WALK_SPEED)
	_aim(move)
	return move

## Each spider picks its own way, eases in and out of a walk, pauses now and then and turns from walls.
func _roam(delta: float) -> Vector3:
	_roam_left -= delta
	if _roam_left <= 0.0:
		if not _resting and randf() < 0.35:
			_resting = true
			_roam_left = randf_range(0.4, 0.9)
		else:
			_resting = false
			_roam_left = randf_range(1.4, 2.8)
			_heading = _open_way(_heading.rotated(Vector3.UP, randf_range(-1.4, 1.4)))
	elif not _resting and _blocked(_heading):
		_heading = _open_way(_heading.rotated(Vector3.UP, PI * 0.75 * (1.0 if randf() < 0.5 else -1.0)))
	_aim(_heading)
	var ahead := Vector3(sin(_body.rotation.y), 0.0, cos(_body.rotation.y))
	# Slows to turn on the spot.
	var want := 0.0 if _resting else clampf(ahead.dot(_heading), 0.0, 1.0)
	_pace = move_toward(_pace, want, delta * 3.0)
	return ahead * Scale.metres(WALK_SPEED) * 1.15 * _pace

func _blocked(way: Vector3) -> bool:
	return test_move(global_transform, way * 0.9)

func _open_way(way: Vector3) -> Vector3:
	var side := 1.0 if randf() < 0.5 else -1.0
	for i in 8:
		var turn: float = side * ceilf(i / 2.0) * PI / 4.0 * (1.0 if i % 2 == 1 else -1.0)
		var other := way.rotated(Vector3.UP, turn)
		if not _blocked(other):
			return other
	return way

func _jump_reach() -> float:
	return Scale.metres(JUMP_SPEED * JUMP_TIME) + _contact_reach()

func _in_jump_range() -> bool:
	if _player == null:
		return false
	var flat := Vector2(_player.global_position.x - global_position.x, _player.global_position.z - global_position.z)
	return flat.length() <= _jump_reach()

func _begin_charge() -> void:
	_state = State.CHARGE
	_pace = 0.0
	_timer = CHARGE_TIME
	Sfx.cue(get_parent(), "spider-wind", -11.0, 1.0, 0.07, 0.3)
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
	if _rig == null:
		_body.scale = Vector3(1.0 + 0.12 * t, 1.0 - 0.18 * t, 1.0)
	_paint(CHARGED, 0.4 * t)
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
	Sfx.cue(get_parent(), "spider-jump", -9.0, 1.0, 0.07, 0.15)
	_hit_player = false
	_set_warning(false)
	_aim(_jump_dir)

func _update_jump_pose() -> void:
	var t: float = 1.0 - clampf(_timer / JUMP_TIME, 0.0, 1.0)
	var hop: float = sin(t * PI)
	_body.position.y = (0.55 if _rig != null else 0.35) * hop
	if _rig == null:
		_body.scale = Vector3(1.0 + 0.08 * hop, 1.0 - 0.05 * hop, 1.0)
	_paint(HIT)

func _begin_recover() -> void:
	_state = State.RECOVER
	Sfx.cue(get_parent(), "slam-light", -13.0, 1.3, 0.07, 0.15)
	_timer = RECOVER_TIME
	_heading = _jump_dir
	_resting = false
	_roam_left = 0.0
	_reset_pose()

func _reset_pose() -> void:
	_set_warning(false)
	_body.position.y = 0.0
	_body.scale = Vector3.ONE * (_size if _rig != null else 1.0)
	if _flash_left <= 0.0:
		_paint(HIT)
	_show_facing()

func _die() -> void:
	_state = State.DEAD
	if _rig != null:
		_body.position.y = 0.0
	velocity = Vector3.ZERO
	_set_warning(false)
	_show_facing()
	_paint(BURNT, 0.72)
	_set_lights(false)
	if _rig != null:
		_rig.die()
	died.emit()
	await get_tree().create_timer(0.8).timeout
	queue_free()
