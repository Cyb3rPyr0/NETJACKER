extends RefCounted
## Puts the weapon in the player's hands on top of the current clip.
## Turns the upper body toward the aim, then bends both arms so the hands meet the grips.
## A pair of guns fires from the right and the left hand in turn.

const Models := preload("res://scripts/render/test_weapon_models.gd")
const Toon := preload("res://scripts/render/test_toon.gd")

## One sheet pixel of the player model, in metres.
const PX: float = 1.8 / 520.0
const MAX_AIM_YAW: float = deg_to_rad(100.0)
const MAX_CHEST_YAW: float = deg_to_rad(82.0)
const AIM_HOLD: float = 0.45
const AIM_FADE: float = 6.0
const KICK_FADE: float = 9.0
const KICK_BACK: float = 0.035
const KICK_RISE: float = deg_to_rad(5.0)
## How much of the free arm swing reaches a one-handed or two-handed weapon.
const SWING_ONE: float = 0.55
const SWING_TWO: float = 0.20
const SWING_PITCH: float = 95.0
const SWEEP_TIME: float = 0.15
const SWEEP_HOLD: float = 0.09
const SWEEP_RETURN: float = 0.16
const SWEEP_ANGLE: float = deg_to_rad(95.0)

const JAB_TIME: float = 0.28
const JAB_REACH: float = 0.2
const POKE_TIME: float = 0.24
const FREE_ARM_LIFT: float = deg_to_rad(10.0)

## Finger curl in degrees: first joint, second joint, index first, index second, thumb swing, thumb bend.
const TRIGGER_GRIP: Array[float] = [30.0, 62.0, 8.0, 6.0, 40.0, 20.0]
const FIST_GRIP: Array[float] = [42.0, 70.0, 42.0, 70.0, 40.0, 24.0]
const SUPPORT_GRIP: Array[float] = [30.0, 50.0, 30.0, 50.0, 20.0, 0.0]

var muzzle: Transform3D = Transform3D.IDENTITY

var _skeleton: Skeleton3D
var _model: Node3D
var _hold: Dictionary = {}
var _blade: bool = false
var _aim_yaw: float = 0.0
var _aim_left: float = 0.0
var _aim_weight: float = 0.0
var _sweep_time: float = -1.0
var _sweep_side: float = 1.0
var _clean: Dictionary = {}
var _touched: Array[int] = []
var _left_arm: Array[int] = []
var _fingers: Dictionary = {}
var _left_fingers: Dictionary = {}
## Slow average of where each hand hangs, so the clip's arm swing can be told from its pose.
var _hang: Dictionary = {}
var _pair: bool = false
## Hand that fired last, or holds the only gun.
var _firing: String = "R"
var _kick: float = 0.0
var _run_weight: float = 0.0
## Seconds into a jab, or below zero.
var _jab: float = -1.0
var _jab_yaw: float = 0.0
## Metres a thrust drives forward, for weapons that stab or punch.
var _thrust: float = 0.0
var _poke: float = -1.0
## Set while a vending machine body is worn: how far each shoulder sits out from where it was.
var wide: float = 0.0
## Telescoping rod that carries the support arm across the cabinet.
var strut: Node3D
## Extra metres the held weapon sits forward, for long arms.
var reach: float = 0.0

func _init(skeleton: Skeleton3D) -> void:
	_skeleton = skeleton
	for bone in ["spine", "chest", "head", "upper.L", "fore.L", "hand.L", "upper.R", "fore.R", "hand.R"]:
		_touched.append(_bone(bone))
	_left_arm = [_bone("upper.L"), _bone("fore.L"), _bone("hand.L")]
	for side in ["L", "R"]:
		for part in ["f0a", "f0b", "f1a", "f1b", "f2a", "f2b", "f3a", "f3b", "tha", "thb"]:
			_touched.append(_bone("%s.%s" % [part, side]))

func model() -> Node3D:
	return _model

func equip(weapon_id: String) -> void:
	if _model != null:
		_model.queue_free()
	_model = Models.build_held(weapon_id)
	Toon.mark(_model)
	_skeleton.add_child(_model)
	_hold = Models.hold_of(weapon_id)
	_blade = bool(_hold.get("blade", false))
	_thrust = float(_hold.get("thrust", 0.0))
	_poke = -1.0
	_pair = _hold.has("each")
	_firing = "R"
	_sweep_time = -1.0
	_aim_weight = 0.0
	_aim_left = 0.0
	_fingers.clear()
	_left_fingers.clear()
	_add_fingers("R", FIST_GRIP if _blade else TRIGGER_GRIP)
	if _pair:
		_add_fingers("L", TRIGGER_GRIP)
	elif _hold.has("support") and wide <= 0.0:
		_add_fingers("L", FIST_GRIP if _blade else SUPPORT_GRIP)
	if _hold.has("thrust") and not _hold.has("support"):
		_add_fingers("R", FIST_GRIP)
		if _pair:
			_add_fingers("L", FIST_GRIP)

