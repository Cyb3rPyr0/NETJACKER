extends RefCounted
## Moves the coat skirt as cloth. Seven strips of four links hang from the hips in world space,
## so running, turning, dashing and stopping all drag, swing and settle them.
## The strips are kept outside the legs and out of the hands, then drive the coat bones.

const PX: float = 1.8 / 520.0
const STRIPS: Array[String] = ["cF%d.L", "cS%d.L", "cK%d.L", "cB%d", "cK%d.R", "cS%d.R", "cF%d.R"]
const COLUMNS: int = 7
const LINKS: int = 4
const POINTS: int = COLUMNS * LINKS
const STEP: float = 1.0 / 120.0
const MAX_STEPS: int = 4
const TELEPORT: float = 0.8

## Pull back to the tailored shape, per link from the hips down. Lower is looser.
const SHAPE: Array[float] = [320.0, 190.0, 125.0, 100.0]
## Air drag. It trails the coat behind a run and decides how long it swings after a stop.
const AIR: float = 4.2
## Friction against the wearer's own movement.
const FRICTION: float = 1.2
const FLUTTER: float = 0.36
const BREEZE: float = 0.22
## How far neighbouring strips may close up or spread, against their tailored distance.
const NARROW: float = 0.65
const WIDE: float = 1.3
## Cosine of the sharpest fold between two links.
const FOLD: float = 0.78
const FLOOR: float = 0.035

const LEG_BONES: Array[String] = ["thigh.L", "shin.L", "foot.L", "toe.L", "thigh.R", "shin.R", "foot.R", "toe.R"]
const LEG_RADIUS: Array[float] = [40.0, 35.0, 34.0]
const PIN_PUSH: float = 26.0
const HAND_RADIUS: float = 32.0
const HAND_REACH: float = 52.0

var _skeleton: Skeleton3D
var _hips: int
var _legs: Array[int] = []
var _hands: Array[int] = []
var _hand_out: Array[Vector3] = []
var _bones: PackedInt32Array = []
var _pins: PackedVector3Array = []
var _shape: PackedVector3Array = []
var _length: PackedFloat32Array = []
var _spacing: PackedFloat32Array = []
var _outward: PackedVector3Array = []
var _rest_basis: Array[Basis] = []
var _rest_along: PackedVector3Array = []
## Leg radius each point may touch. Never more than its tailored gap, so standing still changes nothing.
var _gap: PackedFloat32Array = []
var _between_gap: PackedFloat32Array = []
var _pin_gap: PackedFloat32Array = []
## Where the strips hang from right now. A raised thigh pushes them out.
var _hang: PackedVector3Array = []

var _at: PackedVector3Array = []
var _speed: PackedVector3Array = []
var _hips_before: Transform3D
var _legs_before: PackedVector3Array = []
var _wave: float = 0.0
var _ready: bool = false

func _init(skeleton: Skeleton3D) -> void:
	_skeleton = skeleton
	_hips = skeleton.find_bone("hips")
	for bone in LEG_BONES:
		_legs.append(skeleton.find_bone(bone))
	for side in ["L", "R"]:
		_hands.append(skeleton.find_bone("hand." + side))
		_hand_out.append(skeleton.get_bone_global_rest(_hands[-1]).basis.inverse() * Vector3(1.0 if side == "L" else -1.0, 0.0, 0.0))
	var home: Transform3D = skeleton.get_bone_global_rest(_hips).affine_inverse()
	for column in COLUMNS:
		var line: PackedVector3Array = []
		for link in LINKS:
			var bone: int = skeleton.find_bone(STRIPS[column] % (link + 1))
			var rest: Transform3D = home * skeleton.get_bone_global_rest(bone)
			_bones.append(bone)
			_rest_basis.append(rest.basis)
			line.append(rest.origin)
		line.append(line[LINKS - 1] * 2.0 - line[LINKS - 2])
		_pins.append(line[0])
		_outward.append(Vector3(line[LINKS].x, 0.0, line[LINKS].z).normalized())
		for link in LINKS:
			_shape.append(line[link + 1])
			_length.append(line[link].distance_to(line[link + 1]))
			_rest_along.append((line[link + 1] - line[link]).normalized())
	var legs: PackedVector3Array = []
	for bone in _legs:
		legs.append(home * skeleton.get_bone_global_rest(bone).origin)
	for pin in _pins:
		for part in 6:
			_pin_gap.append(_leg_gap(pin, legs, part))
	_hang = _pins.duplicate()
	for i in POINTS:
		_spacing.append(_shape[i].distance_to(_shape[i + LINKS]) if i + LINKS < POINTS else 0.0)
		for part in 6:
			_gap.append(_leg_gap(_shape[i], legs, part))
			_between_gap.append(_leg_gap((_shape[i] + _shape[i + LINKS]) * 0.5, legs, part) if i + LINKS < POINTS else 0.0)

