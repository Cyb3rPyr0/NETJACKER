class_name EnvFloor
extends RefCounted
## One floor mesh for a room outline. UVs are world metres, so scale stays fixed.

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
	var tile: float = EnvMaterials.TILE_METRES
	# Fan from the first point. Fine for the convex rooms in milestone 1 and 2 rectangles.
	for i in range(1, outline.size() - 1):
		_tri(st, outline[0], outline[i], outline[i + 1], tile)
	st.generate_normals()
	st.generate_tangents()
	return st.commit()

static func _tri(st: SurfaceTool, a: Vector2, b: Vector2, c: Vector2, tile: float) -> void:
	for p in [a, b, c]:
		st.set_normal(Vector3.UP)
		st.set_uv(Vector2(p.x / tile, p.y / tile))
		st.add_vertex(Vector3(p.x, 0.0, p.y))