## Call before the clip advances, so the clip never blends from a held pose.
func release() -> void:
	for bone in _clean:
		_skeleton.set_bone_pose_rotation(bone, _clean[bone])

## Call after the clip advances.
func advance(delta: float, running: bool) -> void:
	_run_weight = move_toward(_run_weight, 1.0 if running else 0.0, delta * 7.0)
	for bone in _touched:
		_clean[bone] = _skeleton.get_bone_pose_rotation(bone)
	for side in ["R", "L"]:
		var hand: Vector3 = _origin("hand." + side) - _shoulders()
		_hang[side] = (_hang[side] as Vector3).lerp(hand, 1.0 - exp(-3.0 * delta)) if _hang.has(side) else hand
	_aim_left = maxf(_aim_left - delta, 0.0)
	if _aim_left <= 0.0:
		_aim_weight = move_toward(_aim_weight, 0.0, AIM_FADE * delta)
	_kick = move_toward(_kick, 0.0, delta * KICK_FADE)
	if _jab >= 0.0:
		_jab += delta
		if _jab > JAB_TIME:
			_jab = -1.0
	if _poke >= 0.0:
		_poke += delta
		if _poke > POKE_TIME:
			_poke = -1.0
	if _sweep_time >= 0.0:
		_sweep_time += delta
		if _sweep_time > SWEEP_TIME + SWEEP_HOLD + SWEEP_RETURN:
			_sweep_time = -1.0
	_solve()

## Points the weapon now. `yaw` is relative to the way the body faces.
func aim(yaw: float) -> void:
	track(yaw)
	_aim_weight = 1.0
	_aim_left = AIM_HOLD
	_kick = 0.0
	_jab = -1.0
	if _pair:
		_firing = "L" if _firing == "R" else "R"
	release()
	_solve()
	_kick = 1.0

## Keeps the weapon raised toward `yaw` without kicking, while it charges or spins up.
func steady(yaw: float) -> void:
	track(yaw)
	_aim_left = AIM_HOLD
	_aim_weight = maxf(_aim_weight, 0.6)

func raise() -> void:
	_aim_weight = 1.0

func _poke_out() -> float:
	if _poke < 0.0:
		return 0.0
	return smoothstep(0.0, 0.06, _poke) * (1.0 - smoothstep(0.09, POKE_TIME, _poke))

## Thrusts the weapon toward `yaw`. A blade sweeps instead.
func jab(yaw: float) -> void:
	if _sweep_time >= 0.0:
		return
	if _blade:
		sweep(yaw)
		return
	_jab = 0.0
	_jab_yaw = clampf(wrapf(yaw, -PI, PI), -MAX_AIM_YAW, MAX_AIM_YAW)

## 0 to 1: how far the jab is out.
func _jab_out() -> float:
	if _jab < 0.0:
		return 0.0
	return smoothstep(0.0, 0.07, _jab) * (1.0 - smoothstep(0.1, JAB_TIME, _jab))

func track(yaw: float) -> void:
	yaw = wrapf(yaw, -PI, PI)
	if absf(yaw) > deg_to_rad(150.0) and signf(yaw) != signf(_aim_yaw) and _aim_weight > 0.0:
		yaw = -yaw
	_aim_yaw = clampf(yaw, -MAX_AIM_YAW, MAX_AIM_YAW)

func is_aiming() -> bool:
	return _aim_weight > 0.0 or _sweep_time >= 0.0

func sweep(yaw: float) -> float:
	if _thrust > 0.0:
		_poke = 0.03
		aim(yaw)
		_kick = 0.0
		return -1.0 if _firing == "L" else 1.0
	_sweep_side = -_sweep_side
	_sweep_time = 0.0
	aim(yaw)
	return _sweep_side

