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

static func shape(index: int) -> Dictionary:
	match index:
		1:
			return {"outline": rectangle(32.0, 22.0), "doors": [{"position": Vector2(0, 11), "width": 2.3}], "seed": 21}
		2:
			return {"outline": rectangle(18.0, 18.0), "doors": [{"position": Vector2(0, 9), "width": 2.3}], "seed": 22}
		3:
			return {"outline": PackedVector2Array([
				Vector2(-12, -8), Vector2(4, -8), Vector2(4, 2), Vector2(12, 2), Vector2(12, 8), Vector2(-12, 8)
			]), "doors": [{"position": Vector2(0, 8), "width": 2.3}], "seed": 23}
		_:
			return {"outline": rectangle(24.0, 16.0), "doors": [{"position": Vector2(0, 8), "width": 2.3}], "seed": 11}

static func clear(parent: Node3D) -> void:
	for child in parent.get_children():
		var node_name := str(child.name)
		if node_name.begins_with("Env") or node_name.begins_with("@"):
			child.free()

static func build(parent: Node3D, outline: PackedVector2Array, doors: Array, spawn: Vector3, seed_value: int, dress: bool = true) -> Dictionary:
	_hide_old(parent)
	_fit_floor(parent, outline)
	EnvFloor.build(parent, outline, EnvMaterials.floor_plate())
	EnvFloor.build_edges(parent, outline, doors)
	if dress:
		EnvFloor.build_zones(parent, outline, doors, seed_value)
	EnvWalls.build(parent, outline, doors, EnvMaterials.wall_plate(), EnvMaterials.trim())
	if dress:
		EnvProps.build(parent, outline, doors, spawn, seed_value)
	EnvLights.build(parent, outline, doors)
	var built: Array = []
	for i in range(doors.size()):
		built.append(_door(parent, doors[i], i))
	return {"doors": built}

static func _fit_floor(parent: Node3D, outline: PackedVector2Array) -> void:
	var floor_body: StaticBody3D = parent.get_node_or_null("Floor")
	if floor_body == null:
		return
	var min_p := outline[0]
	var max_p := outline[0]
	for p in outline:
		min_p = Vector2(minf(min_p.x, p.x), minf(min_p.y, p.y))
		max_p = Vector2(maxf(max_p.x, p.x), maxf(max_p.y, p.y))
	var col: CollisionShape3D = floor_body.get_node("Collision")
	var box := BoxShape3D.new()
	box.size = Vector3(max_p.x - min_p.x, 0.2, max_p.y - min_p.y)
	col.shape = box
	floor_body.position = Vector3((min_p.x + max_p.x) * 0.5, -0.1, (min_p.y + max_p.y) * 0.5)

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

static func _door(parent: Node3D, door: Dictionary, index: int) -> Dictionary:
	var pos: Vector2 = door.position
	var width: float = door.width
	var dir: Vector2i = door.dir
	var outward := Vector3(dir.x, 0, dir.y)
	var tangent := Vector3(-dir.y, 0, dir.x)
	var frame := EnvMaterials.trim()
	var yaw := atan2(outward.x, outward.z)
	_frame(parent, "EnvDoorFrame%dA" % index, Vector3(pos.x, 1.45, pos.y) + tangent * (width * 0.5 + 0.12) + outward * 0.28, Vector3(0.28, 2.9, 0.22), yaw, frame)
	_frame(parent, "EnvDoorFrame%dB" % index, Vector3(pos.x, 1.45, pos.y) - tangent * (width * 0.5 + 0.12) + outward * 0.28, Vector3(0.28, 2.9, 0.22), yaw, frame)
	_frame(parent, "EnvDoorFrame%dC" % index, Vector3(pos.x, 2.98, pos.y) + outward * 0.28, Vector3(width + 0.5, 0.2, 0.28), yaw, frame)
	var panel := MeshInstance3D.new()
	panel.name = "EnvDoor%d" % index
	var box := BoxMesh.new()
	box.size = Vector3(width - 0.15, 2.85, 0.1)
	panel.mesh = box
	panel.rotation.y = yaw
	var mat := EnvMaterials.wall_plate()
	mat.albedo_color = Color(1.25, 1.26, 1.3)
	mat.metallic = 0.45
	mat.roughness = 0.5
	panel.material_override = mat
	var fill := OmniLight3D.new()
	fill.name = "EnvDoorFill%d" % index
	fill.light_color = Color(0.8, 0.84, 0.95)
	fill.light_energy = 2.2
	fill.omni_range = 4.2
	fill.position = Vector3(pos.x, 2.0, pos.y) + outward * 1.4
	parent.add_child(fill)
	var closed := Vector3(pos.x, 1.45, pos.y) + outward * 0.34
	panel.position = closed
	parent.add_child(panel)
	var body := StaticBody3D.new()
	body.name = "EnvDoorBody%d" % index
	var shape := CollisionShape3D.new()
	var col := BoxShape3D.new()
	col.size = Vector3(width - 0.15, 2.85, 0.16)
	shape.shape = col
	body.add_child(shape)
	body.rotation.y = yaw
	body.position = closed
	parent.add_child(body)
	return {"door": panel, "body": body, "closed": closed, "dir": dir, "tangent": tangent, "outward": outward, "at": Vector3(pos.x, 0, pos.y)}

static func _frame(parent: Node3D, node_name: String, pos: Vector3, size: Vector3, yaw: float, mat: Material) -> void:
	var mesh := MeshInstance3D.new()
	mesh.name = node_name
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.material_override = mat
	mesh.position = pos
	mesh.rotation.y = yaw
	parent.add_child(mesh)
