class_name EnvLights
extends RefCounted
## Local industrial lights. The room stays dark. The fight stays readable.

static func build(parent: Node3D, doors: Array) -> void:
	var root := Node3D.new()
	root.name = "EnvLights"
	parent.add_child(root)
	_omni(root, Vector3(-7.5, 2.6, -4.0), Color(1.0, 0.55, 0.18), 1.5, 5.5)
	_omni(root, Vector3(7.2, 2.6, -3.2), Color(0.25, 0.75, 0.95), 1.1, 5.0)
	_omni(root, Vector3(-6.5, 2.4, 4.5), Color(1.0, 0.48, 0.16), 1.2, 4.8)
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
