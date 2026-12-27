class_name EnvRoom
extends RefCounted
## Builds one room from data. Gameplay nodes stay outside this builder.

const DOOR_SIZE := Vector3(2.3, EnvPanels.DOOR_HEIGHT, 0.08)
## The door slides just behind the wall panels.
const DOOR_BACK := 0.24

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

static func build(parent: Node3D, outline: PackedVector2Array, doors: Array, seed_value: int, dress: bool = true) -> Dictionary:
	_hide_old(parent)
	_fit_floor(parent, outline)
	var holes: Array[Vector3] = EnvFloor.build(parent, outline, doors, seed_value, dress)
	EnvWalls.build(parent, outline, doors, seed_value)
	EnvLights.build(parent, outline, doors)
	var built: Array = []
	for i in range(doors.size()):
		built.append(_door(parent, doors[i], i))
	return {"doors": built, "holes": holes}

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
	var yaw := atan2(outward.x, outward.z)
	var closed := Vector3(pos.x, DOOR_SIZE.y * 0.5, pos.y) + outward * DOOR_BACK
	var panel: MeshInstance3D = EnvPanels.single(_door_mesh(width), Transform3D(Basis(Vector3.UP, yaw), closed))
	panel.name = "EnvDoor%d" % index
	parent.add_child(panel)
	var fill := OmniLight3D.new()
	fill.name = "EnvDoorFill%d" % index
	fill.light_color = Color(0.8, 0.84, 0.95)
	fill.light_energy = 2.2
	fill.omni_range = 4.2
	fill.position = Vector3(pos.x, 2.0, pos.y) + outward * 1.4
	parent.add_child(fill)
	var body := StaticBody3D.new()
	body.name = "EnvDoorBody%d" % index
	var shape := CollisionShape3D.new()
	var col := BoxShape3D.new()
	col.size = Vector3(width, DOOR_SIZE.y, 0.16)
	shape.shape = col
	body.add_child(shape)
	body.rotation.y = yaw
	body.position = closed
	parent.add_child(body)
	return {"door": panel, "body": body, "closed": closed, "dir": dir, "tangent": tangent, "outward": outward, "at": Vector3(pos.x, 0, pos.y)}

## Sliding door in the same grey plates as the wall, finished on both sides.
static func _door_mesh(width: float) -> ArrayMesh:
	var parts: Array = [[Vector3.ZERO, Vector3(width + 0.06, DOOR_SIZE.y, DOOR_SIZE.z), "gun"]]
	var leaf: float = width * 0.5 - 0.14
	for face in [-1.0, 1.0]:
		var z: float = face * DOOR_SIZE.z * 0.5
		parts.append([Vector3(0.0, 0.0, z), Vector3(0.035, DOOR_SIZE.y, 0.012), "ink"])
		for side in [-1.0, 1.0]:
			var x: float = side * (leaf * 0.5 + 0.07)
			parts.append([Vector3(x, 0.42, z), Vector3(leaf + 0.04, 0.96, 0.010), "ink"])
			parts.append([Vector3(x, 0.42, z), Vector3(leaf, 0.92, 0.018), "metal"])
			parts.append([Vector3(x, -0.55, z), Vector3(leaf + 0.04, 0.74, 0.010), "ink"])
			parts.append([Vector3(x, -0.55, z), Vector3(leaf, 0.70, 0.018), "polymer"])
			for row in 3:
				parts.append([Vector3(x, -0.36 - row * 0.18, z), Vector3(leaf * 0.7, 0.04, 0.026), "ink"])
			parts.append([Vector3(side * 0.16, 0.12, z), Vector3(0.09, 0.09, 0.034), "orange"])
	return EnvPanels.boxes(parts)
