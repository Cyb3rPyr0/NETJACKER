extends Node3D
## 3D player drawing. Turns to face travel and plays idle, run and dash.
## The run rate follows real ground speed so planted feet do not slide.

## Skeleton and clips only. The robot parts are fitted onto it.
const MODEL: PackedScene = preload("res://assets/models/player-rig.scn")
const Hold := preload("res://scripts/render/test_player_hold.gd")
const Trail := preload("res://scripts/render/test_dodge_trail.gd")
const Rig := preload("res://scripts/render/robot/robot_rig.gd")
const Spider := preload("res://scripts/render/robot/spider_legs.gd")
const Cabinet := preload("res://scripts/render/robot/cabinet.gd")

## Ground speed of the run clip at normal rate, in metres per second.
const RUN_CLIP_SPEED: float = 5.897
const RUN_MIN_SPEED: float = 0.35
const TURN_RATE: float = 20.0
const BLEND: float = 0.1
const FALL_TIME: float = 0.45

var _anim: AnimationPlayer
var _yaw: float = 0.0
var _target_yaw: float = 0.0
var _dead: bool = false
var _fall: float = 0.0
var _hold: Hold
var _skeleton: Skeleton3D
var _trail: Trail
## The robot's fitted parts.
var rig: Rig
## Drives the spider legs while they are worn.
var spider: Spider
## Holds the limbs on a vending machine body while one is worn.
var cabinet: Cabinet
## Spinning lamp shown while the siren hat is worn.
var _siren: Node3D
## Energy under the hover legs, and the bob that rides on it.
var _hover: Node3D
var _hover_t := 0.0
var _face_left: float = 0.0
var _face_yaw: float = 0.0

func _ready() -> void:
	var model: Node3D = MODEL.instantiate() as Node3D
	model.scale = Vector3.ONE * 1.15
	add_child(model)
	_anim = model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	_anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_anim.get_animation("idle").loop_mode = Animation.LOOP_LINEAR
	_anim.get_animation("run").loop_mode = Animation.LOOP_LINEAR
	_anim.get_animation("dash").loop_mode = Animation.LOOP_NONE
	_skeleton = model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	rig = Rig.new(_skeleton)
	var parts: Array[MeshInstance3D] = rig.bodies()
	_hold = Hold.new(_skeleton)
	_hold.equip("pistol")
	_trail = Trail.new()
	add_child(_trail)
	_trail.setup(_skeleton, parts)
	reset()

## `travel` is ground velocity in metres per second, x and z.
func animate(delta: float, travel: Vector2, dashing: bool) -> void:
	if _dead:
		_fall = minf(_fall + delta / FALL_TIME, 1.0)
		if spider != null:
			spider.fall(_fall)
			_trail.advance(delta, false, _hold.model())
			return
		rotation = Vector3(-PI * 0.5 * _fall * _fall, _yaw, 0.0)
		position.y = 0.16 * _fall
		# Keep the cabinet pose while the body falls, so limbs stay out of the machine.
		if cabinet != null:
			cabinet.release()
			cabinet.advance(delta, 0.0, false)
			_hold.advance(delta, false)
		_trail.advance(delta, false, _hold.model())
		return
	var speed: float = travel.length()
	if speed > RUN_MIN_SPEED:
		_target_yaw = _yaw_of(travel)
	if _face_left > 0.0:
		_face_left -= delta
		if _face_left > 0.0 and not dashing:
			_target_yaw = _face_yaw
	if spider != null:
		# Six legs take a moment to come round.
		var left := angle_difference(_yaw, _target_yaw)
		var most := (40.0 if dashing else 14.0) * delta
		_yaw = wrapf(_yaw + clampf(left * (1.0 - exp(-(30.0 if dashing else 12.0) * delta)), -most, most), -PI, PI)
	elif dashing:
		_yaw = _target_yaw
	else:
		_yaw = lerp_angle(_yaw, _target_yaw, 1.0 - exp(-TURN_RATE * delta))
	rotation.y = _yaw
	if cabinet != null:
		cabinet.release()
	var legs := rig.fitted("legs") if rig != null else ""
	var planted := legs in ["spider_legs", "tank_treads", "hover_legs"]
	if spider != null:
		_play("idle", 1.0)
		spider.release()
	elif planted:
		_play("idle", 1.0)
	elif not dashing:
		if speed > RUN_MIN_SPEED:
			_play("run", speed / RUN_CLIP_SPEED)
		elif _anim.current_animation != "dash":
			_play("idle", 1.0)
	_hold.release()
	_anim.advance(delta)
	if spider != null:
		spider.advance(delta, dashing)
	if cabinet != null:
		cabinet.advance(delta, 0.0 if spider != null else speed, spider != null)
	_hold.advance(delta, speed > RUN_MIN_SPEED and not dashing and spider == null)
	var rise := rig.lift if rig != null else 0.0
	if legs == "hover_legs":
		_hover_t += delta
		rise += 0.1 + 0.035 * sin(_hover_t * 3.2)
	position.y = rise * 1.15
	_spin_siren(delta)
	_bob_hover()
	_trail.advance(delta, dashing, _hold.model())

