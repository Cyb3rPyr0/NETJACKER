class_name EnvLights
extends RefCounted
## Local industrial lights. The room stays dark. The fight stays readable.

static func build(parent: Node3D, outline: PackedVector2Array, doors: Array) -> void:
	var root := Node3D.new()
	root.name = "EnvLights"
	parent.add_child(root)
	var min_p := outline[0]
	var max_p := outline[0]
	for p in outline:
		min_p = Vector2(minf(min_p.x, p.x), minf(min_p.y, p.y))
		max_p = Vector2(maxf(max_p.x, p.x), maxf(max_p.y, p.y))
	var spots := [
		Vector2(min_p.x + 3.0, min_p.y + 3.0),
		Vector2(max_p.x - 3.0, min_p.y + 3.2),
		Vector2(min_p.x + 3.2, max_p.y - 3.4),
	]
	var colors := [Color(1.0, 0.55, 0.18), Color(0.25, 0.75, 0.95), Color(1.0, 0.48, 0.16)]
	for i in range(spots.size()):
		var at: Vector2 = spots[i]
		if Geometry2D.is_point_in_polygon(at, outline):
			_omni(root, Vector3(at.x, 2.5, at.y), colors[i], 1.3, 5.2)
	for door in doors:
		var pos: Vector2 = door.position
		_omni(root, Vector3(pos.x, 2.4, pos.y - 0.8), Color(1.0, 0.62, 0.22), 1.3, 4.0)
		_strip(root, Vector3(pos.x, 2.95, pos.y - 0.28))

static func _omni(root: Node3D, pos: Vector3, color: Color, energy: float, radius: float) -> void:
	var light := OmniLight3D.new()
	light.position = pos
	light.light_color = color
	light.light_energy = energy
	light.omni_range = radius
	light.shadow_enabled = false
	root.add_child(light)

static func _strip(root: Node3D, pos: Vector3) -> void:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.7, 0.06, 0.05)
	mesh.mesh = box
	mesh.material_override = EnvMaterials.glow(Color(1.0, 0.55, 0.16), 2.0)
	mesh.position = pos
	root.add_child(mesh)