func _solve() -> void:
	if _model == null:
		return
	var swing: Vector3 = _arm_swing("R")
	var left_swing: Vector3 = _arm_swing("L")
	var line: Vector3 = _origin("upper.L") - _origin("upper.R")
	var shoulder_yaw: float = atan2(-line.z, line.x)
	var eased: float = _aim_weight * _aim_weight * (3.0 - 2.0 * _aim_weight)
	var yaw: float = _aim_yaw * eased
	var jab := _jab_out()
	if jab > 0.0:
		yaw = lerpf(yaw, _jab_yaw, jab)
		eased = maxf(eased, jab)
	var thrust := Vector3(0.0, 0.0, JAB_REACH) * jab
	var poke := Vector3(0.0, 0.0, _thrust) * _poke_out()
	var chest: float = yaw + deg_to_rad(lerpf(float(_hold["chest_carry"]), float(_hold["chest_aim"]), eased))
	var phase: float = 0.0
	var sweep_weight: float = 0.0
	if _sweep_time >= 0.0:
		phase = clampf(_sweep_time / SWEEP_TIME, 0.0, 1.0)
		phase = 1.0 - pow(1.0 - phase, 2.0)
		sweep_weight = 1.0 - smoothstep(0.0, 1.0, (_sweep_time - SWEEP_TIME - SWEEP_HOLD) / SWEEP_RETURN)
	var sweep_yaw: float = lerpf(-SWEEP_ANGLE, SWEEP_ANGLE, phase) * _sweep_side
	chest = lerpf(chest, yaw + sweep_yaw * 0.62, sweep_weight)
	chest = clampf(chest, -MAX_CHEST_YAW, MAX_CHEST_YAW)
	if wide > 0.0:
		# A cabinet does not twist. The whole body turns instead.
		chest = 0.0
	else:
		_twist("spine", chest * 0.45)
	if jab > 0.0 and wide <= 0.0:
		var spine := _bone("spine")
		_set_global_basis(spine, Basis(Basis(Vector3.UP, yaw) * Vector3.RIGHT, 0.3 * jab) * _skeleton.get_bone_global_pose(spine).basis)
	if wide <= 0.0:
		_twist("chest", chest * 0.55)
	_twist("head", clampf(yaw - chest, -1.1, 1.1))

	if wide > 0.0 and _pair:
		# Two guns need the left shoulder as far out as the right.
		_shift_shoulder("L", 0.12)
	var middle: Vector3 = _shoulders()
	var free: float = _run_weight if _hold.has("run") else 0.0
	free = smoothstep(0.0, 1.0, free) * (1.0 - sweep_weight)
	var turn: Vector3 = (_hold["carry_turn"] as Vector3).lerp(_hold.get("run_turn", Vector3.ZERO), free)
	var place: Vector3 = (_hold["carry"] as Vector3).lerp(_hold.get("run", Vector3.ZERO), free)
	place.z += reach
	# A cabinet body holds every weapon in the right hand. The left arm stays clear of the case.
	var one_handed: float = free if _hold.has("support") and wide <= 0.0 else 1.0
	if _pair:
		_hold_pair(middle, yaw, chest, eased, {"R": swing, "L": left_swing}, thrust)
		return
	swing *= lerpf(SWING_TWO, SWING_ONE, one_handed)
	turn.x += swing.z * SWING_PITCH * one_handed
	turn.y += rad_to_deg(shoulder_yaw) * lerpf(0.55, 0.2, one_handed)
	var aim_at: Vector3 = _hold["aim"]
	aim_at.z += reach
	var weapon: Transform3D
	if wide > 0.0:
		weapon = _cabinet_weapon(yaw, eased, sweep_weight, phase, sweep_yaw, swing, thrust, poke)
	else:
		var carry := Transform3D(_facing(turn.y, turn.x, turn.z), middle + Basis(Vector3.UP, shoulder_yaw * 0.4) * place + swing)
		var aim_turn := Basis(Vector3.UP, yaw)
		var kick := Vector3(0.0, 0.01, -KICK_BACK) * _kick + thrust + poke
		var held := Transform3D(aim_turn * _facing(0.0, rad_to_deg(KICK_RISE) * _kick, float(_hold.get("aim_roll", 0.0))), middle + aim_turn * (aim_at + kick))
		weapon = carry if _blade else carry.interpolate_with(held, eased)
		if sweep_weight > 0.0:
			weapon = weapon.interpolate_with(_sweep_pose(middle, yaw, sweep_yaw, phase), sweep_weight)
		weapon = _place_hand("R", weapon, Basis(Vector3.UP, chest))
	if strut != null:
		strut.visible = false
	if _hold.has("support") and free < 1.0 and wide <= 0.0:
		var mount := _origin("upper.L")
		if strut != null and free < 0.5:
			var need: Vector3 = weapon * (_hold["support"] as Vector3) - mount
			if need.length() > 0.4:
				_move_bone("upper.L", mount + need.normalized() * (need.length() - 0.4))
				_lay_strut(mount, _origin("upper.L"))
		_place_left_hand(weapon, Basis(Vector3.UP, chest))
		for bone in _left_arm:
			_skeleton.set_bone_pose_rotation(bone, _skeleton.get_bone_pose_rotation(bone).slerp(_clean[bone], free))
	if wide > 0.0:
		_hang_cabinet_arm()
	else:
		_lift_free_arm(one_handed)
	for bone in _fingers:
		if wide > 0.0 and not _pair and _left_fingers.has(bone):
			continue
		_skeleton.set_bone_pose_rotation(bone, _fingers[bone])
	_model.transform = weapon
	muzzle = weapon * Transform3D(Basis.IDENTITY, _hold["muzzle"])