## Swaps one robot part. See robot/robot_rig.gd.
func fit_part(slot: String, id: String, side: String = "") -> bool:
	if rig == null or not rig.fit(slot, id, side):
		return false
	var crawls := rig.fitted("legs") == Spider.ID
	if crawls and spider == null:
		spider = Spider.new(_skeleton)
		spider.probe = get_parent() is CharacterBody3D
	elif not crawls and spider != null:
		spider.release()
		spider = null
	var boxed := rig.fitted("chest") == Cabinet.ID
	if boxed and cabinet == null:
		cabinet = Cabinet.new(_skeleton)
		_hold.wide = Cabinet.SHOULDER
		_hold.strut = cabinet.strut
	elif not boxed and cabinet != null:
		cabinet.free_up()
		cabinet = null
		_hold.wide = 0.0
		_hold.strut = null
	_hold.reach = 0.22 if rig.fitted("arms") == "long_arms" else 0.0
	position.y = rig.lift * 1.15
	_trail.rebind(rig.bodies())
	_fit_siren()
	_fit_hover()
	return true

## A red lamp that turns, so the siren reads as a light and not just a hat.
func _fit_siren() -> void:
	var want := rig != null and rig.fitted("hat") == "siren"
	if want and _siren == null:
		_siren = Node3D.new()
		var lamp := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.16, 0.03, 0.04)
		lamp.mesh = box
		var glow := StandardMaterial3D.new()
		glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		glow.albedo_color = Color(1.0, 0.15, 0.12)
		glow.emission_enabled = true
		glow.emission = Color(1.0, 0.12, 0.08)
		glow.emission_energy_multiplier = 2.4
		lamp.material_override = glow
		_siren.add_child(lamp)
		var light := OmniLight3D.new()
		light.light_color = Color(1.0, 0.2, 0.15)
		light.light_energy = 1.6
		light.omni_range = 1.4
		_siren.add_child(light)
		_skeleton.add_child(_siren)
	elif not want and _siren != null:
		_siren.queue_free()
		_siren = null

## Cyan energy under the hover collar, so the body reads as floating.
func _fit_hover() -> void:
	var want := rig != null and rig.fitted("legs") == "hover_legs"
	if want and _hover == null:
		_hover = Node3D.new()
		var glow := StandardMaterial3D.new()
		glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		glow.albedo_color = Color(0.25, 0.9, 1.0, 0.85)
		glow.emission_enabled = true
		glow.emission = Color(0.2, 0.85, 1.0)
		glow.emission_energy_multiplier = 2.2
		glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		for i in 3:
			var ring := MeshInstance3D.new()
			var mesh := CylinderMesh.new()
			mesh.top_radius = 0.16 + i * 0.05
			mesh.bottom_radius = 0.1 + i * 0.04
			mesh.height = 0.03
			ring.mesh = mesh
			ring.material_override = glow
			ring.position = Vector3(0.0, -0.18 - i * 0.07, 0.0)
			_hover.add_child(ring)
		var beam := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.05
		cone.bottom_radius = 0.2
		cone.height = 0.28
		beam.mesh = cone
		beam.material_override = glow
		beam.position = Vector3(0.0, -0.32, 0.0)
		_hover.add_child(beam)
		_skeleton.add_child(_hover)
	elif not want and _hover != null:
		_hover.queue_free()
		_hover = null

func _bob_hover() -> void:
	if _hover == null:
		return
	var hips := _skeleton.get_bone_global_pose(_skeleton.find_bone("hips"))
	_hover.transform = hips
	var pulse := 1.0 + 0.08 * sin(_hover_t * 6.0)
	_hover.scale = Vector3(pulse, 1.0, pulse)

func _spin_siren(delta: float) -> void:
	if _siren == null:
		return
	var head := _skeleton.get_bone_global_pose(_skeleton.find_bone("head"))
	_siren.transform = head * Transform3D(Basis(Vector3.UP, _siren.rotation.y + delta * 8.0), Vector3(0.0, 0.2, 0.0))


## Takes up the colours the player chose.
func repaint() -> void:
	if rig != null:
		rig.repaint()
	if cabinet != null:
		cabinet.repaint()
	Hold.Models.repaint(_skeleton)

