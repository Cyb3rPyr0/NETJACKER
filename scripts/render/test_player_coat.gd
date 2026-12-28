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
const SHAPE: Array[float] = [320.0, 220.0, 165.0, 140.0]
## Share of the wearer's own movement each link follows at once. The rest arrives as swing.
const CARRY: Array[float] = [0.85, 0.75, 0.66, 0.60]
## Air drag. It trails the coat behind a run and decides how long it swings after a stop.
const AIR: float = 3.6
## Wind faster than this does not lift the coat any further, in metres per second.
const MOST_WIND: float = 7.5
## Friction against the wearer's own movement.
const FRICTION: float = 3.0
const FLUTTER: float = 0.12
const BREEZE: float = 0.10
## How far neighbouring strips may close up or spread, against their tailored distance.
const NARROW: float = 0.65
const WIDE: float = 1.3
## Cosine of the sharpest fold between two links.
const FOLD: float = 0.82
const MOST_SPEED: float = 9.0
const FLOOR: float = 0.035

const LEG_BONES: Array[String] = ["thigh.L", "shin.L", "foot.L", "toe.L", "thigh.R", "shin.R", "foot.R", "toe.R"]
const LEG_RADIUS: Array[float] = [44.0, 38.0, 36.0]
## Extra room for the pouch strapped to the right thigh, under the right front strip.
const POUCH: float = 11.0
const POUCH_PART: int = 3
const PIN_PUSH: float = 42.0
## Forearm and hand. The hand line runs from the wrist to the fingertips.
const ARM_RADIUS: Array[float] = [26.0, 27.0]
## How far the drawn folds stand out from a strip and from the line between two strips.
const BULGE: Array[float] = [7.0, 18.0]
const HAND_REACH: float = 52.0
## The arms only meet the coat below this height over the hips, in metres.
const ARM_TOP: float = 0.16
## Contact is tested on every strip and halfway between neighbours, at the middle and the end of each link.
const CONTACT_PASSES: int = 3

var _skeleton: Skeleton3D
var _hips: int
var _legs: Array[int] = []
var _hands: Array[int] = []
var _forearms: Array[int] = []
var _hand_out: Array[Vector3] = []
var _bones: PackedInt32Array = []
var _pins: PackedVector3Array = []
var _shape: PackedVector3Array = []
var _length: PackedFloat32Array = []
var _spacing: PackedFloat32Array = []
var _outward: PackedVector3Array = []
var _rest_basis: Array[Basis] = []
var _rest_along: PackedVector3Array = []
## Leg radius each contact may touch. Never more than its tailored gap, so standing still changes nothing.
var _gap: PackedFloat32Array = []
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
		_forearms.append(skeleton.find_bone("fore." + side))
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
	for column in COLUMNS:
		for part in 6:
			_pin_gap.append(_leg_gap(_pins[column], legs, part) + _pouch(column * 2, part))
	_hang = _pins.duplicate()
	for i in POINTS:
		_spacing.append(_shape[i].distance_to(_shape[i + LINKS]) if i + LINKS < POINTS else 0.0)
	for half in COLUMNS * 2 - 1:
		for link in LINKS:
			for middle in 2:
				for part in 6:
					_gap.append(_leg_gap(_contact(_shape, _pins, half, link, middle == 0), legs, part) + _pouch(half, part))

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
	var arms: PackedVector3Array = []
	for i in 2:
		var hand: Transform3D = world * _skeleton.get_bone_global_pose(_hands[i])
		arms.append(world * _skeleton.get_bone_global_pose(_forearms[i]).origin)
		arms.append(hand.origin)
		arms.append(hand.origin + hand.basis * _hand_out[i] * HAND_REACH * PX)

	var steps: int = clampi(roundi(delta / STEP), 1, MAX_STEPS)
	var part: float = delta / steps
	for step in steps:
		var share: float = float(step + 1) / steps
		var legs_now: PackedVector3Array = []
		for i in legs.size():
			legs_now.append(_legs_before[i].lerp(legs[i], share))
		var hips_now: Transform3D = _hips_before.interpolate_with(hips, share)
		_carry(hips_now * _hips_before.interpolate_with(hips, float(step) / steps).affine_inverse())
		_step(part, hips_now, legs_now, arms, travel, (hips.origin - _hips_before.origin) / delta, step == steps - 1)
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

func _carry(moved: Transform3D) -> void:
	for i in POINTS:
		_at[i] = _at[i].lerp(moved * _at[i], CARRY[i % LINKS])