## One gun in each hand. The left side mirrors the right, and only the gun that fired kicks.
func _hold_pair(middle: Vector3, yaw: float, chest: float, eased: float, swings: Dictionary, thrust: Vector3) -> void:
	var aim_turn := Basis(Vector3.UP, yaw)
	for side in ["R", "L"]:
		var mirror := Vector3(1.0 if side == "R" else -1.0, 1.0, 1.0)
		var kick: float = _kick if side == _firing else 0.0
		var swing: Vector3 = swings[side] * SWING_ONE
		var turn: Vector3 = _hold["carry_turn"]
		var carry := Transform3D(Basis(Vector3.UP, chest) * _facing(turn.y * mirror.x, turn.x + swing.z * SWING_PITCH, 0.0), middle + Basis(Vector3.UP, chest) * ((_hold["carry"] as Vector3) * mirror + Vector3(-wide * mirror.x, 0.0, reach)) + swing)
		var place: Vector3 = (_hold["aim"] as Vector3) * mirror + Vector3(0.0, 0.01, -KICK_BACK) * kick + thrust
		place.z += reach
		if _thrust > 0.0:
			place += Vector3(0.0, 0.0, _thrust) * _poke_out() if side == _firing else Vector3(0.0, -0.06, -0.06) * _poke_out()
		place.x += wide * 0.8 * mirror.x
		var held := Transform3D(aim_turn * _facing(0.0, rad_to_deg(KICK_RISE) * kick, 0.0), middle + aim_turn * place)
		var gun: Transform3D = _place_hand(side, carry.interpolate_with(held, eased), Basis(Vector3.UP, chest))
		if wide > 0.0:
			gun = _clear_case(side, gun, Basis(Vector3.UP, chest), _model.get_node(side) as Node3D)
		(_model.get_node(side) as Node3D).transform = gun
		if side == _firing:
			muzzle = gun * Transform3D(Basis.IDENTITY, _hold["muzzle"])
	for bone in _fingers:
		_skeleton.set_bone_pose_rotation(bone, _fingers[bone])

## Holds the weapon beside the cabinet, with the shoulder left in its socket.
func _cabinet_weapon(yaw: float, eased: float, sweep_weight: float, phase: float, sweep_yaw: float, swing: Vector3, thrust: Vector3, poke: Vector3) -> Transform3D:
	var case := _case_box()
	var shoulder := _origin("upper.R")
	var carry_turn: Vector3 = _hold["carry_turn"]
	# A wide weapon, such as a crossbow, stands on its side so the limbs stay off the cabinet.
	var carry_roll: float = -90.0 if _wide_model() else carry_turn.z
	var grip := Vector3(case.position.x - 0.18, shoulder.y - 0.22, case.end.z + 0.08) + swing * 0.15
	var aim_grip := Vector3(case.position.x - 0.16, shoulder.y - 0.12, case.end.z + 0.12)
	aim_grip += Vector3(0.0, 0.01, -KICK_BACK) * _kick + thrust + poke
	var carry := Transform3D(_facing(carry_turn.y * 0.35, carry_turn.x, carry_roll), grip)
	var aim_roll: float = -90.0 if _wide_model() else float(_hold.get("aim_roll", 0.0))
	var held := Transform3D(Basis(Vector3.UP, yaw) * _facing(0.0, rad_to_deg(KICK_RISE) * _kick, aim_roll), aim_grip)
	var weapon: Transform3D = carry if _blade else carry.interpolate_with(held, eased)
	if sweep_weight > 0.0:
		# Swing outward, away from the glass. A yaw toward the cabinet drives the stock through the corner.
		var side_yaw := -0.18 - absf(sweep_yaw) * 0.12
		var swing_roll := -90.0 if _blade or _wide_model() else 0.0
		var basis := Basis(Vector3.UP, yaw + side_yaw) * _facing(0.0, lerpf(8.0, -2.0, phase), swing_roll)
		var swung := Transform3D(basis, Vector3(case.position.x - 0.24, shoulder.y - 0.14, case.end.z + 0.16))
		weapon = weapon.interpolate_with(swung, sweep_weight)
	weapon = _place_hand("R", weapon, Basis.IDENTITY)
	return _clear_case("R", weapon, Basis.IDENTITY)

