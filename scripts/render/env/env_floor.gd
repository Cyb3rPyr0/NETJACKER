class_name EnvFloor
extends RefCounted
## One floor mesh for a room outline. UVs are world metres, so scale stays fixed.

static func build_zones(parent: Node3D, outline: PackedVector2Array, doors: Array, seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value + 91
	var root := Node3D.new()
	root.name = "EnvFloorZones"
	parent.add_child(root)
	var kinds := ["plate_b", "heavy", "grate", "hatch", "plate_b"]
	var placed := 0
	for _i in range(16):
		if placed >= 5:
			break
		var tile: float = EnvMaterials.FLOOR_TILE_METRES
		var at := Vector2(rng.randi_range(-2, 2), rng.randi_range(-1, 1)) * tile
		if at == Vector2.ZERO:
			continue
		if not Geometry2D.is_point_in_polygon(at, outline):
			continue
		var blocked := false
		for door in doors:
			if at.distance_to(door.position) < 3.6:
				blocked = true
		if blocked:
			continue
		_patch(root, at, Vector2(tile, tile), kinds[placed])
		placed += 1

static func _patch(root: Node3D, at: Vector2, size: Vector2, kind: String) -> void:
	var mesh := MeshInstance3D.new()
	var half := size * 0.5
	var tile: float = EnvMaterials.FLOOR_TILE_METRES
	var corners := [
		at + Vector2(-half.x, -half.y),
		at + Vector2(half.x, -half.y),
		at + Vector2(half.x, half.y),
		at + Vector2(-half.x, half.y),
	]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for idx in [0, 1, 2, 0, 2, 3]:
		var p: Vector2 = corners[idx]
		st.set_normal(Vector3.UP)
		st.set_uv(p / tile)
		st.add_vertex(Vector3(p.x, 0.015, p.y))
	st.generate_tangents()
	mesh.mesh = st.commit()
	match kind:
		"heavy":
			mesh.material_override = EnvMaterials.floor_heavy()
		"grate":
			mesh.material_override = EnvMaterials.floor_grate()
		"plate_b":
			mesh.material_override = EnvMaterials.floor_plate_b()
		_:
			mesh.material_override = EnvMaterials.floor_hatch()
	root.add_child(mesh)

static func build_edges(parent: Node3D, outline: PackedVector2Array, doors: Array) -> void:
	var root := Node3D.new()
	root.name = "EnvFloorEdges"
	parent.add_child(root)
	var width := 0.95
	for i in range(outline.size()):
		var a: Vector2 = outline[i]
		var b: Vector2 = outline[(i + 1) % outline.size()]
		_edge_strip(root, a, b, outline, doors, width)

static func _edge_strip(root: Node3D, a: Vector2, b: Vector2, outline: PackedVector2Array, doors: Array, width: float) -> void:
	var delta := b - a
	var length := delta.length()
	if length < 0.4:
		return
	var dir := delta / length
	var inward := Vector2(-dir.y, dir.x)
	var mid := (a + b) * 0.5
	if not Geometry2D.is_point_in_polygon(mid + inward * 0.2, outline):
		inward = -inward
	var gaps: Array = []
	for door in doors:
		var pos: Vector2 = door.position
		var t := (pos - a).dot(delta) / delta.length_squared()
		if t < 0.0 or t > 1.0:
			continue
		if (a + delta * t).distance_to(pos) > 0.4:
			continue
		gaps.append({"t": t * length, "half": float(door.width) * 0.5 + 0.15})
	gaps.sort_custom(func(x, y): return float(x.t) < float(y.t))
	var cursor := 0.0
	for gap in gaps:
		var start: float = maxf(cursor, float(gap.t) - float(gap.half))
		if start > cursor + 0.2:
			_strip_run(root, a, dir, inward, cursor, start, width)
		cursor = float(gap.t) + float(gap.half)
	if length > cursor + 0.2:
		_strip_run(root, a, dir, inward, cursor, length, width)

static func _strip_run(root: Node3D, origin: Vector2, dir: Vector2, inward: Vector2, start: float, end: float, width: float) -> void:
	var a := origin + dir * start
	var b := origin + dir * end
	var ai := a + inward * width
	var bi := b + inward * width
	var tile: float = EnvMaterials.FLOOR_TILE_METRES
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# v=0 is the wall side, so the rail runs along the room edge
	var pts := [a, b, bi, a, bi, ai]
	var uvs := [
		Vector2(start / tile, 0.0),
		Vector2(end / tile, 0.0),
		Vector2(end / tile, 1.0),
		Vector2(start / tile, 0.0),
		Vector2(end / tile, 1.0),
		Vector2(start / tile, 1.0),
	]
	for i in range(pts.size()):
		var p: Vector2 = pts[i]
		st.set_normal(Vector3.UP)
		st.set_uv(uvs[i])
		st.add_vertex(Vector3(p.x, 0.025, p.y))
	st.generate_tangents()
	var mesh := MeshInstance3D.new()
	mesh.mesh = st.commit()
	mesh.material_override = EnvMaterials.floor_edge()
	root.add_child(mesh)

static func build(parent: Node3D, outline: PackedVector2Array, material: Material) -> MeshInstance3D:
	var mesh_i := MeshInstance3D.new()
	mesh_i.name = "EnvFloor"
	mesh_i.mesh = _mesh(outline)
	mesh_i.material_override = material
	parent.add_child(mesh_i)
	return mesh_i

static func _mesh(outline: PackedVector2Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tile: float = EnvMaterials.FLOOR_TILE_METRES
	var indices: PackedInt32Array = Geometry2D.triangulate_polygon(outline)
	var i := 0
	while i + 2 < indices.size():
		_tri(st, outline[indices[i]], outline[indices[i + 1]], outline[indices[i + 2]], tile)
		i += 3
	st.generate_normals()
	st.generate_tangents()
	return st.commit()

static func _tri(st: SurfaceTool, a: Vector2, b: Vector2, c: Vector2, tile: float) -> void:
	for p in [a, b, c]:
		st.set_normal(Vector3.UP)
		st.set_uv(Vector2(p.x / tile, p.y / tile))
		st.add_vertex(Vector3(p.x, 0.0, p.y))
