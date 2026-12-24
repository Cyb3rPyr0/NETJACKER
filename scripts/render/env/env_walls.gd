class_name EnvWalls
extends RefCounted
## Builds walls along a room outline. Door gaps are supplied, not painted in.

const HEIGHT := 3.2
const THICK := 0.42

static func build(parent: Node3D, outline: PackedVector2Array, doors: Array, wall_mat: Material, trim_mat: Material) -> void:
	var root := Node3D.new()
	root.name = "EnvWalls"
	parent.add_child(root)
	for i in range(outline.size()):
		var a: Vector2 = outline[i]
		var b: Vector2 = outline[(i + 1) % outline.size()]
		_edge(root, a, b, outline, doors, wall_mat, trim_mat)
		_pillar(root, a, trim_mat)

static func _edge(root: Node3D, a: Vector2, b: Vector2, outline: PackedVector2Array, doors: Array, wall_mat: Material, trim_mat: Material) -> void:
	var delta := b - a
	var length := delta.length()
	if length < 0.05:
		return
	var dir := delta / length
	var inward := Vector2(-dir.y, dir.x)
	var mid := (a + b) * 0.5
	if not Geometry2D.is_point_in_polygon(mid + inward * 0.3, outline):
		inward = -inward
	var gaps: Array = []
	for door in doors:
		var hit: Dictionary = _door_on_edge(a, b, door)
		if not hit.is_empty():
			gaps.append(hit)
	gaps.sort_custom(func(x, y): return float(x.t) < float(y.t))
	var cursor := 0.0
	for gap in gaps:
		var start: float = float(gap.t) - float(gap.half)
		var end: float = float(gap.t) + float(gap.half)
		if start > cursor + 0.05:
			_run(root, a, dir, inward, cursor, start, wall_mat, trim_mat)
		_header(root, a, dir, start, end, wall_mat, trim_mat)
		cursor = end
	if length > cursor + 0.05:
		_run(root, a, dir, inward, cursor, length, wall_mat, trim_mat)

static func _door_on_edge(a: Vector2, b: Vector2, door: Dictionary) -> Dictionary:
	var pos: Vector2 = door.position
	var ab := b - a
	var len_sq := ab.length_squared()
	var t := (pos - a).dot(ab) / len_sq
	if t < 0.0 or t > 1.0:
		return {}
	var closest := a + ab * t
	if closest.distance_to(pos) > 0.35:
		return {}
	return {"t": t * ab.length(), "half": float(door.width) * 0.5}

static func _run(root: Node3D, origin: Vector2, dir: Vector2, inward: Vector2, start: float, end: float, wall_mat: Material, trim_mat: Material) -> void:
	var panel: float = EnvMaterials.WALL_TILE_METRES
	var cursor := start
	var index := 0
	while cursor < end - 0.05:
		var next := minf(cursor + panel, end)
		var length := next - cursor
		var mid := origin + dir * ((cursor + next) * 0.5)
		var yaw := atan2(dir.x, dir.y)
		var mat: Material = wall_mat if index % 2 == 0 else EnvMaterials.wall_plate_b()
		_box(root, Vector3(mid.x, HEIGHT * 0.5, mid.y), Vector3(THICK, HEIGHT, length), yaw, mat, true)
		_box(root, Vector3(mid.x, 0.18, mid.y), Vector3(THICK + 0.18, 0.36, length), yaw, trim_mat, false)
		_box(root, Vector3(mid.x, HEIGHT - 0.12, mid.y), Vector3(THICK + 0.14, 0.22, length), yaw, trim_mat, false)
		var face := mid + inward * (THICK * 0.5 + 0.06)
		_box(root, Vector3(face.x, 2.35, face.y), Vector3(0.12, 0.12, length), yaw, trim_mat, false)
		if length > 1.2:
			var rib := origin + dir * (cursor + 0.08) + inward * (THICK * 0.5 + 0.05)
			_box(root, Vector3(rib.x, HEIGHT * 0.5, rib.y), Vector3(0.16, HEIGHT - 0.2, 0.16), yaw, trim_mat, false)
		cursor = next
		index += 1

static func _header(root: Node3D, origin: Vector2, dir: Vector2, start: float, end: float, wall_mat: Material, trim_mat: Material) -> void:
	var length := end - start
	var mid := origin + dir * ((start + end) * 0.5)
	var yaw := atan2(dir.x, dir.y)
	var header_h := 0.42
	_box(root, Vector3(mid.x, HEIGHT - header_h * 0.5, mid.y), Vector3(THICK, header_h, length), yaw, wall_mat, true)
	_box(root, Vector3(mid.x, HEIGHT - 0.1, mid.y), Vector3(THICK + 0.12, 0.18, length), yaw, trim_mat, false)

static func _pillar(root: Node3D, at: Vector2, trim_mat: Material) -> void:
	_box(root, Vector3(at.x, HEIGHT * 0.5, at.y), Vector3(0.58, HEIGHT, 0.58), 0.0, trim_mat, true)

static func _box(root: Node3D, pos: Vector3, size: Vector3, yaw: float, mat: Material, collide: bool) -> void:
	var body: Node3D
	if collide:
		var solid := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = size
		shape.shape = box
		solid.add_child(shape)
		body = solid
	else:
		body = Node3D.new()
	body.position = pos
	body.rotation.y = yaw
	var mesh := MeshInstance3D.new()
	var box_mesh := BoxMesh.new()
	box_mesh.size = size
	mesh.mesh = box_mesh
	mesh.material_override = mat
	# BoxMesh UVs are 0-1. Scale them by the face size so metres stay consistent.
	if mat is StandardMaterial3D:
		var scaled: StandardMaterial3D = (mat as StandardMaterial3D).duplicate()
		var u := maxf(size.x, size.z) / EnvMaterials.WALL_TILE_METRES
		var v := size.y / EnvMaterials.WALL_TILE_METRES
		scaled.uv1_scale = Vector3(u, v, 1)
		mesh.material_override = scaled
	body.add_child(mesh)
	root.add_child(body)