## True when the held model is wide enough to strike the cabinet if carried flat.
func _wide_model() -> bool:
	if _model == null:
		return false
	var box := AABB()
	var first := true
	for mesh in _model.find_children("*", "MeshInstance3D", true, false):
		var mi := mesh as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		var local: AABB = _model.global_transform.affine_inverse() * mi.global_transform * mi.get_aabb()
		box = local if first else box.merge(local)
		first = false
	return box.size.x > 0.34

## The free arm hangs outside the left face, still plugged into its socket.
func _hang_cabinet_arm() -> void:
	var case := _case_box()
	if case.size == Vector3.ZERO:
		return
	var shoulder := _origin("upper.L")
	var rest: Transform3D = _skeleton.get_bone_global_rest(_bone("hand.L"))
	var hand := Transform3D(rest.basis, Vector3(case.end.x + 0.16, shoulder.y - 0.40, 0.06))
	_bend_arm("L", hand, Vector3(1.0, -0.25, 0.15), Basis.IDENTITY)
	for _i in 8:
		if not _limb_hits("L", case):
			break
		hand.origin.x += 0.025
		hand.origin.z += 0.01
		_bend_arm("L", hand, Vector3(1.0, -0.25, 0.15), Basis.IDENTITY)

## Slides a held weapon until it no longer cuts into the cabinet. The shoulder stays in the socket.
func _clear_case(side: String, weapon: Transform3D, chest: Basis, piece: Node3D = null) -> Transform3D:
	var held := piece if piece != null else _model
	if held == null:
		return weapon
	var case := _case_box()
	if case.size == Vector3.ZERO:
		return weapon
	var out := -1.0 if side == "R" else 1.0
	var shoulder := _origin("upper." + side)
	var reach := _arm_reach(side) * 0.98
	for _i in 36:
		held.transform = weapon
		if not _hits(held, case) and not _covers_front(held, case) and not _cuts_case(held, case) and not _limb_hits(side, case):
			break
		# Stay inside the arm's reach. A grip past the hand gets pulled back into the case.
		var trial := weapon.origin + Vector3(out * 0.02, -0.008, 0.03)
		var delta := trial - shoulder
		if delta.length() > reach:
			trial = shoulder + delta.normalized() * reach
		weapon.origin = trial
		# A blade swung across the case is turned to point forward, beside it.
		if _blade:
			weapon.basis = Basis(Vector3.UP, out * 0.12) * weapon.basis
		weapon = _place_hand(side, weapon, chest)
	# If the stock still meets the front corner, stand the weapon up and slide it out again.
	if _hits(held, case) or _covers_front(held, case) or _cuts_case(held, case):
		var kept := weapon
		var cleared := false
		for roll in [-1.57, 1.57, -1.2, 1.2]:
			weapon = kept
			weapon.basis = kept.basis * Basis(Vector3.FORWARD, roll)
			weapon.origin = Vector3(case.position.x - 0.20 if side == "R" else case.end.x + 0.20, weapon.origin.y, case.end.z + 0.12)
			for _j in 16:
				weapon = _place_hand(side, weapon, chest)
				held.transform = weapon
				if not _hits(held, case) and not _covers_front(held, case) and not _cuts_case(held, case) and not _limb_hits(side, case):
					cleared = true
					break
				var trial := weapon.origin + Vector3(out * 0.02, -0.006, 0.025)
				var delta := trial - shoulder
				if delta.length() > reach:
					trial = shoulder + delta.normalized() * reach
				weapon.origin = trial
			if cleared:
				break
		if not cleared:
			weapon = _place_hand(side, kept, chest)
	held.transform = weapon
	return weapon

func _arm_reach(side: String) -> float:
	var upper := _skeleton.get_bone_global_rest(_bone("upper." + side)).origin
	var fore := _skeleton.get_bone_global_rest(_bone("fore." + side)).origin
	var hand := _skeleton.get_bone_global_rest(_bone("hand." + side)).origin
	return upper.distance_to(fore) + fore.distance_to(hand)

