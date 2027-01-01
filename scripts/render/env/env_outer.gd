class_name EnvOuter
extends RefCounted
## The same wall panels, trim, seams and lights as the inside, stood on the outer faces.
## Nothing is laid on the ground beyond the walls.

const Plant := preload("res://scripts/render/env/plant_kit.gd")
const Kit := preload("res://scripts/render/cutscene/cutscene_kit.gd")
const F := preload("res://scripts/render/cutscene/factory_kit.gd")
## Door backings sit behind the wall. The outer face keeps the doorway panel and drops that backing.
const DOOR_BACK := -0.13

static var _doors: Dictionary = {}


## Stands the matching outer walls. Returns the lamps that light those faces.
static func build(parent: Node3D, outline: PackedVector2Array, doors: Array, biome: String, seed_value: int) -> Array[Dictionary]:
	var root := Node3D.new()
	root.name = "EnvOuter"
	parent.add_child(root)
	if biome in ["plant", "armoury", "archive", "factory"]:
		return _plant(root, outline, doors, seed_value)
	return _panels(root, outline, doors, seed_value)


static func _panels(root: Node3D, outline: PackedVector2Array, doors: Array, seed_value: int) -> Array[Dictionary]:
	var places: Dictionary = {}
	var lamps: Array[Dictionary] = []
	var count: Array[int] = [seed_value % EnvWalls.LAMP_EVERY]
	for i in outline.size():
		_edge(outline[i], outline[(i + 1) % outline.size()], outline, doors, seed_value + i, places, lamps, count)
		_corner(root, outline, i)
	for mesh in places:
		var stood: Array[Transform3D] = []
		stood.assign(places[mesh])
		EnvPanels.scatter(root, mesh, stood)
	return lamps


static func _edge(a: Vector2, b: Vector2, outline: PackedVector2Array, doors: Array, turn: int, places: Dictionary, lamps: Array[Dictionary], count: Array[int]) -> void:
	var length: float = a.distance_to(b)
	if length < 0.05:
		return
	var dir: Vector2 = (b - a) / length
	var inward: Vector2 = EnvWalls.inward_of(a, b, outline)
	var cursor: float = 0.0
	var gaps: Array = EnvWalls.gaps_on(a, b, doors)
	for gap in gaps:
		var half: float = EnvPanels.TILE * 0.5
		_run(a, dir, inward, cursor, float(gap.at) - half, turn, places, lamps, count)
		var mouth: Vector2 = a + dir * float(gap.at)
		if gap.culvert:
			_stand(places, EnvPanels.wall_mesh("culvert"), mouth, inward, 1.0)
			cursor = float(gap.at) + half
			continue
		var lit: bool = gap.style == "a" and gap.kind == ""
		_stand(places, _door_face(EnvPanels.door_wall_mesh(gap.style, lit)), mouth, inward, 1.0)
		if lit or gap.kind != "":
			lamps.append(_lamp(mouth, inward, EnvLights.DOOR))
			lamps[-1]["theme"] = gap.kind
		cursor = float(gap.at) + half
	_run(a, dir, inward, cursor, length, turn + 1, places, lamps, count)


static func _run(origin: Vector2, dir: Vector2, inward: Vector2, start: float, end: float, turn: int, places: Dictionary, lamps: Array[Dictionary], count: Array[int]) -> void:
	var length: float = end - start
	if length < 0.05:
		return
	var panels: int = maxi(1, roundi(length / EnvPanels.TILE))
	var width: float = length / panels
	var mix: Array = EnvPanels.Later.look(EnvPanels.biome).get("panels", []) if EnvPanels.Later.has(EnvPanels.biome) else []
	for i in panels:
		var at: Vector2 = origin + dir * (start + (i + 0.5) * width)
		var lit: bool = count[0] % EnvWalls.LAMP_EVERY == 0
		count[0] += 1
		var torch: bool = EnvPanels.biome == "undercity"
		var id: String = EnvWalls.LAMPED[(i + turn) % EnvWalls.LAMPED.size()] if lit and not torch else EnvWalls.PANELS[(i + turn) % EnvWalls.PANELS.size()]
		if not lit and not mix.is_empty():
			id = mix[(i + turn) % mix.size()]
		if EnvPanels.Later.HOMES.has(EnvPanels.biome):
			var own: Array = EnvPanels.Later.HOMES[EnvPanels.biome].panel(at, i + turn)
			id = own[0]
			lit = own[1]
		_stand(places, EnvPanels.wall_mesh(id, lit and not torch), at, inward, width / EnvPanels.TILE)
		if lit:
			lamps.append(_lamp(at, inward))


static func _stand(places: Dictionary, mesh: ArrayMesh, at: Vector2, inward: Vector2, stretch: float) -> void:
	var outward: Vector2 = -inward
	var centre: Vector2 = at + outward * EnvPanels.WALL_THICK * 1.5
	var facing := Basis(Vector3.UP, atan2(outward.x, outward.y)) * Basis.from_scale(Vector3(stretch, 1.0, 1.0))
	if not places.has(mesh):
		places[mesh] = []
	places[mesh].append(Transform3D(facing, Vector3(centre.x, 0.0, centre.y)))


