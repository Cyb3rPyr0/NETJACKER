extends RefCounted
## Walks the spider. Each foot stays planted in the world until the body has moved on,
## then steps ahead, diagonal pairs in turn. The legs bend to reach their feet.
## Also carries the soft light the spider throws around itself.

const GLOW: Shader = preload("res://scripts/render/test_spider_glow.gdshader")
const Toon := preload("res://scripts/render/test_toon.gd")
## How far a foot may trail its resting place before it steps, in model metres.
const REACH := 0.34
const STEP_TIME := 0.2
const STEP_LIFT := 0.3
## Diagonal pairs: front left with back right, front right with back left.
const PAIR: Array[int] = [0, 1, 1, 0]

class Leg:
	var upper: Node3D
	var shin: Node3D
	var hip: Vector3
	var out: Vector3
	var frame: Basis
	var l1: float
	var l2: float
	var a1: float
	var a2: float
	var home: Vector3
	var foot: Vector3
	var from: Vector3
	var to: Vector3
	var t := -1.0
	var time := STEP_TIME
	var pool: MeshInstance3D

var legs: Array[Leg] = []
var _rig: Node3D
var _hull: Node3D
var _rest: Vector3
var _placed := false
var _last := Vector3.ZERO
var _last_yaw := 0.0
var _vel := Vector3.ZERO
var _spin := 0.0
var _air := false
var _next := 0
var _idle := 1.5
var _drop := 0.0
var _drop_v := 0.0
var _lean := Vector3.ZERO
var _sway := Vector3.ZERO
var _time := 0.0
var _halos: ShaderMaterial
var _pools: ShaderMaterial
var _beam: ShaderMaterial
var _floor: Array[MeshInstance3D] = []
var _under: MeshInstance3D
var _ahead: MeshInstance3D

func _init(rig: Node3D, parts: Dictionary, rest: Dictionary) -> void:
	_rig = rig
	_hull = parts["hull"]
	_rest = rest["hull"]
	_halos = _paint(0)
	_halos.set_shader_parameter("pull", 0.35)
	_pools = _paint(1)
	_beam = _paint(2)
	for i in 4:
		var leg := Leg.new()
		leg.upper = parts["leg%d" % i]
		leg.shin = parts["shin%d" % i]
		leg.hip = rest["leg%d" % i]
		var knee: Vector3 = rest["shin%d" % i]
		var flat := Vector3(knee.x, 0.0, knee.z)
		leg.out = flat.normalized()
		leg.frame = _frame(leg.out)
		var low := leg.out * 0.39 + Vector3.DOWN * 1.06
		leg.l1 = knee.length()
		leg.l2 = low.length()
		leg.a1 = atan2(knee.y, flat.length())
		leg.a2 = atan2(low.y, 0.39)
		leg.home = _rest + leg.hip + knee + low
		leg.home.y = 0.0
		leg.pool = _pool(_pools, Vector2(0.9, 0.9))
		legs.append(leg)
	_halo(Vector3(0.0, 0.27, 0.6), 1.1)
	_halo(Vector3(0.0, 0.66, -0.06), 0.75)
	_under = _pool(_pools, Vector2(3.4, 3.4))
	_ahead = _pool(_beam, Vector2(2.6, 3.4))
	_time = randf() * 10.0

func _paint(shape: int) -> ShaderMaterial:
	var paint := ShaderMaterial.new()
	paint.shader = GLOW
	paint.set_shader_parameter("shape", shape)
	paint.set_shader_parameter("glow_color", _rig.light)
	paint.set_shader_parameter("strength", 0.0)
	paint.render_priority = 1
	return paint

func _halo(at: Vector3, size: float) -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * size
	var halo := _card(quad, _halos)
	halo.position = at
	_hull.add_child(halo)

func _pool(paint: ShaderMaterial, size: Vector2) -> MeshInstance3D:
	var plane := PlaneMesh.new()
	plane.size = size
	var pool := _card(plane, paint)
	pool.top_level = true
	_rig.add_child(pool)
	_floor.append(pool)
	return pool

func _card(mesh: Mesh, paint: ShaderMaterial) -> MeshInstance3D:
	var card := MeshInstance3D.new()
	card.mesh = mesh
	card.material_override = paint
	card.layers = Toon.DRAW_LAYER
	card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return card

static func _frame(out: Vector3) -> Basis:
	return Basis(out, Vector3.UP, out.cross(Vector3.UP))

func _plant(at: Transform3D) -> void:
	for leg in legs:
		leg.foot = at * leg.home
		leg.t = -1.0
	_last = at.origin
	_last_yaw = at.basis.get_euler().y
	_vel = Vector3.ZERO
	_spin = 0.0
	_placed = true

