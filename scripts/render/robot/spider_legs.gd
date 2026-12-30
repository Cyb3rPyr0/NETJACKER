extends RefCounted
## Walks the spider legs. Feet stay planted in the world while the body moves over them,
## then step ahead in two alternating sets of three. Each leg bends to reach its foot.
## Lengths and places match the model, assets/models/robot/legs/spider_legs.glb.

const Fx := preload("res://scripts/render/foes/foe_fx.gd")

const ID := "spider_legs"
const L1 := 0.56
const L2 := 0.56
const L3 := 0.42
const FULL := L1 + L2 + L3
const HUB := 0.70
const HIPS: Array[Vector2] = [Vector2(0.15, 0.13), Vector2(0.21, -0.02), Vector2(0.15, -0.17)]
const FEET: Array[Vector2] = [Vector2(0.58, 0.66), Vector2(0.88, -0.02), Vector2(0.60, -0.68)]

## Half the ground a planted foot covers under the body, in model metres.
const HALF_STRIDE := 0.38
const LIFT := 0.22
const STEP_MIN := 0.12
const STEP_MAX := 0.26
const SETTLE := 0.12

## Stab timing in seconds: raise, thrust, hold, return.
const RAISE := 0.11
const THRUST := 0.07
const HOLD := 0.07
const BACK := 0.2
const STAB_TIME := RAISE + THRUST + HOLD + BACK
const STRETCH := 1.4

class Leg:
	var bones: Array[int] = []
	var hip: Vector3
	var home: Vector3
	var out: Vector3
	var side: float
	var row: int
	var group: int
	var foot: Vector3
	var from: Vector3
	var to: Vector3
	var t := -1.0
	var time := 0.2
	var lift := LIFT
	var stretch := 1.0
	## How far a wall pushed the last foothold in from where it was wanted.
	var shoved := Vector3.ZERO

var legs: Array[Leg] = []
## True in the game world, where feet stop short of walls.
var probe := false
var _probes := false
var _skeleton: Skeleton3D
var _hub: int
var _hips: int
var _clean: Transform3D
var _held := false
var _placed := false
var _last := Vector3.ZERO
var _last_yaw := 0.0
var _vel := Vector3.ZERO
var _spin := 0.0
var _next := 0
var _time := 0.0
var _idle := 2.0
var _air := false
var _air_t := 0.0
var _drop := 0.0
var _drop_v := 0.0
var _lean := Vector2.ZERO
var _sway := Vector3.ZERO
var _pace := 0.0
var _body := Transform3D.IDENTITY
var _stab_leg: Leg
var _stab_t := -1.0
var _stab_at := Vector3.ZERO
var _stab_from := Vector3.ZERO
var _dead_from: Array[Vector3] = []
var _dead_body := Transform3D.IDENTITY

static func _hip(i: int, s: float) -> Vector3:
	return Vector3(HIPS[i].x * s, HUB, HIPS[i].y)

static func _home(i: int, s: float) -> Vector3:
	return Vector3(FEET[i].x * s, 0.0, FEET[i].y)

## Frame of one segment: x along it, y toward the outside of the bend.
static func _frame(dir: Vector3, out: Vector3) -> Basis:
	var x := dir.normalized()
	var z := out.cross(Vector3.UP).normalized()
	return Basis(x, z.cross(x), z)

## Knee, ankle and foot from the hip, in the leg's plane: x outward, y up.
static func solve(r: float, y: float, k: float = 1.0) -> Array[Vector2]:
	var l1 := L1 * k
	var l2 := L2 * k
	var l3 := L3 * k
	var d := maxf(Vector2(r, y).length(), 0.001)
	var aim := atan2(y, r)
	var e := d / (FULL * k)
	var ext := clampf((e - 0.64) / 0.32, 0.0, 1.0)
	var fold := clampf((0.6 - e) / 0.2, 0.0, 1.0)
	var ca := aim - deg_to_rad(42.0 * (1.0 - ext * 0.8) + 40.0 * fold)
	var claw := Vector2.from_angle(ca) * l3
	var want := Vector2(r, y) - claw
	var da := clampf(want.length(), absf(l1 - l2) + 0.1, (l1 + l2) * 0.995)
	var a := want.angle()
	var open := acos(clampf((l1 * l1 + da * da - l2 * l2) / (2.0 * l1 * da), -1.0, 1.0))
	var knee := Vector2.from_angle(a + open) * l1
	var ankle := Vector2.from_angle(a) * da
	return [knee, ankle, ankle + claw]

