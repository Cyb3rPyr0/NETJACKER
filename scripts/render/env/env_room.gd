class_name EnvRoom
extends RefCounted
## Builds one room from data. Gameplay nodes stay outside this builder.

const DOOR_STYLES: Array[String] = ["a", "b"]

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
			return {"outline": rectangle(32.0, 22.0), "doors": [{"position": Vector2(0, 11)}], "seed": 21}
		2:
			return {"outline": rectangle(18.0, 18.0), "doors": [{"position": Vector2(0, 9)}], "seed": 22}
		3:
			return {"outline": PackedVector2Array([
				Vector2(-12, -8), Vector2(4, -8), Vector2(4, 2), Vector2(12, 2), Vector2(12, 8), Vector2(-12, 8)
			]), "doors": [{"position": Vector2(0, 8)}], "seed": 23}
		_:
			return {"outline": rectangle(24.0, 16.0), "doors": [{"position": Vector2(0, 8)}], "seed": 11}

static func clear(parent: Node3D) -> void:
	for child in parent.get_children():
		var node_name := str(child.name)
		if node_name.begins_with("Env") or node_name.begins_with("@"):
			child.free()

static func build(parent: Node3D, outline: PackedVector2Array, doors: Array, seed_value: int, dress: bool = true) -> Dictionary:
	_hide_old(parent)
	var walls: PackedVector2Array = EnvEdge.outer(outline)
	var ways: Array = []
	for door in doors:
		var way: Dictionary = door.duplicate()
		way.style = DOOR_STYLES[(seed_value + ways.size()) % DOOR_STYLES.size()]
		way.position = door.position + Vector2(door.dir) * EnvEdge.DEPTH
		ways.append(way)
	_fit_floor(parent, walls)
	var holes: Array[Dictionary] = EnvFloor.build(parent, outline, doors, seed_value, dress)
	EnvEdge.build(parent, outline, doors)
	EnvWalls.build(parent, walls, ways, seed_value)
	EnvLights.build(parent, outline, doors)
	var built: Array = []
	for i in range(ways.size()):
		built.append(_door(parent, ways[i], i))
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

## The door stands inside the wall slot and slides away into the wall beside it.
static func _door(parent: Node3D, door: Dictionary, index: int) -> Dictionary:
	var pos: Vector2 = door.position
	var dir: Vector2i = door.dir
	var outward := Vector3(dir.x, 0, dir.y)
	var tangent := Vector3(-dir.y, 0, dir.x)
	var yaw := atan2(-outward.x, -outward.z)
	var closed := Vector3(pos.x, 0.0, pos.y) + outward * EnvPanels.WALL_THICK * 0.5
	var panel: MeshInstance3D = EnvPanels.single(EnvPanels.door_mesh(door.style), Transform3D(Basis(Vector3.UP, yaw), closed))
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
	col.size = Vector3(EnvPanels.DOOR_OPENING, EnvPanels.DOOR_HEIGHT, EnvPanels.WALL_THICK)
	shape.shape = col
	shape.position.y = EnvPanels.DOOR_HEIGHT * 0.5
	body.add_child(shape)
	body.rotation.y = yaw
	body.position = closed
	parent.add_child(body)
	return {"door": panel, "body": body, "closed": closed, "dir": dir, "tangent": tangent, "outward": outward, "at": Vector3(pos.x, 0, pos.y)}