func _step(delta: float, hips: Transform3D, legs: PackedVector3Array, arms: PackedVector3Array, travel: float, carried: Vector3, last: bool) -> void:
	var before: PackedVector3Array = _at.duplicate()
	var keep: float = exp(-(AIR + FRICTION) * delta)
	var tops: PackedVector3Array = []
	for column in COLUMNS:
		var pin: Vector3 = hips * _pins[column]
		var pushed: Vector3 = _clear_legs(pin, hips.basis * _outward[column], legs, column, column, _pin_gap) - pin
		tops.append(pin + pushed.limit_length(PIN_PUSH * PX))
	carried -= carried.limit_length(MOST_WIND) * AIR / (AIR + FRICTION)
	var gust: float = BREEZE + travel * FLUTTER
	_wave += delta * (2.0 + travel * 2.1)
	for column in COLUMNS:
		var out: Vector3 = hips.basis * _outward[column]
		for link in LINKS:
			var i: int = column * LINKS + link
			var wave: float = _wave - link * 1.15 + column * 2.1
			var wind: Vector3 = (out * sin(wave) + Vector3(0.0, 0.5 * sin(wave * 0.73 + 1.0), 0.0)) * gust * (0.25 + 0.15 * link)
			var drift: Vector3 = wind * AIR / (AIR + FRICTION) + carried
			var speed: Vector3 = _speed[i] + (hips * _shape[i] - _at[i]) * SHAPE[link] * delta
			_at[i] += (drift + (speed - drift) * keep) * delta

	_keep_spacing()
	_keep_length(hips, tops)
	var swung: PackedVector3Array = _at.duplicate()
	for contact_pass in (CONTACT_PASSES if last else 1):
		_clear_body(hips, tops, legs, arms)
		_keep_length(hips, tops)
	var home: Transform3D = hips.affine_inverse()
	for column in COLUMNS:
		_hang[column] = home * tops[column]
	for i in POINTS:
		# A leg moves the cloth aside but never throws it, so the hem only swings with the wearer.
		var speed: Vector3 = (swung[i] - before[i]) / delta
		var push: Vector3 = _at[i] - swung[i]
		if push.length_squared() > 0.000001:
			push = push.normalized()
			speed -= push * minf(speed.dot(push), 0.0)
		_speed[i] = speed.limit_length(MOST_SPEED)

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

func _keep_length(hips: Transform3D, tops: PackedVector3Array) -> void:
	for column in COLUMNS:
		var top: Vector3 = tops[column]
		var along: Vector3 = hips.basis * _rest_along[column * LINKS]
		for link in LINKS:
			var i: int = column * LINKS + link
			along = _limit_fold((_at[i] - top).normalized(), along)
			var point: Vector3 = top + along * _length[i]
			if point.y < FLOOR:
				point.y = FLOOR
				along = (point - top).normalized()
				point = top + along * _length[i]
			_at[i] = point
			top = point

## A spot on the cloth. Even halves lie on a strip, odd ones halfway to the next strip.
func _contact(points: PackedVector3Array, tops: PackedVector3Array, half: int, link: int, middle: bool) -> Vector3:
	var column: int = half / 2
	var i: int = column * LINKS + link
	var spot: Vector3 = points[i]
	if middle:
		spot = (spot + (points[i - 1] if link > 0 else tops[column])) * 0.5
	if half % 2 == 0:
		return spot
	return (spot + _contact(points, tops, half + 1, link, middle)) * 0.5

## Moves the cloth off the arms, then off the legs, from the hips down.
func _clear_body(hips: Transform3D, tops: PackedVector3Array, legs: PackedVector3Array, arms: PackedVector3Array) -> void:
	for half in COLUMNS * 2 - 1:
		var column: int = half / 2
		var i: int = column * LINKS
		var out: Vector3 = hips.basis * _outward[column]
		if half % 2 == 1:
			out = (out + hips.basis * _outward[column + 1]).normalized()
		for link in LINKS:
			for end in 2:
				var spot: Vector3 = _contact(_at, tops, half, link, end == 0)
				var clear: Vector3 = _clear_arms(spot, out, arms, hips.origin.y + ARM_TOP, BULGE[half % 2] * PX)
				clear = _clear_legs(clear, out, legs, column if half % 2 == 0 or column >= 3 else column + 1, (half * LINKS + link) * 2 + end, _gap)
				if clear == spot:
					continue
				var fix: Vector3 = clear - spot
				_at[i + link] += fix
				if end == 0 and link > 0:
					_at[i + link - 1] += fix
				if half % 2 == 1:
					_at[i + LINKS + link] += fix
					if end == 0 and link > 0:
						_at[i + LINKS + link - 1] += fix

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

## The arms hang outside the coat, so they always press it inwards.
func _clear_arms(point: Vector3, out: Vector3, arms: PackedVector3Array, top: float, bulge: float) -> Vector3:
	point += out * bulge
	for i in [0, 1, 3, 4]:
		if minf(arms[i].y, arms[i + 1].y) > top:
			continue
		var near: Vector3 = Geometry3D.get_closest_point_to_segment(point, arms[i], arms[i + 1])
		var away: Vector3 = point - near
		var gap: float = ARM_RADIUS[i % 3] * PX
		if away.length_squared() >= gap * gap:
			continue
		away -= out * maxf(away.dot(out), 0.0) * 2.0
		point = near + (away - out * gap * 0.35).normalized() * gap
	return point - out * bulge

func _pouch(half: int, part: int) -> float:
	return POUCH * PX if part == POUCH_PART and half >= COLUMNS * 2 - 3 else 0.0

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