func _case_box() -> AABB:
	var box := AABB()
	var first := true
	var to_skeleton := _skeleton.global_transform.affine_inverse()
	for mesh in _skeleton.find_children("*", "MeshInstance3D", true, false):
		var mi := mesh as MeshInstance3D
		if mi == null or not mi.visible or mi.mesh == null:
			continue
		if not str(mi.name).begins_with("chest"):
			continue
		# Mesh bounds follow the drawn cabinet, including the chest lift.
		var local: AABB = to_skeleton * mi.global_transform * mi.get_aabb()
		box = local if first else box.merge(local)
		first = false
	return box

func _limb_hits(side: String, case: AABB) -> bool:
	var shoulder := _origin("upper." + side)
	var grown := case.grow(-0.012)
	for mesh_name in ["arms_" + side, "hands_" + side]:
		var mi := _skeleton.find_child(mesh_name, true, false) as MeshInstance3D
		if mi == null or not mi.visible or mi.mesh == null or mi.skin == null:
			continue
		for p in _skinned_points(mi):
			if p.distance_to(shoulder) < 0.15:
				continue
			if grown.has_point(p):
				return true
	return false

func _skinned_points(mi: MeshInstance3D) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var skin := mi.skin
	var binds: Array[Transform3D] = []
	for b in skin.get_bind_count():
		var bone := skin.get_bind_bone(b)
		if bone < 0:
			bone = _skeleton.find_bone(skin.get_bind_name(b))
		binds.append(_skeleton.get_bone_global_pose(bone) * skin.get_bind_pose(b))
	for s in mi.mesh.get_surface_count():
		var arrays := mi.mesh.surface_get_arrays(s)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		var per := bones.size() / maxi(verts.size(), 1)
		var step := maxi(1, verts.size() / 80)
		for i in range(0, verts.size(), step):
			var p := Vector3.ZERO
			var wsum := 0.0
			for k in per:
				var w: float = weights[i * per + k]
				if w <= 0.0:
					continue
				var bi: int = bones[i * per + k]
				if bi < 0 or bi >= binds.size():
					continue
				p += (binds[bi] * verts[i]) * w
				wsum += w
			if wsum > 0.0:
				out.append(p / wsum)
	return out

## A gun held in front of the glass still reads as cutting through the cabinet.
func _covers_front(held: Node3D, case: AABB) -> bool:
	var front := case.position.z + case.size.z
	for mesh in held.find_children("*", "MeshInstance3D", true, false):
		var mi := mesh as MeshInstance3D
		if mi == null or not mi.visible or mi.mesh == null:
			continue
		var local: AABB = _skeleton.global_transform.affine_inverse() * mi.global_transform * mi.get_aabb()
		var overlaps_face := local.position.x < case.end.x + 0.08 and local.end.x > case.position.x - 0.08
		overlaps_face = overlaps_face and local.position.y < case.end.y and local.end.y > case.position.y
		if overlaps_face and local.end.z > case.position.z and local.position.z < front + 0.35:
			return true
	return false

func _hits(held: Node3D, case: AABB) -> bool:
	var grown := case.grow(0.012)
	for mesh in held.find_children("*", "MeshInstance3D", true, false):
		var mi := mesh as MeshInstance3D
		if mi == null or not mi.visible or mi.mesh == null:
			continue
		var local: AABB = _skeleton.global_transform.affine_inverse() * mi.global_transform * mi.get_aabb()
		if grown.intersects(local):
			return true
	return false

## Vertex test, so a diagonal stock cannot hide inside a loose box.
func _cuts_case(held: Node3D, case: AABB) -> bool:
	var grown := case.grow(0.008)
	for mesh in held.find_children("*", "MeshInstance3D", true, false):
		var mi := mesh as MeshInstance3D
		if mi == null or not mi.visible or mi.mesh == null:
			continue
		for s in mi.mesh.get_surface_count():
			var verts: PackedVector3Array = mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
			var step := maxi(1, verts.size() / 120)
			for i in range(0, verts.size(), step):
				var p: Vector3 = _skeleton.global_transform.affine_inverse() * mi.global_transform * verts[i]
				if grown.has_point(p):
					return true
	return false

func _shift_shoulder(side: String, dx: float) -> void:
	var bone := _bone("upper." + side)
	var parent := _skeleton.get_bone_global_pose(_skeleton.get_bone_parent(bone))
	var at := _skeleton.get_bone_global_pose(bone).origin + Vector3(dx, 0.0, 0.0)
	_skeleton.set_bone_pose_position(bone, parent.affine_inverse() * at)

func _move_bone(bone_name: String, to: Vector3) -> void:
	var bone := _bone(bone_name)
	var parent := _skeleton.get_bone_global_pose(_skeleton.get_bone_parent(bone))
	_skeleton.set_bone_pose_position(bone, parent.affine_inverse() * to)