static func _points(hip: Vector3, foot: Vector3, out: Vector3, k: float = 1.0) -> Array[Vector3]:
	var v := foot - hip
	var r := Vector2(v.x, v.z).length()
	var p := solve(r, v.y, k)
	var res: Array[Vector3] = [hip]
	for q in p:
		res.append(hip + out * q.x + Vector3.UP * q.y)
	return res

## Adds the bones the model rides. Call before the rig binds the model.
static func add_bones(skeleton: Skeleton3D) -> void:
	if skeleton.find_bone("sphub.L") >= 0:
		return
	_bone(skeleton, "sphub.L", Transform3D(Basis.IDENTITY, Vector3(0, HUB, 0)))
	for s: float in [1.0, -1.0]:
		for i in 3:
			var hip := _hip(i, s)
			var home := _home(i, s)
			var out := Vector3(home.x - hip.x, 0, home.z - hip.z).normalized()
			var p := _points(hip, home, out)
			for j in 3:
				_bone(skeleton, _name(i, j, s), Transform3D(_frame(p[j + 1] - p[j], out), p[j]))

static func _name(i: int, j: int, s: float) -> String:
	return "sp%d%s.%s" % [i, "abc"[j], "L" if s > 0.0 else "R"]

static func _bone(skeleton: Skeleton3D, label: String, rest: Transform3D) -> void:
	var b := skeleton.add_bone(label)
	skeleton.set_bone_parent(b, 0)
	skeleton.set_bone_rest(b, rest)
	skeleton.reset_bone_pose(b)

func _init(skeleton: Skeleton3D) -> void:
	_skeleton = skeleton
	add_bones(skeleton)
	_hub = skeleton.find_bone("sphub.L")
	_hips = skeleton.find_bone("hips")
	for s: float in [1.0, -1.0]:
		for i in 3:
			var leg := Leg.new()
			leg.side = s
			leg.row = i
			# Front and back on one side step with the middle leg on the other.
			leg.group = (i + (0 if s > 0.0 else 1)) % 2
			leg.hip = _hip(i, s)
			leg.home = _home(i, s)
			leg.out = Vector3(leg.home.x - leg.hip.x, 0, leg.home.z - leg.hip.z).normalized()
			for j in 3:
				leg.bones.append(skeleton.find_bone(_name(i, j, s)))
			legs.append(leg)

## Call before the clip advances.
func release() -> void:
	if _held:
		_skeleton.set_bone_pose(_hips, _clean)
		_held = false

func reset() -> void:
	release()
	_placed = false
	_air = false
	_stab_t = -1.0
	_stab_leg = null
	_drop = 0.0
	_drop_v = 0.0
	_lean = Vector2.ZERO
	_sway = Vector3.ZERO
	for leg in legs:
		leg.stretch = 1.0

func _plant(at: Transform3D) -> void:
	for leg in legs:
		leg.foot = _keep(leg, leg.home, at)
		leg.t = -1.0
		leg.stretch = 1.0
	_last = at.origin
	_last_yaw = at.basis.get_euler().y
	_vel = Vector3.ZERO
	_spin = 0.0
	_stab_t = -1.0
	_stab_leg = null
	_placed = true

func _ground(at: Transform3D, p: Vector3) -> Vector3:
	return Vector3(p.x, at.origin.y, p.z)

