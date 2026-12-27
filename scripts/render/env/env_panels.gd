class_name EnvPanels
extends RefCounted
## The grey floor and wall panel models, ready to be laid out as a room.
## Each model becomes one surface so a whole room of panels stays cheap to draw.

const SHADER: Shader = preload("res://scripts/render/env/env_panel.gdshader")
const Toon := preload("res://scripts/render/test_toon.gd")
const DIR := "res://assets/models/panels/"

## Size the models were built to, in metres.
const TILE := 2.0
const WALL_HEIGHT := 2.4
const WALL_THICK := 0.16
const DOOR_OPENING := 1.1
const DOOR_HEIGHT := 2.08
## Drops a floor tile so its raised plates sit level with the ground.
const FLOOR_DROP := 0.092
## The dark backing of a doorway sits this far behind the wall.
const VOID_DEPTH := 0.5

const PAINTS: Array[String] = ["polymer", "gun", "gunlight", "metal", "dark", "ink", "black", "orange"]
const INK := 5
const INK_WIDTH := 0.02
const INK_DROP := 0.005
const LIGHTS_PER_CHUNK := 8.0

static var _meshes: Dictionary = {}
static var _paint: ShaderMaterial

static func material() -> ShaderMaterial:
	if _paint == null:
		var tones := PackedColorArray()
		for key in PAINTS:
			for tone in Toon.GREYS[key]:
				tones.append(Color(str(tone)))
		_paint = ShaderMaterial.new()
		_paint.shader = SHADER
		_paint.set_shader_parameter("tones", tones)
	return _paint

static func floor_mesh(id: String) -> ArrayMesh:
	return _mesh("floor-" + id, Vector3.UP, 0.0)

static func wall_mesh(id: String) -> ArrayMesh:
	return _mesh("wall-" + id, Vector3.BACK, 0.0)

## The doorway is widened in the middle only, so its frame and lamps keep their shape.
static func door_wall_mesh(id: String, opening: float) -> ArrayMesh:
	return _mesh("wall-door-" + id, Vector3.BACK, opening)

static func door_wall_width(opening: float) -> float:
	return TILE + opening - DOOR_OPENING

## Draws many copies of a panel. Split into chunks so each part of the room gets its own lamps.
static func scatter(root: Node3D, mesh: ArrayMesh, places: Array[Transform3D]) -> void:
	var chunks: Dictionary = {}
	for place in places:
		var key := Vector2i(floori(place.origin.x / LIGHTS_PER_CHUNK), floori(place.origin.z / LIGHTS_PER_CHUNK))
		if not chunks.has(key):
			chunks[key] = []
		chunks[key].append(place)
	for key in chunks:
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = mesh
		many.instance_count = chunks[key].size()
		for i in many.instance_count:
			many.set_instance_transform(i, chunks[key][i])
		var drawn := MultiMeshInstance3D.new()
		drawn.multimesh = many
		drawn.material_override = material()
		root.add_child(drawn)

static func single(mesh: ArrayMesh, place: Transform3D) -> MeshInstance3D:
	var drawn := MeshInstance3D.new()
	drawn.mesh = mesh
	drawn.material_override = material()
	drawn.transform = place
	return drawn

## A panel made of plain boxes in the same paints. Each part is [centre, size, paint].
static func boxes(parts: Array) -> ArrayMesh:
	var st := _start()
	for part in parts:
		var size: Vector3 = part[1]
		var box := BoxMesh.new()
		box.size = size
		var arrays: Array = box.get_mesh_arrays()
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		for i in arrays[Mesh.ARRAY_INDEX]:
			_vertex(st, points[i] + (part[0] as Vector3), normals[i], PAINTS.find(part[2]))
	return st.commit()

static func _mesh(stem: String, face: Vector3, opening: float) -> ArrayMesh:
	var key := "%s %.2f" % [stem, opening]
	if not _meshes.has(key):
		_meshes[key] = _build(stem, face, opening)
	return _meshes[key]