static func _corner(root: Node3D, outline: PackedVector2Array, i: int) -> void:
	var at: Vector2 = outline[i]
	var before: Vector2 = EnvWalls.inward_of(outline[i - 1], at, outline)
	var after: Vector2 = EnvWalls.inward_of(at, outline[(i + 1) % outline.size()], outline)
	var outward: Vector2 = -(before + after).normalized()
	var spot: Vector2 = at + outward * EnvPanels.WALL_THICK * sqrt(2.0)
	root.add_child(EnvPanels.single(EnvPanels.corner_mesh(), Transform3D(Basis(Vector3.UP, atan2(outward.x, outward.y)), Vector3(spot.x, 0.0, spot.y))))


static func _lamp(at: Vector2, inward: Vector2, kind: Dictionary = EnvLights.WALL) -> Dictionary:
	var out: Vector2 = at - inward * 0.7
	return {"at": Vector3(out.x, 1.9, out.y), "kind": kind}


## Keeps the doorway panel and leaves the dark backing on the inside of the wall.
static func _door_face(mesh: ArrayMesh) -> ArrayMesh:
	if _doors.has(mesh):
		return _doors[mesh]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for surface in mesh.get_surface_count():
		var arrays: Array = mesh.surface_get_arrays(surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var colours: PackedColorArray = arrays[Mesh.ARRAY_COLOR] if arrays[Mesh.ARRAY_COLOR] != null else PackedColorArray()
		var uv2: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2] if arrays[Mesh.ARRAY_TEX_UV2] != null else PackedVector2Array()
		var index := PackedInt32Array()
		if arrays[Mesh.ARRAY_INDEX] == null:
			index.resize(points.size())
			for n in points.size():
				index[n] = n
		else:
			index = arrays[Mesh.ARRAY_INDEX]
		for i in range(0, index.size(), 3):
			var mid: Vector3 = (points[index[i]] + points[index[i + 1]] + points[index[i + 2]]) / 3.0
			if mid.z < DOOR_BACK:
				continue
			for j in 3:
				var vi: int = index[i + j]
				if colours.size() > vi:
					st.set_color(colours[vi])
				if uv2.size() > vi:
					st.set_uv2(uv2[vi])
				st.set_normal(normals[vi])
				st.add_vertex(points[vi])
	var made: ArrayMesh = st.commit()
	_doors[mesh] = made
	return made


static func _plant(root: Node3D, outline: PackedVector2Array, doors: Array, seed_value: int) -> Array[Dictionary]:
	var lamps: Array[Dictionary] = []
	for i in outline.size():
		var a: Vector2 = outline[i]
		var b: Vector2 = outline[(i + 1) % outline.size()]
		var length: float = a.distance_to(b)
		if length < 0.05:
			continue
		var dir: Vector2 = (b - a) / length
		var inward: Vector2 = EnvWalls.inward_of(a, b, outline)
		var low: bool = inward.y < -0.7
		var cursor := 0.0
		var n := seed_value + i
		for gap in EnvWalls.gaps_on(a, b, doors):
			var half: float = EnvPanels.TILE * 0.5
			_plant_run(root, a, dir, inward, cursor, float(gap.at) - half, low, n, lamps)
			_plant_stand(root, Plant.door_wall(low), a + dir * float(gap.at), inward, 1.0, low)
			lamps.append(_plant_lamp(a + dir * float(gap.at), inward, Color(0.35, 0.8, 1.0), 2.0, 6.0, low))
			cursor = float(gap.at) + half
			n += 1
		_plant_run(root, a, dir, inward, cursor, length, low, n, lamps)
		_plant_stand(root, F.mesh("corner"), a, inward, 1.0, false)
	return lamps


static func _plant_run(root: Node3D, origin: Vector2, dir: Vector2, inward: Vector2, start: float, end: float, low: bool, turn: int, lamps: Array[Dictionary]) -> void:
	var length: float = end - start
	if length < 0.05:
		return
	var count: int = maxi(1, roundi(length / Plant.BAY))
	var width: float = length / count
	for i in count:
		var at: Vector2 = origin + dir * (start + (i + 0.5) * width)
		var id: String = "low_wall" if low else Plant.WALLS[(i + turn) % Plant.WALLS.size()]
		_plant_stand(root, F.mesh(id), at, inward, width / Plant.BAY, low)
		if not low:
			var warm: bool = id in ["wall", "shutter", "board"]
			lamps.append(_plant_lamp(at, inward, Color(1.0, 0.65, 0.3) if warm else Color(0.35, 0.8, 1.0), 2.2 if warm else 2.0, 6.0, false))


static func _plant_stand(root: Node3D, mesh: ArrayMesh, at: Vector2, inward: Vector2, stretch: float, low: bool) -> void:
	var outward: Vector2 = -inward if inward != Vector2.ZERO else Vector2(0, 1)
	var back: float = 1.35 if low else 1.4
	var spot: Vector2 = at + outward * back
	var drawn := MeshInstance3D.new()
	drawn.mesh = mesh
	var facing := Basis(Vector3.UP, atan2(outward.x, outward.y)) * Basis.from_scale(Vector3(stretch, 1.0, 1.0))
	drawn.transform = Transform3D(facing, Vector3(spot.x, 0.0, spot.y))
	drawn.layers = Kit.Toon.DRAW_LAYER
	drawn.material_override = Kit.paint()
	root.add_child(drawn)


static func _plant_lamp(at: Vector2, inward: Vector2, colour: Color, energy: float, reach: float, low: bool) -> Dictionary:
	var out: Vector2 = at - inward * 1.6
	return {"at": Vector3(out.x, 1.2 if low else 3.0, out.y), "kind": {"energy": energy, "reach": reach}, "colour": colour}