func reset() -> void:
	_ready = false

## `travel` is ground speed in metres per second.
func advance(delta: float, travel: float) -> void:
	var world: Transform3D = _skeleton.global_transform
	var hips: Transform3D = world * _skeleton.get_bone_global_pose(_hips)
	var legs: PackedVector3Array = []
	for bone in _legs:
		legs.append(world * _skeleton.get_bone_global_pose(bone).origin)
	if not _ready:
		_place(hips, legs)
	var jump: Vector3 = hips.origin - _hips_before.origin
	if jump.length() > TELEPORT:
		for i in POINTS:
			_at[i] += jump
		for i in legs.size():
			_legs_before[i] += jump
		_hips_before.origin += jump
	var hands: PackedVector3Array = []
	for i in 2:
		var hand: Transform3D = world * _skeleton.get_bone_global_pose(_hands[i])
		hands.append(hand.origin)
		hands.append(hand.origin + hand.basis * _hand_out[i] * HAND_REACH * PX)

	var steps: int = clampi(roundi(delta / STEP), 1, MAX_STEPS)
	var part: float = delta / steps
	for step in steps:
		var share: float = float(step + 1) / steps
		var legs_now: PackedVector3Array = []
		for i in legs.size():
			legs_now.append(_legs_before[i].lerp(legs[i], share))
		_step(part, _hips_before.interpolate_with(hips, share), legs_now, hands, travel, (hips.origin - _hips_before.origin) / delta)
	_hips_before = hips
	_legs_before = legs
	_pose(hips)

func _place(hips: Transform3D, legs: PackedVector3Array) -> void:
	_at.resize(POINTS)
	_speed.resize(POINTS)
	_speed.fill(Vector3.ZERO)
	for i in POINTS:
		_at[i] = hips * _shape[i]
	_hips_before = hips
	_legs_before = legs
	_ready = true

func _step(delta: float, hips: Transform3D, legs: PackedVector3Array, hands: PackedVector3Array, travel: float, carried: Vector3) -> void:
	var before: PackedVector3Array = _at.duplicate()
	var keep: float = exp(-(AIR + FRICTION) * delta)
	var tops: PackedVector3Array = []
	for column in COLUMNS:
		var pin: Vector3 = hips * _pins[column]
		var pushed: Vector3 = _clear_legs(pin, hips.basis * _outward[column], legs, column, column, _pin_gap) - pin
		tops.append(pin + pushed.limit_length(PIN_PUSH * PX))
	var gust: float = BREEZE + travel * FLUTTER
	_wave += delta * (2.0 + travel * 2.1)
	for column in COLUMNS:
		var out: Vector3 = hips.basis * _outward[column]
		for link in LINKS:
			var i: int = column * LINKS + link
			var wave: float = _wave - link * 1.15 + column * 2.1
			var wind: Vector3 = (out * sin(wave) + Vector3(0.0, 0.5 * sin(wave * 0.73 + 1.0), 0.0)) * gust * (0.25 + 0.25 * link)
			var drift: Vector3 = (wind * AIR + carried * FRICTION) / (AIR + FRICTION)
			var speed: Vector3 = _speed[i] + (hips * _shape[i] - _at[i]) * SHAPE[link] * delta
			_at[i] += (drift + (speed - drift) * keep) * delta

	for pass_index in 2:
		_keep_spacing()
		for column in COLUMNS:
			var top: Vector3 = tops[column]
			var out: Vector3 = hips.basis * _outward[column]
			var along: Vector3 = hips.basis * _rest_along[column * LINKS]
			for link in LINKS:
				var i: int = column * LINKS + link
				var point: Vector3 = top + _limit_fold((_at[i] - top).normalized(), along) * _length[i]
				if pass_index == 1:
					point = _clear_hands(point, column, hands)
					point = _clear_legs(point, out, legs, column, i, _gap)
					point.y = maxf(point.y, FLOOR)
					point = top + (point - top).normalized() * _length[i]
				along = (point - top) / _length[i]
				_at[i] = point
				top = point
		if pass_index == 0:
			_clear_between(hips, legs)
	var home: Transform3D = hips.affine_inverse()
	for column in COLUMNS:
		_hang[column] = home * tops[column]
	for i in POINTS:
		_speed[i] = ((_at[i] - before[i]) / delta).limit_length(22.0)