## `air` runs 0 to 1 through a leap and is below zero on the ground.
func step(delta: float, crouch: float, air: float, ground: float) -> void:
	if delta <= 0.0 or not _rig.is_inside_tree():
		return
	_time += delta
	var at := _rig.global_transform
	var size := at.basis.get_scale().x
	var yaw := at.basis.get_euler().y
	if not _placed or (air < 0.0 and not _air and at.origin.distance_to(_last) > 1.5):
		_plant(at)
	var moved := (at.origin - _last) / delta
	moved.y = 0.0
	_vel = _vel.lerp(moved, minf(1.0, delta * 12.0))
	_spin = lerpf(_spin, angle_difference(_last_yaw, yaw) / delta, minf(1.0, delta * 12.0))
	_last = at.origin
	_last_yaw = yaw
	var inv := at.affine_inverse()
	var local_vel: Vector3 = inv.basis * _vel
	var pace := clampf(local_vel.length() / 1.3, 0.0, 1.5)

	if air >= 0.0:
		_air = true
		for leg in legs:
			leg.t = -1.0
			var front := signf(leg.home.z)
			var hop := sin(air * PI)
			# Front legs reach for the target, back legs trail and then tuck under.
			var reach := Vector3(leg.out.x * 0.15, 0.0, 0.45 if front > 0.0 else -0.4 * (1.0 - air))
			var lift := (0.45 if front > 0.0 else 0.2) * hop
			var want: Vector3 = at * (leg.home + reach * hop + Vector3.UP * lift)
			leg.foot = leg.foot.lerp(want, minf(1.0, delta * 30.0))
	else:
		if _air:
			_air = false
			_drop_v = -3.2
			for leg in legs:
				leg.foot = at * (leg.home + leg.out * 0.12)
				leg.t = -1.0
			_vel = Vector3.ZERO
			local_vel = Vector3.ZERO
			pace = 0.0
		_walk(delta, at, size, crouch)

	# The body rides on its legs.
	var push := Vector3.ZERO
	for leg in legs:
		if leg.t >= 0.0:
			push += leg.out * sin(leg.t * PI)
	_sway = _sway.lerp(push, minf(1.0, delta * 14.0))
	_drop_v += (-_drop * 160.0 - _drop_v * 14.0) * minf(delta, 0.033)
	_drop += _drop_v * minf(delta, 0.033)
	var want_lean := Vector3(local_vel.z * 0.07, 0.0, -local_vel.x * 0.08 - clampf(_spin, -4.0, 4.0) * 0.035 * pace)
	_lean = _lean.lerp(want_lean, minf(1.0, delta * 6.0))
	var lift := _sway.length()
	var offset := Vector3(0.0, -0.05 * minf(pace, 1.0) + lift * 0.07 + _drop + sin(_time * 2.6) * 0.015, 0.0)
	offset -= _sway * 0.05
	var turn := _lean + Vector3(_sway.z * 0.07, 0.0, -_sway.x * 0.08)
	offset += Vector3(sin(_time * 70.0) * 0.012 * crouch, -0.24 * crouch, -0.14 * crouch)
	turn.x -= 0.14 * crouch
	if air >= 0.0:
		turn = Vector3(lerpf(-0.3, 0.22, air), 0.0, 0.0)
		offset = Vector3(0.0, 0.08 * sin(air * PI), 0.06)
	_hull.transform = Transform3D(Basis.from_euler(turn), _rest + offset)
	var into := (at * _hull.transform).affine_inverse()
	for leg in legs:
		_bend(leg, into * leg.foot)

	var pulse := 0.9 + 0.1 * sin(_time * 3.2) + 0.04 * sin(_time * 11.0)
	var heat := maxf(crouch, 0.6 if air >= 0.0 else 0.0)
	_rig._shade("pulse", pulse)
	_rig._shade("ground", ground)
	_halos.set_shader_parameter("strength", (0.2 + 0.2 * heat) * pulse)
	_pools.set_shader_parameter("strength", (0.11 + 0.06 * heat) * pulse)
	_beam.set_shader_parameter("strength", (0.24 + 0.2 * heat) * pulse)
	var flat := Basis(Vector3.UP, yaw).scaled(Vector3.ONE * size)
	var base := Vector3(at.origin.x, ground + 0.03, at.origin.z)
	_under.global_transform = Transform3D(flat, base)
	_ahead.global_transform = Transform3D(flat, base + flat * Vector3(0.0, 0.0, 2.1))
	for leg in legs:
		var high := clampf((leg.foot.y - ground) / (0.5 * size), 0.0, 1.0)
		var s := size * (1.0 - high * 0.7)
		leg.pool.global_transform = Transform3D(Basis.from_scale(Vector3.ONE * maxf(s, 0.01)), Vector3(leg.foot.x, ground + 0.03, leg.foot.z))

