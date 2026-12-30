extends RefCounted
## Holds the skeleton in the shape of a vending machine. The torso stays rigid,
## and the head, arms and legs move out to sit on the cabinet's faces.

const Toon := preload("res://scripts/render/test_toon.gd")
const Parts := preload("res://scripts/render/robot/robot_parts.gd")
const ID := "vending_machine"
## How far each limb moves out from its usual place, in model units.
const SHOULDER := 0.24
const NECK := 0.34
const HIP := 0.12
## Where snacks leave the dispenser, in model units.
const SLOT := Vector3(-0.09, 0.77, 0.3)
const RIGID: Array[String] = ["hips", "spine", "chest", "clav.L", "clav.R"]
const MOVED: Dictionary = {
	"upper.L": Vector3(SHOULDER, 0, 0), "upper.R": Vector3(-SHOULDER, 0, 0),
	"neck": Vector3(0, NECK, 0),
	"thigh.L": Vector3(HIP, 0, 0), "thigh.R": Vector3(-HIP, 0, 0),
}

var strut: MeshInstance3D
var _skeleton: Skeleton3D
var _clean: Dictionary = {}
var _time := 0.0
var _walk := 0.0
var _kick := 0.0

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
	strut.material_override = Toon.single("steel", 1.0, 0.0, Parts.TONES)
	strut.layers = Toon.DRAW_LAYER
	strut.visible = false
	skeleton.add_child(strut)

func free_up() -> void:
	release()
	strut.queue_free()

func release() -> void:
	for bone: int in _clean:
		_skeleton.set_bone_pose(bone, _clean[bone])
	_clean.clear()

## A jolt of the cabinet as it throws a snack.
func kick() -> void:
	_kick = 1.0

## Call after the clip advances and before the arms take the weapon.
func advance(delta: float, speed: float, crawls: bool) -> void:
	_time += delta * (4.0 + speed * 1.6)
	_walk = move_toward(_walk, clampf(speed / 5.0, 0.0, 1.0), delta * 6.0)
	_kick = move_toward(_kick, 0.0, delta * 5.0)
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
			rest.basis = Basis(Vector3.RIGHT, -0.12 * _kick) * rest.basis
		_skeleton.set_bone_pose(bone, rest)
	var frame := _skeleton.get_bone_global_pose(_skeleton.find_bone("chest")).basis
	for b: String in MOVED:
		var bone := _skeleton.find_bone(b)
		_clean[bone] = _skeleton.get_bone_pose(bone)
		var parent := _skeleton.get_bone_global_pose(_skeleton.get_bone_parent(bone))
		var at := _skeleton.get_bone_global_pose(bone).origin + frame * (MOVED[b] as Vector3)
		_skeleton.set_bone_pose_position(bone, parent.affine_inverse() * at)