func _limit_fold(along: Vector3, previous: Vector3) -> Vector3:
	var bend: float = along.dot(previous)
	if bend >= FOLD:
		return along
	var side: Vector3 = along - previous * bend
	if side.length_squared() < 0.000001:
		return previous
	return previous * FOLD + side.normalized() * sqrt(1.0 - FOLD * FOLD)

func _keep_spacing() -> void:
	for i in POINTS - LINKS:
		var across: Vector3 = _at[i + LINKS] - _at[i]
		var distance: float = across.length()
		var wanted: float = clampf(distance, _spacing[i] * NARROW, _spacing[i] * WIDE)
		if distance != wanted and distance > 0.0001:
			var fix: Vector3 = across * (0.5 * (distance - wanted) / distance)
			_at[i] += fix
			_at[i + LINKS] -= fix

## The cloth between two strips must clear the legs too.
func _clear_between(hips: Transform3D, legs: PackedVector3Array) -> void:
	for i in POINTS - LINKS:
		var column: int = i / LINKS
		var middle: Vector3 = (_at[i] + _at[i + LINKS]) * 0.5
		var out: Vector3 = (hips.basis * (_outward[column] + _outward[column + 1])).normalized()
		var fix: Vector3 = _clear_legs(middle, out, legs, column if column < 3 else column + 1, i, _between_gap) - middle
		_at[i] += fix
		_at[i + LINKS] += fix

## Front and side strips only meet their own leg. The back meets both.
func _clear_legs(point: Vector3, out: Vector3, legs: PackedVector3Array, column: int, index: int, gaps: PackedFloat32Array) -> Vector3:
	var first: int = 0 if column <= 4 else 3
	var last: int = 3 if column <= 1 else 6
	for part in range(first, last):
		var a: Vector3 = legs[part + part / 3]
		var b: Vector3 = legs[part + part / 3 + 1]
		var away: Vector3 = point - Geometry3D.get_closest_point_to_segment(point, a, b)
		var gap: float = gaps[index * 6 + part]
		var inside: float = away.dot(out)
		if away.length_squared() >= gap * gap:
			continue
		# Always leave on the outer side, even when the leg moved past the cloth.
		if inside < 0.0:
			away -= out * inside * 2.0
		away = (away + out * gap * 0.35).normalized()
		var near: Vector3 = Geometry3D.get_closest_point_to_segment(point, a, b)
		point = near + away * gap
	return point

func _clear_hands(point: Vector3, column: int, hands: PackedVector3Array) -> Vector3:
	if column == 3:
		return point
	var side: int = 0 if column < 3 else 2
	var hand: Vector3 = Geometry3D.get_closest_point_to_segment(point, hands[side], hands[side + 1])
	var away: Vector3 = point - hand
	var gap: float = HAND_RADIUS * PX
	if away.length_squared() >= gap * gap:
		return point
	return hand + away.normalized() * gap

func _leg_gap(point: Vector3, legs: PackedVector3Array, part: int) -> float:
	var start: int = part + part / 3
	var rest: float = point.distance_to(Geometry3D.get_closest_point_to_segment(point, legs[start], legs[start + 1]))
	return minf(LEG_RADIUS[part % 3] * PX, rest)

func _pose(hips: Transform3D) -> void:
	var home: Transform3D = hips.affine_inverse()
	for column in COLUMNS:
		var top: Vector3 = _hang[column]
		var parent: Basis = Basis.IDENTITY
		for link in LINKS:
			var i: int = column * LINKS + link
			var end: Vector3 = home * _at[i]
			var turned: Basis = Basis(Quaternion(_rest_along[i], (end - top).normalized())) * _rest_basis[i]
			if link == 0:
				_skeleton.set_bone_pose_position(_bones[i], top)
			_skeleton.set_bone_pose_rotation(_bones[i], (parent.inverse() * turned).get_rotation_quaternion())
			parent = turned
			top = end