func _home(leg: Leg, at: Transform3D, crouch: float) -> Vector3:
	return at * (leg.home + leg.out * 0.14 * crouch)

func _target(leg: Leg, at: Transform3D, size: float, crouch: float, ahead: float) -> Vector3:
	var home := _home(leg, at, crouch)
	var lead := _vel * ahead
	var off := (home - at.origin).rotated(Vector3.UP, clampf(_spin * ahead, -0.6, 0.6))
	var to := at.origin + off + lead
	var stray := to - home
	if stray.length() > REACH * 1.3 * size:
		to = home + stray.normalized() * REACH * 1.3 * size
	to.y = home.y
	return to

func _walk(delta: float, at: Transform3D, size: float, crouch: float) -> void:
	var speed := _vel.length() / size
	var time := clampf(STEP_TIME * 1.3 / maxf(speed + absf(_spin) * 0.5, 0.8), 0.11, 0.26)
	var moving := speed > 0.15 or absf(_spin) > 0.3
	var busy := [false, false]
	var worst := [0.0, 0.0]
	for i in 4:
		var leg := legs[i]
		if leg.t >= 0.0:
			leg.t += delta / leg.time
			if leg.t < 0.6 and moving:
				leg.to = _target(leg, at, size, crouch, (1.0 - leg.t) * leg.time + 0.2)
			if leg.t >= 1.0:
				leg.t = -1.0
				leg.foot = leg.to
				_drop_v -= 0.25
			else:
				busy[PAIR[i]] = true
				var k := leg.t * leg.t * (3.0 - 2.0 * leg.t)
				leg.foot = leg.from.lerp(leg.to, k)
				leg.foot.y += sin(pow(leg.t, 0.8) * PI) * STEP_LIFT * size
				continue
		worst[PAIR[i]] = maxf(worst[PAIR[i]], leg.foot.distance_to(_home(leg, at, crouch)) / size)
	var limit := REACH if moving else 0.14
	for p in [_next, 1 - _next]:
		if busy[p]:
			continue
		# One pair at a time, unless a foot is left far behind.
		if (worst[p] > limit and not busy[1 - p]) or worst[p] > REACH * 2.0:
			for i in 4:
				if PAIR[i] == p:
					_lift(legs[i], at, size, crouch, time)
			busy[p] = true
			_next = 1 - p
	# Standing still, it shifts a foot now and then.
	if not moving and crouch < 0.05 and not busy[0] and not busy[1]:
		_idle -= delta
		if _idle <= 0.0:
			_idle = randf_range(0.8, 2.2)
			var leg := legs[randi() % 4]
			_lift(leg, at, size, crouch, 0.22)
			leg.to += (at.basis * Vector3(randf_range(-0.07, 0.07), 0.0, randf_range(-0.07, 0.07)))

func _lift(leg: Leg, at: Transform3D, size: float, crouch: float, time: float) -> void:
	leg.from = leg.foot
	leg.time = time
	leg.to = _target(leg, at, size, crouch, time + 0.2)
	leg.t = 0.0

## Two-bone reach from the hip to a point in the hull's space.
func _bend(leg: Leg, target: Vector3) -> void:
	var v := target - leg.hip
	var flat := Vector3(v.x, 0.0, v.z)
	var out := flat.normalized() if flat.length() > 0.05 else leg.out
	var d := clampf(v.length(), absf(leg.l2 - leg.l1) + 0.15, (leg.l1 + leg.l2) * 0.98)
	var aim := atan2(v.y, flat.length())
	var open := acos(clampf((leg.l1 * leg.l1 + d * d - leg.l2 * leg.l2) / (2.0 * leg.l1 * d), -1.0, 1.0))
	var a1 := aim + open
	var knee := Vector2(cos(a1), sin(a1)) * leg.l1
	var foot := Vector2(cos(aim), sin(aim)) * d
	var a2 := (foot - knee).angle()
	var frame := _frame(out)
	var upper := frame * Basis(Vector3.BACK, a1 - leg.a1) * leg.frame.inverse()
	var lower := frame * Basis(Vector3.BACK, a2 - leg.a2) * leg.frame.inverse()
	leg.upper.transform = Transform3D(upper, leg.hip)
	leg.shin.basis = upper.inverse() * lower

func die() -> void:
	_halos.set_shader_parameter("strength", 0.0)
	for pool in _floor:
		pool.visible = false