func equip(weapon_id: String) -> void:
	_hold.equip(weapon_id)

## Turns the upper body and weapon to `direction` right away and returns the barrel tip in the world.
func aim_weapon(direction: Vector2) -> Vector3:
	_hold.aim(_turn_to(direction))
	return _skeleton.global_transform * _hold.muzzle.origin

## A cabinet body turns whole toward the aim. Returns the turn left for the upper body.
func _turn_to(direction: Vector2) -> float:
	if cabinet == null:
		return _yaw_of(direction) - _yaw
	_face_yaw = _yaw_of(direction)
	_face_left = Hold.AIM_HOLD
	_target_yaw = _face_yaw
	_yaw = _face_yaw
	rotation.y = _yaw
	return 0.0

func steady_weapon(direction: Vector2) -> Vector3:
	_hold.steady(_turn_to(direction))
	return _skeleton.global_transform * _hold.muzzle.origin

## Keeps a shield up toward `direction`, turning the body when the aim swings too far round.
func guard(direction: Vector2) -> void:
	if cabinet != null or _face_left > 0.0 or absf(wrapf(_yaw_of(direction) - _yaw, -PI, PI)) > Hold.MAX_AIM_YAW * 0.8:
		_face_yaw = _yaw_of(direction)
		_face_left = 0.1 if absf(wrapf(_face_yaw - _yaw, -PI, PI)) > 0.3 or cabinet != null else 0.0
	_hold.steady(wrapf(_yaw_of(direction) - _yaw, -PI, PI) if cabinet == null else 0.0)
	_hold.raise()

func held() -> Node3D:
	return _hold.model()

## Turns toward `direction` and opens the dispenser. Returns the seconds until it is open.
func open_dispenser(direction: Vector2, colour: Color) -> float:
	if cabinet == null:
		return 0.0
	cabinet.open(colour)
	if not _hold.is_aiming():
		_turn_to(direction)
	return Cabinet.OPENING

## Where a thrown snack leaves the body.
func dispense(direction: Vector2) -> Vector3:
	if cabinet == null:
		return global_position + Vector3(direction.x, 1.2, direction.y) * 0.5 + Vector3.UP * 0.6
	cabinet.kick()
	if not _hold.is_aiming():
		_turn_to(direction)
	return cabinet.mouth()

## Keeps a raised weapon on the aim while the body turns under it.
func track_aim(direction: Vector2) -> void:
	if _hold.is_aiming():
		if cabinet != null:
			_face_yaw = _yaw_of(direction)
			_face_left = 0.05
			return
		_hold.track(_yaw_of(direction) - _yaw)

## Starts a blade sweep. Returns 1 for right to left and -1 for left to right.
func swing_weapon(direction: Vector2) -> float:
	return _hold.sweep(_turn_to(direction))

## A short jab with whatever is held, toward `direction`.
func jab(direction: Vector2) -> void:
	if cabinet != null:
		_hold.jab(_turn_to(direction))
		return
	var turn := wrapf(_yaw_of(direction) - _yaw, -PI, PI)
	if absf(turn) > Hold.MAX_AIM_YAW:
		_target_yaw = _yaw_of(direction)
	_hold.jab(turn)

func start_dash(direction: Vector2) -> void:
	_target_yaw = _yaw_of(direction)
	if spider == null and cabinet == null:
		_anim.stop(true)
		_anim.play("dash", 0.03, 1.0)
	_trail.start(Vector3(direction.x, 0.0, direction.y))

func face(direction: Vector2) -> void:
	if direction != Vector2.ZERO:
		_target_yaw = _yaw_of(direction)

func spend_vest() -> void:
	if rig != null:
		rig.spend_vest()

func set_tint(color: Color) -> void:
	if rig != null:
		rig.set_tint(Vector3(color.r, color.g, color.b))

func set_flash(on: bool) -> void:
	if rig != null:
		rig.set_flash(on)

func die() -> void:
	_dead = true
	_fall = 0.0
	_anim.pause()
	if spider != null:
		spider.die()

func reset() -> void:
	_dead = false
	_fall = 0.0
	rotation = Vector3(0.0, _yaw, 0.0)
	position.y = (rig.lift * 1.15) if rig != null else 0.0
	if spider != null:
		spider.reset()
	_trail.clear()
	_anim.play("idle")

func _play(clip: String, rate: float) -> void:
	if _anim.current_animation != clip:
		_anim.play(clip, BLEND)
	_anim.speed_scale = rate

func _yaw_of(direction: Vector2) -> float:
	return atan2(direction.x, direction.y)
