extends RefCounted
## Assembly Plant enemies built from the player's own robot parts.
## Part files are only read. The player model is not changed.

const Parts := preload("res://scripts/render/robot/robot_parts.gd")
const Toon := preload("res://scripts/render/test_toon.gd")
const Paint := preload("res://scripts/render/paint.gd")

const SHOULDER := {"L": Vector3(0.242, 1.184, -0.017), "R": Vector3(-0.242, 1.184, -0.017)}
const HIP := {"L": Vector3(0.097, 0.744, 0.028), "R": Vector3(-0.097, 0.744, 0.028)}
const HAND := ["hand", "f0a", "f0b", "f1a", "f1b", "f2a", "f2b", "f3a", "f3b", "tha", "thb"]

static func build(id: String) -> Node3D:
	var root := Node3D.new()
	root.name = "Model"
	match id:
		"plant-reject":
			_reject(root)
		"plant-blank":
			_blank(root)
		"plant-head":
			_head_drone(root)
		"plant-press":
			_press(root)
	_ride_hull(root)
	return root

static func _reject(root: Node3D) -> void:
	# Finished frame, head knocked crooked, right arm snapped at the elbow, pistol in the left hand.
	_body(root, "frame", "frame", true, Vector3(0.16, 0.0, 0.55))
	_hat(root, "hard_hat")
	_arm(root, "L", "frame", "frame", true, true)
	_arm(root, "R", "frame", "", false, true)
	_leg(root, "L", "frame", "frame")
	_leg(root, "R", "frame", "frame")
	_gun(root)

static func _blank(root: Node3D) -> void:
	# Chest stays on so the arms meet the shoulders. Scanner head, no eyes, one hand gone, mismatched legs.
	_body(root, "frame", "scanner_dome", false, Vector3(-0.06, 0.0, -0.28))
	_arm(root, "L", "welder_arms", "", false, true)
	_arm(root, "R", "frame", "claw_hands", true, true)
	_leg(root, "L", "frame", "frame")
	_leg(root, "R", "piston_legs", "weighted_boots")

static func _head_drone(root: Node3D) -> void:
	# Flying chest wearing the frame head. The arms stay out as pods. No legs.
	var hull := _one(root, "chest", "frame", "chest")
	hull.name = "hull"
	_attach(root, root, "core", "frame", ["hips", "spine", "neck"], "")
	var head := _pivot(root, "head0", Vector3(0.0, 1.357, 0.028))
	_attach(root, head, "head", "frame", ["head"], "")
	_attach(root, head, "eyes", "frame", ["head"], "")
	_pod(root, "L")
	_pod(root, "R")
	root.position.y = 0.42

static func _press(root: Node3D) -> void:
	_body(root, "bulwark_plating", "frame", true, Vector3(0.0, 0.0, 0.0))
	_hat(root, "hard_hat")
	_arm(root, "L", "gorilla_arms", "frame", true, true)
	_arm(root, "R", "gorilla_arms", "frame", true, true)
	_leg(root, "L", "hydraulic_legs", "weighted_boots")
	_leg(root, "R", "hydraulic_legs", "weighted_boots")
	# Ram plate is the bulwark chest, flattened and seated on the front of the torso.
	var lift := _pivot(root, "lift", Vector3(0.0, 1.22, 0.0))
	var shoe := _copy("chest", "bulwark_plating", "chest")
	shoe.name = "shoe"
	var centre := Vector3(0.0, 1.20, -0.02)
	var squash := Basis.from_scale(Vector3(0.92, 0.34, 0.62))
	shoe.transform = Transform3D(squash, centre - squash * centre + Vector3(0.0, -0.02, 0.20))
	shoe.transform = lift.transform.affine_inverse() * shoe.transform
	lift.add_child(shoe)

static func _body(root: Node3D, chest_id: String, head_id: String, eyes: bool, tilt: Vector3) -> void:
	var hull := _one(root, "chest", chest_id, "chest")
	hull.name = "hull"
	_attach(root, root, "core", "frame", ["hips", "spine", "neck"], "")
	var head := _pivot(root, "head0", Vector3(0.0, 1.357, 0.028))
	var crook := Node3D.new()
	crook.name = "tilt"
	crook.rotation = tilt
	head.add_child(crook)
	_attach(root, crook, "head", head_id, ["head"], "")
	if eyes:
		_attach(root, crook, "eyes", "frame", ["head"], "")

static func _hat(root: Node3D, hat_id: String) -> void:
	var head: Node3D = root.get_node("head0/tilt")
	_attach(root, head, "hat", hat_id, ["head"], "")

static func _arm(root: Node3D, side: String, arm_id: String, hand_id: String, hand: bool, hang: bool) -> void:
	var pivot := _pivot(root, "arm_" + side.to_lower(), SHOULDER[side])
	var pieces: Array = ["upper_" + side]
	if hand or hand_id != "" or arm_id != "":
		# A missing hand still keeps the forearm. A snapped arm keeps only the upper arm.
		if hand or hand_id == "":
			pieces.append("fore_" + side)
	if not hand and hand_id == "" and arm_id == "frame" and side == "R":
		pieces = ["upper_" + side]
	_attach(root, pivot, "arms", arm_id, pieces, side if hang else "")
	if hand:
		var names: Array = []
		for piece in HAND:
			names.append(piece + "_" + side)
		_attach(root, pivot, "hands", hand_id, names, side if hang else "")

static func _pod(root: Node3D, side: String) -> void:
	var pivot := _pivot(root, "pod_" + side.to_lower(), SHOULDER[side])
	_attach(root, pivot, "arms", "frame", ["upper_" + side, "fore_" + side], "")
	var names: Array = []
	for piece in HAND:
		names.append(piece + "_" + side)
	_attach(root, pivot, "hands", "frame", names, "")

