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
	if spider != null:
		_play("idle", 1.0)
		spider.release()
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
	_trail.advance(delta, dashing, _hold.model())

## Hides every part so the assembly line can fit them one by one.
func bare() -> void:
	if rig != null:
		rig.bare()
	if _hold != null and _hold.model() != null:
		_hold.model().visible = false

## Shows one frame part the assembly just fitted.
func reveal_part(slot: String) -> void:
	if rig != null:
		rig.reveal(slot)

## Puts the held weapon back after the assembly.
func show_weapon() -> void:
	if _hold != null and _hold.model() != null:
		_hold.model().visible = true

## World point of a skeleton bone, or the body if the bone is missing.
func bone_point(bone_name: String) -> Vector3:
	if _skeleton == null:
		return global_position + Vector3(0.0, 1.2, 0.0)
	var bone := _skeleton.find_bone(bone_name)
	if bone < 0:
		return global_position + Vector3(0.0, 1.2, 0.0)
	return _skeleton.to_global(_skeleton.get_bone_global_pose(bone).origin)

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
	_trail.rebind(rig.bodies())
	return true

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

func set_tint(color: Color) -> void:
	if rig != null:
		rig.set_tint(Vector3(color.r, color.g, color.b))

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
	position.y = 0.0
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
