extends RefCounted
## Holds the skeleton in the shape of a vending machine. The torso stays rigid,
## and the head, arms and legs move out to sit on the cabinet's faces.

const Toon := preload("res://scripts/render/test_toon.gd")
const Parts := preload("res://scripts/render/robot/robot_parts.gd")
const Fx := preload("res://scripts/render/foes/foe_fx.gd")
const ID := "vending_machine"
## How far each limb moves out from its usual place, in model units.
const SHOULDER := 0.24
## Raises the head until it stands clear above the cabinet roof.
const NECK := 0.54
const HIP := 0.12
## Where snacks leave the dispenser, in model units.
const SLOT := Vector3(-0.09, 0.77, 0.3)
## The dispenser's flap hangs from this hinge and swings out and up.
const HINGE := Vector3(-0.09, 0.86, 0.295)
const FLAP := Vector2(0.46, 0.17)
## Seconds the flap takes to open before a snack leaves, and how long it stays open after.
const OPENING := 0.14
const HOLD := 0.4
const RIGID: Array[String] = ["hips", "spine", "chest", "clav.L", "clav.R"]
const MOVED: Dictionary = {
	"neck": Vector3(0, NECK, 0.16),
	"thigh.L": Vector3(HIP, 0, 0), "thigh.R": Vector3(-HIP, 0, 0),
}
## Shoulder balls sit in the side sockets. Extra reach is not added here, or the arms leave the rings.
const SOCKET: Dictionary = {
	"upper.L": Vector3(0.255, 0.012, 0.0),
	"upper.R": Vector3(-0.255, 0.012, 0.0),
}
const LEGS: Array[String] = ["thigh.L", "thigh.R", "shin.L", "shin.R", "foot.L", "foot.R", "toe.L", "toe.R"]
const ARM_BONES: Array[String] = ["upper.L", "fore.L", "hand.L", "upper.R", "fore.R", "hand.R"]

var strut: MeshInstance3D
var _skeleton: Skeleton3D
var _clean: Dictionary = {}
var _time := 0.0
var _walk := 0.0
var _kick := 0.0
## The dispenser in model space, following the chest.
var _bay := Node3D.new()
var _flap := Node3D.new()
var _glow: MeshInstance3D
var _open := 0.0
var _open_left := 0.0
var _wind := 0.0
var _bounce := 0.0
## Arm pose from standing still, so a walk does not swing the arms out of the sockets.
var _hang: Dictionary = {}

func _init(skeleton: Skeleton3D) -> void:
	_skeleton = skeleton
	strut = MeshInstance3D.new()
	var rod := CylinderMesh.new()
	rod.top_radius = 0.5
	rod.bottom_radius = 0.5
	rod.height = 1.0
	rod.radial_segments = 8
	rod.rings = 1
	strut.mesh = rod
	strut.material_override = Toon._material("steel", 1.0, Parts.tones("chest", ID))
	strut.layers = Toon.DRAW_LAYER
	strut.visible = false
	skeleton.add_child(strut)
	skeleton.add_child(_bay)
	_glow = Fx.bit(_bay, "box", Vector3(FLAP.x, FLAP.y, 0.004), Color.WHITE, Vector3(HINGE.x, HINGE.y - FLAP.y * 0.5, 0.283))
	_glow.visible = false
	_flap.position = HINGE
	_bay.add_child(_flap)
	_plate(Vector3(FLAP.x, FLAP.y, 0.02), Vector3(0, -FLAP.y * 0.5, 0), "steel")
	for i in 3:
		_plate(Vector3(FLAP.x - 0.08, 0.016, 0.01), Vector3(0, -0.035 - i * 0.035, 0.012), "frame")
	_plate(Vector3(FLAP.x - 0.06, 0.018, 0.01), Vector3(0, -FLAP.y + 0.025, 0.012), "cyan")
	_follow()

func _plate(size: Vector3, at: Vector3, tone: String) -> void:
	var box := BoxMesh.new()
	box.size = size
	var mesh := MeshInstance3D.new()
	mesh.mesh = box
	mesh.position = at
	mesh.material_override = Toon._material(tone, 1.0, Parts.tones("chest", ID))
	mesh.set_meta("tone", tone)
	mesh.layers = Toon.DRAW_LAYER
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flap.add_child(mesh)

func repaint() -> void:
	var tones := Parts.tones("chest", ID)
	strut.material_override = Toon._material("steel", 1.0, tones)
	for mesh: MeshInstance3D in _flap.get_children():
		mesh.material_override = Toon._material(mesh.get_meta("tone"), 1.0, tones)

func _follow() -> void:
	var bone := _skeleton.find_bone("chest")
	_bay.transform = _skeleton.get_bone_global_pose(bone) * _skeleton.get_bone_global_rest(bone).affine_inverse()

## Where a snack leaves the dispenser, in the world.
func mouth() -> Vector3:
	return _bay.global_transform * SLOT

func free_up() -> void:
	release()
	strut.queue_free()
	_bay.queue_free()

func release() -> void:
	for bone: int in _clean:
		_skeleton.set_bone_pose(bone, _clean[bone])
	_clean.clear()