## Call after the clip advances and before the weapon is placed.
func advance(delta: float, dashing: bool) -> void:
	if delta <= 0.0 or not _skeleton.is_inside_tree():
		return
	_time += delta
	_probes = probe
	var at := _skeleton.global_transform
	var size := at.basis.get_scale().x
	var yaw := at.basis.get_euler().y
	if not _placed or at.origin.distance_to(_last) > 2.0:
		_plant(at)
	var moved := (at.origin - _last) / delta
	moved.y = 0.0
	_vel = _vel.lerp(moved, 1.0 - exp(-(40.0 if moved.length() > _vel.length() else 20.0) * delta))
	_spin = lerpf(_spin, angle_difference(_last_yaw, yaw) / delta, 1.0 - exp(-14.0 * delta))
	_last = at.origin
	_last_yaw = yaw
	var inv := at.affine_inverse()
	var local_vel: Vector3 = inv.basis * _vel

	if dashing:
		_leap(delta, at)
	else:
		if _air:
			_land(at, size)
		_walk(delta, at, inv, size)
	_stab(delta, at, inv, size)

	# The body rides on its legs.
	_pace = move_toward(_pace, clampf(local_vel.length() / 5.0, 0.0, 1.0), delta * 5.0)
	var push := Vector3.ZERO
	var up := 0.0
	for leg in legs:
		if leg.t >= 0.0 and leg != _stab_leg:
			var w := sin(leg.t * PI) * leg.lift / LIFT
			push += leg.out * w
			up += w
	_sway = _sway.lerp(Vector3(push.x, up / 3.0, push.z), 1.0 - exp(-20.0 * delta))
	var h := minf(delta, 0.033)
	_drop_v += (-_drop * 220.0 - _drop_v * 18.0) * h
	_drop += _drop_v * h
	var want := Vector2(local_vel.z * 0.022, -local_vel.x * 0.02 - clampf(_spin, -8.0, 8.0) * 0.012 * _pace)
	_lean = _lean.lerp(want, 1.0 - exp(-8.0 * delta))
	var offset := Vector3(-_sway.x * 0.02, -0.04 * _pace + _sway.y * 0.035 + _drop + sin(_time * 2.4) * 0.012, -_sway.z * 0.02)
	var turn := Vector3(_lean.x + _sway.z * 0.02, 0.0, _lean.y - _sway.x * 0.03)
	if _air:
		var hop := sin(clampf(_air_t / 0.22, 0.0, 1.0) * PI)
		offset.y += 0.1 * hop - 0.04
		turn.x = 0.22
	if _stab_leg != null:
		var push_in := _stab_push()
		var dir := (inv * _stab_at) * Vector3(1, 0, 1)
		dir = dir.normalized()
		offset += dir * 0.07 * push_in
		turn += Vector3(dir.z, 0.0, -dir.x) * 0.12 * push_in
	_pose_body(Basis.from_euler(turn), offset)
	for leg in legs:
		_bend(leg, inv * leg.foot)

func _pose_body(turn: Basis, offset: Vector3) -> void:
	var pivot := Vector3(0, HUB, 0)
	_body = Transform3D(turn, pivot + offset - turn * pivot)
	_skeleton.set_bone_pose(_hub, _body * Transform3D(Basis.IDENTITY, pivot))
	_clean = _skeleton.get_bone_pose(_hips)
	_held = true
	# Damp the clip's own hip sway so the torso sits firmly on the chassis.
	var rest := _skeleton.get_bone_rest(_hips)
	var calm := rest.interpolate_with(_clean, 0.3)
	_skeleton.set_bone_pose(_hips, _body * calm)

func _bend(leg: Leg, foot: Vector3) -> void:
	var hip := _body * leg.hip
	var flat := Vector3(foot.x - hip.x, 0, foot.z - hip.z)
	var out := flat.normalized() if flat.length() > 0.05 else leg.out
	var p := _points(hip, foot, out, leg.stretch)
	for j in 3:
		var b := _frame(p[j + 1] - p[j], out)
		_skeleton.set_bone_pose_position(leg.bones[j], p[j])
		_skeleton.set_bone_pose_rotation(leg.bones[j], b.get_rotation_quaternion())
		_skeleton.set_bone_pose_scale(leg.bones[j], Vector3(leg.stretch, 1, 1))

## Keeps a foothold on its own side of the body and clear of the chassis.
func _keep(leg: Leg, local: Vector3, at: Transform3D) -> Vector3:
	var v := Vector3(local.x - leg.hip.x, 0, local.z - leg.hip.z)
	var ang := leg.out.signed_angle_to(v, Vector3.UP) if v.length() > 0.01 else 0.0
	ang = clampf(ang, -1.05, 1.05)
	var r := clampf(v.length(), 0.32, 1.08)
	var q := leg.hip + leg.out.rotated(Vector3.UP, ang) * r
	q.x = maxf(q.x * leg.side, 0.12) * leg.side
	q.y = 0.0
	var world := at * q
	leg.shoved = Vector3.ZERO
	if probe:
		var d := Fx.flat(world - at.origin)
		var far := d.length()
		if far > 0.3:
			var free := Fx.reach(_skeleton, at.origin, d / far, far + 0.12)
			if free < far + 0.12:
				leg.shoved = -d / far * (far - maxf(free - 0.12, 0.3))
				world += leg.shoved
	return _ground(at, world)

func _target(leg: Leg, at: Transform3D, inv: Transform3D, ahead: float, stance: float, look := true) -> Vector3:
	var lead: Vector3 = (inv.basis * _vel * (ahead + stance * 0.5)).limit_length(HALF_STRIDE * 2.2)
	var spin := clampf(_spin * (ahead + stance * 0.5), -0.6, 0.6)
	var local := leg.home.rotated(Vector3.UP, spin) + lead
	if look:
		return _keep(leg, local, at)
	var kept := leg.shoved
	probe = false
	var to := _keep(leg, local, at)
	probe = _probes
	leg.shoved = kept
	return to + kept