func _lay_strut(from: Vector3, to: Vector3) -> void:
	var d := to - from
	if d.length() < 0.02:
		return
	strut.visible = true
	var y := d.normalized()
	var x := y.cross(Vector3.UP if absf(y.y) < 0.95 else Vector3.RIGHT).normalized()
	strut.transform = Transform3D(Basis(x * 0.05, y * d.length(), x.cross(y) * 0.05), (from + to) * 0.5)

func _arm_swing(side: String) -> Vector3:
	return (_origin("hand." + side) - _shoulders() - (_hang.get(side, Vector3.ZERO) as Vector3)).limit_length(0.3)

## A hanging left hand rests outside the coat instead of in it.
func _lift_free_arm(weight: float) -> void:
	var height: float = _origin("hand.L").y - _origin("hips").y
	var lift: float = FREE_ARM_LIFT * weight * (1.0 - smoothstep(0.08, 0.30, height))
	if lift > 0.0:
		_set_global_basis(_bone("upper.L"), Basis(Vector3.BACK, lift) * _skeleton.get_bone_global_pose(_bone("upper.L")).basis)

func _sweep_pose(middle: Vector3, yaw: float, sweep_yaw: float, phase: float) -> Transform3D:
	# The edge is the blade's underside, so roll it to lead the cut.
	if wide > 0.0:
		# A cabinet swing stays beside the case instead of cutting across the front.
		var side_yaw := sweep_yaw * 0.28 - 0.55
		var basis := Basis(Vector3.UP, yaw + side_yaw) * _facing(0.0, lerpf(14.0, -8.0, phase), -90.0 * _sweep_side)
		return Transform3D(basis, middle + Vector3(-0.62 - wide, lerpf(-0.10, -0.24, phase), 0.46 + reach))
	var hands := Basis(Vector3.UP, yaw + sweep_yaw * 0.62)
	var blade := Basis(Vector3.UP, yaw + sweep_yaw * 1.12)
	var basis: Basis = blade * _facing(0.0, lerpf(14.0, -8.0, phase), -90.0 * _sweep_side)
	return Transform3D(basis, middle + hands * Vector3(-wide * 0.6, lerpf(-0.10, -0.24, phase), 0.34 + wide * 0.5 + reach))

func _facing(yaw: float, pitch: float, roll: float) -> Basis:
	return Basis(Vector3.UP, PI + deg_to_rad(yaw)) * Basis(Vector3.RIGHT, deg_to_rad(pitch)) * Basis(Vector3.BACK, deg_to_rad(roll))

## The hand on the trigger owns the weapon: if the arm cannot reach, the weapon comes with the hand.
func _place_hand(side: String, weapon: Transform3D, chest: Basis) -> Transform3D:
	var out: float = 1.0 if side == "L" else -1.0
	var rest: Transform3D = _skeleton.get_bone_global_rest(_bone("hand." + side))
	var grip := Transform3D(Basis(Vector3.DOWN * out, Vector3.BACK, Vector3.LEFT * out), rest.origin + Vector3(19.0 * out, -14.0, 16.0) * PX)
	if _blade:
		var fist := Basis(Vector3.UP, Vector3.RIGHT, Vector3.FORWARD) * Basis(Vector3.RIGHT, deg_to_rad(-18.0))
		grip = Transform3D(fist, rest.origin + Vector3(-20.0, -14.0, 0.0) * PX - fist * Vector3(0.0, 0.018, 0.045))
	var in_hand: Transform3D = grip.affine_inverse() * rest
	var pole: Vector3 = chest * (Vector3(0.8 * out, -1.0, -0.3) if _hold.has("support") else Vector3(0.6 * out, -1.0, -0.2))
	if wide > 0.0:
		# Elbow stays outside the cabinet instead of folding across the front.
		pole = chest * Vector3(1.15 * out, -0.35, 0.4)
	return _bend_arm(side, weapon * in_hand, pole, chest) * in_hand.affine_inverse()

func _place_left_hand(weapon: Transform3D, chest: Basis) -> void:
	var rest: Transform3D = _skeleton.get_bone_global_rest(_bone("hand.L"))
	var along := Vector3(0.62, 0.12, -0.78).normalized()
	var thumb := Vector3(-0.78, 0.0, -0.62)
	var reach := Vector2(21.0, 13.0)
	if _blade:
		along = Vector3(0.0, -1.0, 0.0)
		thumb = Vector3(0.0, 0.0, -1.0)
		var tilt := Basis(Vector3.RIGHT, deg_to_rad(18.0))
		along = tilt * along
		thumb = tilt * thumb
		reach = Vector2(20.0, 14.0)
	thumb = (thumb - along * thumb.dot(along)).normalized()
	var palm: Vector3 = along.cross(thumb)
	var wrist: Vector3 = (_hold["support"] as Vector3) - (along * reach.x + palm * reach.y) * PX
	var hand := Transform3D(Basis(along, -palm, thumb), wrist)
	var target := Transform3D(weapon.basis * hand.basis * rest.basis, weapon * wrist)
	_bend_arm("L", target, chest * Vector3(0.7, -1.0, -0.1), chest)

