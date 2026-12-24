class_name EnvRoom
extends RefCounted
## Builds one room from data. Gameplay nodes stay outside this builder.

static func rectangle(width: float, depth: float) -> PackedVector2Array:
	var hx := width * 0.5
	var hz := depth * 0.5
	return PackedVector2Array([
		Vector2(-hx, -hz),
		Vector2(hx, -hz),
		Vector2(hx, hz),
		Vector2(-hx, hz),
	])

static func build(parent: Node3D, outline: PackedVector2Array, doors: Array, spawn: Vector3, seed_value: int) -> Dictionary:
	_hide_old(parent)
	EnvFloor.build(parent, outline, EnvMaterials.floor_plate())
	EnvWalls.build(parent, outline, doors, EnvMaterials.wall_plate(), EnvMaterials.trim())
	EnvProps.build(parent, outline, doors, spawn, seed_value)
	EnvLights.build(parent, doors)
	var door_nodes := {}
	if doors.size() > 0:
		door_nodes = _door(parent, doors[0])
	return door_nodes

static func _hide_old(parent: Node3D) -> void:
	for node_name in ["Floor", "WallNorth", "WallSouth", "WallWest", "WallEast"]:
		var node: Node3D = parent.get_node_or_null(node_name)
		if node == null:
			continue
		if node_name == "Floor":
			var mesh: MeshInstance3D = node.get_node_or_null("Mesh")
			if mesh:
				mesh.visible = false
			continue
		node.visible = false
		var col: CollisionShape3D = node.get_node_or_null("Collision")
		if col:
			col.disabled = true

static func _door(parent: Node3D, door: Dictionary) -> Dictionary:
	var pos: Vector2 = door.position
	var width: float = door.width
	var frame := EnvMaterials.trim()
	_frame(parent, Vector3(pos.x - width * 0.5 - 0.12, 1.45, pos.y + 0.28), Vector3(0.22, 2.9, 0.28), frame)
	_frame(parent, Vector3(pos.x + width * 0.5 + 0.12, 1.45, pos.y + 0.28), Vector3(0.22, 2.9, 0.28), frame)
	_frame(parent, Vector3(pos.x, 2.98, pos.y + 0.28), Vector3(width + 0.5, 0.2, 0.28), frame)
	var panel := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(width - 0.15, 2.85, 0.1)
	panel.mesh = box
	var mat := EnvMaterials.wall_plate()
	mat.albedo_color = Color(1.25, 1.26, 1.3)
	mat.metallic = 0.45
	mat.roughness = 0.5
	panel.material_override = mat
	var fill := OmniLight3D.new()
	fill.light_color = Color(0.8, 0.84, 0.95)
	fill.light_energy = 2.2
	fill.omni_range = 4.2
	fill.position = Vector3(pos.x, 2.0, pos.y + 1.4)
	parent.add_child(fill)
	panel.position = Vector3(pos.x, 1.45, pos.y + 0.34)
	parent.add_child(panel)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var col := BoxShape3D.new()
	col.size = Vector3(width - 0.15, 2.85, 0.16)
	shape.shape = col
	body.add_child(shape)
	body.position = panel.position
	parent.add_child(body)
	return {"door": panel, "body": body, "closed": panel.position}

static func _frame(parent: Node3D, pos: Vector3, size: Vector3, mat: Material) -> void:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.material_override = mat
	mesh.position = pos
	parent.add_child(mesh)