func _walk(delta: float, at: Transform3D, inv: Transform3D, size: float) -> void:
	var speed := _vel.length() / size
	var gait := speed + absf(_spin) * 0.7
	var moving := gait > 0.3
	# One step lasts as long as the body takes to cover a full stride.
	var time := clampf(HALF_STRIDE * 2.0 / maxf(gait, 0.5), STEP_MIN, STEP_MAX)
	var busy := [false, false]
	var worst := [0.0, 0.0]
	for leg in legs:
		if leg == _stab_leg:
			continue
		if leg.t >= 0.0:
			if moving and leg.lift >= LIFT * 0.99:
				leg.time = minf(leg.time, time)
			leg.t += delta / leg.time
			if leg.t < 0.7 and moving and leg.lift >= LIFT * 0.99:
				leg.to = _target(leg, at, inv, (1.0 - leg.t) * leg.time, time, false)
			if leg.t >= 1.0:
				leg.t = -1.0
				leg.foot = leg.to
				_drop_v -= 0.12
			else:
				busy[leg.group] = true
				var k := leg.t * leg.t * (3.0 - 2.0 * leg.t)
				leg.foot = leg.from.lerp(leg.to, k)
				leg.foot.y += sin(pow(leg.t, 0.85) * PI) * leg.lift * size
				continue
		var home := at * leg.home + leg.shoved
		var off := (leg.foot - home).length() / size
		worst[leg.group] = maxf(worst[leg.group], off)
		# A foot left too far behind is dragged rather than torn off.
		if off > 0.85:
			leg.foot = home + (leg.foot - home).limit_length(0.85 * size)
	var half := minf(gait * time * 0.5, HALF_STRIDE)
	var limit := maxf(half, 0.1) if moving else SETTLE
	if not busy[0] and not busy[1]:
		var g := _next
		if worst[1 - g] > worst[g] * 1.5 + 0.1:
			g = 1 - g
		# Once walking, the next set lifts as soon as the last one lands.
		var go: bool = worst[g] > limit or (moving and gait > 1.0 and worst[g] > minf(limit * 0.6, 0.08))
		if not go and worst[1 - g] > limit * 1.3:
			g = 1 - g
			go = true
		if go:
			for leg in legs:
				if leg.group == g and leg != _stab_leg:
					_lift(leg, _target(leg, at, inv, time, time), time, LIFT if moving else LIFT * 0.6)
			_next = 1 - g
			busy[g] = true
	elif moving:
		# Hurry the swinging set if the planted one is running out of reach.
		for g in 2:
			if busy[g] and worst[1 - g] > HALF_STRIDE * 1.15:
				for leg in legs:
					if leg.group == g and leg.t >= 0.0:
						leg.time = maxf(leg.time * 0.8, 0.08)
	if not moving and not busy[0] and not busy[1] and _stab_leg == null:
		_idle -= delta
		if _idle <= 0.0:
			_idle = randf_range(1.2, 3.0)
			var leg := legs[randi() % 6]
			var nudge := Vector3(randf_range(-0.06, 0.06), 0, randf_range(-0.06, 0.06))
			_lift(leg, _keep(leg, leg.home + nudge, at), 0.24, LIFT * 0.6)

func _lift(leg: Leg, to: Vector3, time: float, lift: float) -> void:
	leg.from = leg.foot
	leg.to = to
	leg.time = time
	leg.lift = lift
	leg.t = 0.0

## A dodge is a pounce: front legs reach ahead, back legs trail.
func _leap(delta: float, at: Transform3D) -> void:
	if not _air:
		_air = true
		_air_t = 0.0
		_end_stab()
	_air_t += delta
	for leg in legs:
		leg.t = -1.0
		var want: Vector3
		match leg.row:
			0: want = leg.home + Vector3(0, 0.32, 0.3)
			1: want = leg.home + Vector3(-leg.side * 0.12, 0.26, -0.1)
			_: want = leg.home + Vector3(0, 0.18, -0.35)
		leg.foot = leg.foot.lerp(at * want, 1.0 - exp(-30.0 * delta))

func _land(at: Transform3D, size: float) -> void:
	_air = false
	_drop_v = -2.2
	for leg in legs:
		var to := _keep(leg, leg.home + leg.out * 0.06, at)
		_lift(leg, to, 0.07 if leg.group == 0 else 0.11, 0.02)
	_next = 0