## A jolt of the cabinet as it throws a snack.
func kick() -> void:
	_kick = 1.0
	_wind = 0.0
	_open = 1.0
	_bounce = 1.0
	_open_left = HOLD

## Winds up and swings the flap open, lit in the colour of the snack to come.
func open(colour: Color) -> void:
	_glow.material_override = Fx.mat(colour)
	_wind = 0.01
	_open_left = OPENING + HOLD

func _swing(delta: float) -> void:
	_open_left -= delta
	if _wind > 0.0:
		_wind = minf(_wind + delta / OPENING, 1.0) if _open_left > 0.0 else 0.0
	_open = move_toward(_open, 1.0 if _open_left > 0.0 else 0.0, delta * (12.0 if _open_left > 0.0 else 5.0))
	_bounce = move_toward(_bounce, 0.0, delta * 2.5)
	_flap.rotation.x = -(_open * 1.75 + sin(_bounce * 22.0) * 0.35 * _bounce)
	_glow.visible = _open > 0.05

## Call after the clip advances and before the arms take the weapon.
func advance(delta: float, speed: float, crawls: bool) -> void:
	_time += delta * (4.0 + speed * 1.6)
	_walk = move_toward(_walk, clampf(speed / 5.0, 0.0, 1.0), delta * 6.0)
	_kick = move_toward(_kick, 0.0, delta * 3.2)
	_swing(delta)
	if speed < 0.2:
		for b in ARM_BONES:
			_hang[b] = _skeleton.get_bone_pose_rotation(_skeleton.find_bone(b))
	elif not _hang.is_empty():
		for b in ARM_BONES:
			var bone := _skeleton.find_bone(b)
			var hung: Quaternion = _hang[b]
			_skeleton.set_bone_pose_rotation(bone, hung.slerp(_skeleton.get_bone_pose_rotation(bone), 0.2))
	for b in RIGID:
		var bone := _skeleton.find_bone(b)
		_clean[bone] = _skeleton.get_bone_pose(bone)
		var rest := _skeleton.get_bone_rest(bone)
		if b == "hips":
			var now: Transform3D = _clean[bone]
			if crawls:
				rest = now
			else:
				rest.origin.y = lerpf(rest.origin.y, now.origin.y, 0.5)
				rest.basis = Basis.from_euler(Vector3(0.06 * _walk, 0.0, sin(_time) * 0.07 * _walk))
			# Leans in and rattles as the flap opens, then rocks back hard and hops.
			var lean := 0.1 * _wind - 0.32 * _kick * _kick + 0.06 * sin((1.0 - _kick) * 14.0) * _kick
			rest.basis = Basis(Vector3.RIGHT, lean) * Basis(Vector3.BACK, sin(_time * 40.0) * 0.05 * _wind) * rest.basis
			rest.origin.y += sin((1.0 - _kick) * PI * 1.6) * 0.08 * _kick
		if b == "chest" and not crawls:
			# Lift the cabinet so a walking knee stays under it.
			rest.origin.y += 0.1
		_skeleton.set_bone_pose(bone, rest)
	var frame := _skeleton.get_bone_global_pose(_skeleton.find_bone("chest")).basis
	for b: String in MOVED:
		var bone := _skeleton.find_bone(b)
		_clean[bone] = _skeleton.get_bone_pose(bone)
		var parent := _skeleton.get_bone_global_pose(_skeleton.get_bone_parent(bone))
		var at := _skeleton.get_bone_global_pose(bone).origin + frame * (MOVED[b] as Vector3)
		_skeleton.set_bone_pose_position(bone, parent.affine_inverse() * at)
	# Keep each shoulder in its socket. The walk clip must not slide the arm off the cabinet.
	var chest := _skeleton.find_bone("chest")
	var chest_rest := _skeleton.get_bone_global_rest(chest)
	var chest_now := _skeleton.get_bone_global_pose(chest)
	for b: String in SOCKET:
		var bone := _skeleton.find_bone(b)
		_clean[bone] = _skeleton.get_bone_pose(bone)
		var local: Vector3 = chest_rest.affine_inverse() * (_skeleton.get_bone_global_rest(bone).origin + (SOCKET[b] as Vector3))
		var parent := _skeleton.get_bone_global_pose(_skeleton.get_bone_parent(bone))
		_skeleton.set_bone_pose_position(bone, parent.affine_inverse() * (chest_now * local))
	# A short stride keeps the knees under the cabinet instead of through it.
	if not crawls and _walk > 0.02:
		for b in LEGS:
			var bone := _skeleton.find_bone(b)
			# Thighs are already saved before they move out. Saving again would keep that move and the legs would walk off.
			if not _clean.has(bone):
				_clean[bone] = _skeleton.get_bone_pose(bone)
			var rest := _skeleton.get_bone_rest(bone).basis.get_rotation_quaternion()
			var swung := _skeleton.get_bone_pose_rotation(bone)
			_skeleton.set_bone_pose_rotation(bone, rest.slerp(swung, 0.38))
	_follow()
