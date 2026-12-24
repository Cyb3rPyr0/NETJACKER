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