func _end_stab() -> void:
	if _stab_leg != null:
		_stab_leg.stretch = 1.0
		_stab_leg.t = -1.0
	_stab_leg = null
	_stab_t = -1.0

## Starts a stab at a world point. Returns false while one is under way or mid-dodge.
func stab(point: Vector3) -> bool:
	if _stab_leg != null or _air or not _placed:
		return false
	var local := _skeleton.global_transform.affine_inverse() * point
	var dir := Vector3(local.x, 0, local.z).normalized()
	var best := -2.0
	for leg in legs:
		var score := leg.home.normalized().dot(dir)
		if score > best:
			best = score
			_stab_leg = leg
	_stab_leg.t = -1.0
	_stab_from = _stab_leg.foot
	_stab_at = point
	_stab_t = 0.0
	return true

func aim_stab(point: Vector3) -> void:
	if _stab_leg != null and _stab_t < RAISE + THRUST:
		_stab_at = point

func _stab_push() -> float:
	if _stab_t < RAISE:
		return -0.6 * _stab_t / RAISE
	if _stab_t < RAISE + THRUST:
		return lerpf(-0.6, 1.0, (_stab_t - RAISE) / THRUST)
	if _stab_t < RAISE + THRUST + HOLD:
		return 1.0
	return 1.0 - clampf((_stab_t - RAISE - THRUST - HOLD) / BACK, 0.0, 1.0)

func _stab(delta: float, at: Transform3D, inv: Transform3D, size: float) -> void:
	if _stab_leg == null:
		return
	var leg := _stab_leg
	_stab_t += delta
	var hip := _body * leg.hip
	var goal: Vector3 = inv * _stab_at
	var flat := Vector3(goal.x - hip.x, 0, goal.z - hip.z)
	var dir := flat.normalized() if flat.length() > 0.05 else leg.out
	var reach := hip.distance_to(goal)
	var k := clampf(reach / (FULL * 0.93), 1.0, STRETCH)
	goal = hip + (goal - hip).limit_length(FULL * k * 0.95)
	var cocked := hip + dir * 0.85 + Vector3.UP * 0.4
	var t := _stab_t
	var p: Vector3
	if t < RAISE:
		var u := 1.0 - pow(1.0 - t / RAISE, 2.0)
		p = (inv * _stab_from).lerp(cocked, u)
		leg.stretch = 1.0
	elif t < RAISE + THRUST:
		var u := (t - RAISE) / THRUST
		u *= u
		p = cocked.lerp(goal, u)
		leg.stretch = lerpf(1.0, k, u)
	elif t < RAISE + THRUST + HOLD:
		p = goal
		leg.stretch = k
	elif t < STAB_TIME:
		var u := (t - RAISE - THRUST - HOLD) / BACK
		var e := u * u * (3.0 - 2.0 * u)
		var home: Vector3 = inv * (at * leg.home)
		p = goal.lerp(home, e) + Vector3.UP * sin(u * PI) * 0.15
		leg.stretch = lerpf(k, 1.0, e)
	else:
		leg.foot = _keep(leg, leg.home, at)
		_end_stab()
		return
	leg.foot = at * p

func die() -> void:
	_end_stab()
	release()
	_dead_body = _body
	_dead_from.clear()
	var inv := _skeleton.global_transform.affine_inverse()
	for leg in legs:
		_dead_from.append(inv * leg.foot if _placed else leg.home)

## The chassis drops to the floor and the legs splay out.
func fall(u: float) -> void:
	var e := u * u
	var pivot := Vector3(0, HUB, 0)
	var turn := Basis.from_euler(Vector3(-0.35, 0.0, 0.12))
	var down := Transform3D(turn, pivot + Vector3(0, -0.42, 0) - turn * pivot)
	_pose_body_raw(_dead_body.interpolate_with(down, e))
	for i in legs.size():
		var leg := legs[i]
		var splay := leg.home + leg.out * 0.3 + Vector3.UP * 0.05
		_bend(leg, _dead_from[i].lerp(splay, e))

func _pose_body_raw(b: Transform3D) -> void:
	_body = b
	_skeleton.set_bone_pose(_hub, _body * Transform3D(Basis.IDENTITY, Vector3(0, HUB, 0)))
	if not _held:
		_clean = _skeleton.get_bone_pose(_hips)
		_held = true
	_skeleton.set_bone_pose(_hips, _body * _skeleton.get_bone_rest(_hips))
