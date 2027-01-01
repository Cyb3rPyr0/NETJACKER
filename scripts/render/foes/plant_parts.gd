extends RefCounted
## Assembly Plant enemies. Bodies are unique factory frames.
## The only player part used is the frame head, with its eyes. Player files are read, never written.

const Parts := preload("res://scripts/render/robot/robot_parts.gd")
const Toon := preload("res://scripts/render/test_toon.gd")

static func build(id: String) -> Node3D:
	var packed: PackedScene = load("res://assets/models/enemies/%s.glb" % id)
	var root: Node3D = packed.instantiate()
	root.name = "Model"
	_wear_head(root, id)
	return root

## Seats the player head on the neck. The head mesh stays in its authored place.
static func _wear_head(root: Node3D, id: String) -> void:
	var hull: Node3D = root.find_child("hull", true, false)
	var pivot := MeshInstance3D.new()
	pivot.name = "head0"
	pivot.mesh = ArrayMesh.new()
	var neck := Vector3(0.0, 1.50, 0.0) if id == "plant-head" else Vector3(0.0, 1.34, 0.02)
	pivot.position = neck - hull.position
	hull.add_child(pivot)
	_copy_head(pivot, neck, "head", "frame")
	_copy_head(pivot, neck, "eyes", "frame")

static func _copy_head(pivot: Node3D, neck: Vector3, slot: String, id: String) -> void:
	var path := Parts.path(slot, id)
	if not ResourceLoader.exists(path):
		return
	var scene: Node = (load(path) as PackedScene).instantiate()
	var tones: Dictionary = Parts.tones(slot, id)
	for node in scene.find_children("*", "MeshInstance3D", true, false):
		var src := node as MeshInstance3D
		var drawn := MeshInstance3D.new()
		drawn.name = "part_" + slot + "_" + str(src.name)
		drawn.mesh = src.mesh
		# Authored in player space. Shift into the neck pivot so the head can loll.
		drawn.transform = Transform3D(Basis.IDENTITY, -neck) * _scene_xform(scene, src)
		drawn.layers = Toon.DRAW_LAYER
		_paint(drawn, tones)
		pivot.add_child(drawn)
	scene.free()

static func _scene_xform(scene: Node, piece: Node3D) -> Transform3D:
	var xf := Transform3D.IDENTITY
	var walk: Node = piece
	while walk != null and walk != scene:
		xf = (walk as Node3D).transform * xf
		walk = walk.get_parent()
	return xf

static func _paint(drawn: MeshInstance3D, tones: Dictionary) -> void:
	for s in drawn.mesh.get_surface_count():
		var mat := drawn.mesh.surface_get_material(s)
		var key := mat.resource_name if mat != null else "shell"
		var paint: ShaderMaterial = Toon._material(key, 1.0, tones)
		var outline := ShaderMaterial.new()
		outline.shader = Toon.OUTLINE
		outline.set_shader_parameter("width", 0.007)
		paint.next_pass = outline
		drawn.set_surface_override_material(s, paint)