static func _leg(root: Node3D, side: String, leg_id: String, foot_id: String) -> void:
	var pivot := _pivot(root, "leg_" + side.to_lower(), HIP[side])
	_attach(root, pivot, "legs", leg_id, ["thigh_" + side, "shin_" + side], "")
	_attach(root, pivot, "feet", foot_id, ["foot_" + side, "toe_" + side], "")

static func _gun(root: Node3D) -> void:
	var arm: Node3D = root.get_node("arm_l")
	var packed: PackedScene = load("res://assets/models/weapons/pistol.glb")
	var scene: Node = packed.instantiate()
	var src: MeshInstance3D = scene.find_children("*", "MeshInstance3D", true, false)[0]
	var gun := MeshInstance3D.new()
	# Not named gun: the rig resets a part called gun back to a zero turn.
	gun.name = "pistol"
	gun.mesh = src.mesh
	scene.free()
	gun.layers = Toon.DRAW_LAYER
	# Grip sits in the left palm. The barrel points forward, along +Z.
	# The pistol barrel is authored along -Z. Turn it to face +Z, then hang it with the arm.
	var rest := Transform3D(Basis(Vector3.UP, PI), Vector3(0.745, 1.155, 0.04))
	gun.transform = _hang("L") * rest
	gun.transform = arm.transform.affine_inverse() * gun.transform
	_paint_gun(gun)
	arm.add_child(gun)

static func _paint_gun(gun: MeshInstance3D) -> void:
	var tones := {
		"gun": Paint.ramp(Paint.colour("body", "frame")),
		"gunlight": Paint.ramp(Paint.colour("body", "light")),
		"polymer": Paint.ramp(Paint.colour("body", "secondary")),
		"metal": Paint.ramp(Paint.colour("body", "joints")),
		"dark": Paint.ramp(Paint.colour("body", "frame")),
	}
	for s in gun.mesh.get_surface_count():
		var mat := gun.mesh.surface_get_material(s)
		var key := mat.resource_name if mat != null else "metal"
		var paint: ShaderMaterial = Toon._material(key, 1.0, tones)
		var outline := ShaderMaterial.new()
		outline.shader = Toon.OUTLINE
		outline.set_shader_parameter("width", 0.007)
		paint.next_pass = outline
		gun.set_surface_override_material(s, paint)

static func _ride_hull(root: Node3D) -> void:
	var hull: Node3D = root.get_node_or_null("hull")
	if hull == null:
		return
	for child in root.get_children():
		if child == hull:
			continue
		root.remove_child(child)
		hull.add_child(child)

static func _pivot(root: Node3D, label: String, at: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = label
	node.mesh = ArrayMesh.new()
	node.position = at
	root.add_child(node)
	return node

static func _one(root: Node3D, slot: String, id: String, piece: String) -> MeshInstance3D:
	var made := _copy(slot, id, piece)
	root.add_child(made)
	return made

static func _attach(root: Node3D, host: Node3D, slot: String, id: String, names: Array, hang_side: String) -> void:
	if id == "":
		return
	var host_xf := _root_xform(root, host)
	for piece in names:
		var made := _copy(slot, id, str(piece))
		if made == null:
			continue
		if hang_side != "":
			made.transform = _hang(hang_side) * made.transform
		made.transform = host_xf.affine_inverse() * made.transform
		host.add_child(made)

static func _root_xform(root: Node3D, node: Node3D) -> Transform3D:
	var xf := Transform3D.IDENTITY
	var walk: Node = node
	while walk != null and walk != root:
		xf = (walk as Node3D).transform * xf
		walk = walk.get_parent()
	return xf

static func _hang(side: String) -> Transform3D:
	var shoulder: Vector3 = SHOULDER[side]
	var basis := Basis(Vector3(0.0, 0.0, 1.0), -PI * 0.5 if side == "L" else PI * 0.5)
	return Transform3D(basis, shoulder - basis * shoulder)

static func _copy(slot: String, id: String, piece: String) -> MeshInstance3D:
	var path := Parts.path(slot, id)
	if not ResourceLoader.exists(path):
		return null
	var scene: Node = (load(path) as PackedScene).instantiate()
	var found: MeshInstance3D = null
	for node in scene.find_children("*", "MeshInstance3D", true, false):
		if str(node.name) == piece:
			found = node
			break
	if found == null:
		scene.free()
		return null
	var drawn := MeshInstance3D.new()
	# Keep part names off the rig's animated names, such as head and gun.
	drawn.name = "part_" + slot + "_" + piece
	drawn.mesh = found.mesh
	drawn.transform = _scene_xform(scene, found)
	drawn.layers = Toon.DRAW_LAYER
	_paint(drawn, slot, id)
	scene.free()
	return drawn

static func _scene_xform(scene: Node, piece: Node3D) -> Transform3D:
	var xf := Transform3D.IDENTITY
	var walk: Node = piece
	while walk != null and walk != scene:
		xf = (walk as Node3D).transform * xf
		walk = walk.get_parent()
	return xf

static func _paint(drawn: MeshInstance3D, slot: String, id: String) -> void:
	var tones: Dictionary = Parts.tones(slot, id)
	for s in drawn.mesh.get_surface_count():
		var mat := drawn.mesh.surface_get_material(s)
		var key := mat.resource_name if mat != null else "shell"
		var paint: ShaderMaterial = Toon._material(key, 1.0, tones)
		var outline := ShaderMaterial.new()
		outline.shader = Toon.OUTLINE
		outline.set_shader_parameter("width", 0.007)
		paint.next_pass = outline
		drawn.set_surface_override_material(s, paint)