static func _build(stem: String, face: Vector3, opening: float) -> ArrayMesh:
	var scene: Node = (load(DIR + stem + ".glb") as PackedScene).instantiate()
	var source: Mesh = (scene.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	var st := _start()
	for surface in source.get_surface_count():
		var paint: int = PAINTS.find(source.surface_get_material(surface).resource_name)
		var arrays: Array = source.surface_get_arrays(surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		if opening > 0.0:
			_widen(points, index, paint, opening)
		for i in range(0, index.size(), 3):
			var a: Vector3 = points[index[i]]
			var flat: Vector3 = (points[index[i + 2]] - a).cross(points[index[i + 1]] - a).normalized()
			if face == Vector3.UP and flat.y < -0.5:
				continue
			for j in 3:
				_vertex(st, points[index[i + j]], flat, paint)
		if paint != INK:
			_ink(st, points, normals, index, face)
	scene.free()
	return st.commit()

## A flat dark copy of every raised part, slightly larger and just behind it, so each edge gets a drawn line.
static func _ink(st: SurfaceTool, points: PackedVector3Array, normals: PackedVector3Array, index: PackedInt32Array, face: Vector3) -> void:
	var sums: Dictionary = {}
	var parent: Dictionary = {}
	var spots: Array[Vector3i] = []
	for i in points.size():
		var spot := Vector3i((points[i] * 5000.0).round())
		spots.append(spot)
		sums[spot] = (sums.get(spot, Vector3.ZERO) as Vector3) + normals[i]
		parent[spot] = spot
	for i in range(0, index.size(), 3):
		var a: Vector3i = _root(parent, spots[index[i]])
		for j in [1, 2]:
			parent[_root(parent, spots[index[i + j]])] = a
	var bounds: Dictionary = {}
	for i in points.size():
		var part: Vector3i = _root(parent, spots[i])
		bounds[part] = (bounds[part] as AABB).expand(points[i]) if bounds.has(part) else AABB(points[i], Vector3.ZERO)
	for i in range(0, index.size(), 3):
		var facing: Vector3 = normals[index[i]] + normals[index[i + 1]] + normals[index[i + 2]]
		if facing.normalized().dot(face) < 0.3:
			continue
		var size: Vector3 = (bounds[_root(parent, spots[index[i]])] as AABB).size
		size -= face * size.dot(face)
		var width: float = minf(INK_WIDTH, minf(size.x if size.x > 0.0 else 9.0, maxf(size.y, size.z)) * 0.3)
		for j in 3:
			var out: Vector3 = sums[spots[index[i + j]]]
			out -= face * out.dot(face)
			var grow: Vector3 = Vector3(signf(out.x), signf(out.y), signf(out.z)) * width if out.length() > 0.2 else Vector3.ZERO
			if absf(out.x) < 0.2:
				grow.x = 0.0
			if absf(out.y) < 0.2:
				grow.y = 0.0
			if absf(out.z) < 0.2:
				grow.z = 0.0
			_vertex(st, points[index[i + j]] + grow - face * INK_DROP, face, INK)

static func _root(parent: Dictionary, spot: Vector3i) -> Vector3i:
	while parent[spot] != spot:
		parent[spot] = parent[parent[spot]]
		spot = parent[spot]
	return spot

static func _widen(points: PackedVector3Array, index: PackedInt32Array, paint: int, opening: float) -> void:
	var edge: float = DOOR_OPENING * 0.5
	var half: float = opening * 0.5
	for i in points.size():
		var side: float = signf(points[i].x)
		var across: float = absf(points[i].x)
		if paint == INK and across < edge and points[i].z < 0.0:
			points[i].z -= VOID_DEPTH
		points[i].x = side * (across + half - edge if across > edge - 0.001 else across * half / edge)

static func _start() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st

static func _vertex(st: SurfaceTool, at: Vector3, normal: Vector3, paint: int) -> void:
	st.set_color(Color8(paint * 16, 0, 0))
	st.set_normal(normal)
	st.add_vertex(at)