## Two-bone arm. Returns where the hand really ended up.
func _bend_arm(side: String, hand: Transform3D, pole: Vector3, chest: Basis) -> Transform3D:
	var out: float = 1.0 if side == "L" else -1.0
	var upper: int = _bone("upper." + side)
	var fore: int = _bone("fore." + side)
	var wrist: int = _bone("hand." + side)
	var a: Vector3 = _skeleton.get_bone_global_rest(upper).origin
	var b: Vector3 = _skeleton.get_bone_global_rest(fore).origin
	var c: Vector3 = _skeleton.get_bone_global_rest(wrist).origin
	var l1: float = a.distance_to(b)
	var l2: float = b.distance_to(c)
	var shoulder: Vector3 = _skeleton.get_bone_global_pose(upper).origin
	var reach: Vector3 = hand.origin - shoulder
	var length: float = clampf(reach.length(), absf(l1 - l2) + 0.02, (l1 + l2) * 0.985)
	var line: Vector3 = reach.normalized()
	hand.origin = shoulder + line * length
	var along: float = (l1 * l1 - l2 * l2 + length * length) / (2.0 * length)
	var bend: Vector3 = (pole - line * pole.dot(line)).normalized()
	var elbow: Vector3 = shoulder + line * along + bend * sqrt(maxf(l1 * l1 - along * along, 0.0))
	var top: Vector3 = chest * Vector3(out, 0.35, 0.25)
	var back: Vector3 = hand.basis * (_skeleton.get_bone_global_rest(wrist).basis.inverse() * Vector3.UP)
	_point(upper, elbow - shoulder, top, out)
	_point(fore, hand.origin - elbow, top.normalized() * 0.4 + back * 0.6, out)
	_set_global_basis(wrist, hand.basis)
	return hand

## Rest arms lie along the x axis with their top side up.
func _point(bone: int, direction: Vector3, top: Vector3, out: float) -> void:
	var x: Vector3 = direction.normalized() * out
	var y: Vector3 = (top - x * top.dot(x)).normalized()
	_set_global_basis(bone, Basis(x, y, x.cross(y)) * _skeleton.get_bone_global_rest(bone).basis)

func _twist(bone_name: String, yaw: float) -> void:
	var bone: int = _bone(bone_name)
	_set_global_basis(bone, Basis(Vector3.UP, yaw) * _skeleton.get_bone_global_pose(bone).basis)

func _set_global_basis(bone: int, basis: Basis) -> void:
	var parent: Basis = _skeleton.get_bone_global_pose(_skeleton.get_bone_parent(bone)).basis
	_skeleton.set_bone_pose_rotation(bone, (parent.inverse() * basis).get_rotation_quaternion())

func _add_fingers(side: String, grip: Array[float]) -> void:
	var out: float = 1.0 if side == "L" else -1.0
	for i in 4:
		var first: int = 2 if i == 0 else 0
		_curl("f%da.%s" % [i, side], Vector3.BACK, -out * grip[first])
		_curl("f%db.%s" % [i, side], Vector3.BACK, -out * grip[first + 1])
	_curl("tha." + side, Vector3.RIGHT, grip[4])
	_curl("thb." + side, Vector3.BACK, -out * grip[5])

func _curl(bone_name: String, axis: Vector3, degrees: float) -> void:
	var bone: int = _bone(bone_name)
	var parent: Basis = _skeleton.get_bone_global_rest(_skeleton.get_bone_parent(bone)).basis
	var rest: Basis = _skeleton.get_bone_global_rest(bone).basis
	_fingers[bone] = (parent.inverse() * Basis(axis, deg_to_rad(degrees)) * rest).get_rotation_quaternion()
	if bone_name.ends_with(".L"):
		_left_fingers[bone] = true

func _shoulders() -> Vector3:
	return (_origin("upper.L") + _origin("upper.R")) * 0.5

func _origin(bone_name: String) -> Vector3:
	return _skeleton.get_bone_global_pose(_bone(bone_name)).origin

func _bone(bone_name: String) -> int:
	return _skeleton.find_bone(bone_name)
