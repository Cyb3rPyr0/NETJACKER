class_name EnvWalls
extends RefCounted
## Stands grey wall panels along a room outline. Doors get a doorway panel around the opening.

const HEIGHT := EnvPanels.WALL_HEIGHT
## The solid part behind a panel is thicker than the panel, so nothing slips through at speed.
const SOLID_THICK := 0.42
const SOLID_HEIGHT := 3.2
const PANELS: Array[String] = ["a", "c", "b", "d"]
## The panels that have a long lamp.
const LAMPED: Array[String] = ["a", "c"]
## One wall panel in this many has its lamp on.
const LAMP_EVERY := 5

static func build(parent: Node3D, outline: PackedVector2Array, doors: Array, seed_value: int) -> Array[Dictionary]:
	var root := Node3D.new()
	root.name = "EnvWalls"
	parent.add_child(root)
	var places: Dictionary = {}
	var lamps: Array[Dictionary] = []
	var count: Array[int] = [seed_value % LAMP_EVERY]
	for i in outline.size():
		_edge(root, outline[i], outline[(i + 1) % outline.size()], outline, doors, seed_value + i, places, lamps, count)
		_corner(root, outline, i)
	for mesh in places:
		var stood: Array[Transform3D] = []
		stood.assign(places[mesh])
		EnvPanels.scatter(root, mesh, stood)
		_screens(root, mesh, stood)
	return lamps

## Wall panels are drawn as many copies, so each screen gets its own moving overlay.
static func _screens(root: Node3D, mesh: ArrayMesh, places: Array[Transform3D]) -> void:
	var probe := MeshInstance3D.new()
	probe.mesh = mesh
	var found: Array = preload("res://scripts/render/env/screen_detail.gd")._find(probe, "wall")
	probe.free()
	if found.is_empty():
		return
	for place in places:
		preload("res://scripts/render/env/screen_detail.gd").attach_at(root, place, found, "wall")

## The solid part of the walls, with an opening at every door.
static func solids(parent: Node3D, outline: PackedVector2Array, doors: Array) -> void:
	var root := Node3D.new()
	root.name = "EnvWallSolids"
	parent.add_child(root)
	var half: float = EnvPanels.DOOR_OPENING * 0.5
	for i in outline.size():
		var a: Vector2 = outline[i]
		var b: Vector2 = outline[(i + 1) % outline.size()]
		var dir: Vector2 = (b - a).normalized()
		var inward: Vector2 = inward_of(a, b, outline)
		var from: float = 0.0
		for gap in gaps_on(a, b, doors):
			_solid(root, a, dir, inward, from, float(gap.at) - half)
			_solid(root, a, dir, inward, float(gap.at) - half, float(gap.at) + half, EnvPanels.DOOR_HEIGHT)
			from = float(gap.at) + half
		_solid(root, a, dir, inward, from, a.distance_to(b))
		var out: Vector2 = -(inward_of(outline[i - 1], a, outline) + inward).normalized()
		var plug: Vector2 = a + out * SOLID_THICK * 0.5 * sqrt(2.0)
		box(root, Vector3(plug.x, SOLID_HEIGHT * 0.5, plug.y), Vector3(SOLID_THICK, SOLID_HEIGHT, SOLID_THICK), 0.0)

static func inward_of(a: Vector2, b: Vector2, outline: PackedVector2Array) -> Vector2:
	var inward: Vector2 = (b - a).normalized().orthogonal()
	return inward if Geometry2D.is_point_in_polygon((a + b) * 0.5 + inward * 0.3, outline) else -inward

## Doorways on one side of the outline, in order, as {at, style, kind}.
static func gaps_on(a: Vector2, b: Vector2, doors: Array) -> Array:
	var length: float = a.distance_to(b)
	var dir: Vector2 = (b - a) / length
	var gaps: Array = []
	for door in doors:
		var along: float = (door.position - a).dot(dir)
		if along > 0.0 and along < length and (a + dir * along).distance_to(door.position) < 0.35:
			gaps.append({"at": along, "style": str(door.get("style", "a")), "kind": str(door.get("kind", "")), "culvert": bool(door.get("culvert", false))})
	gaps.sort_custom(func(x, y): return float(x.at) < float(y.at))
	return gaps

static func _edge(root: Node3D, a: Vector2, b: Vector2, outline: PackedVector2Array, doors: Array, turn: int, places: Dictionary, lamps: Array[Dictionary], count: Array[int]) -> void:
	var length: float = a.distance_to(b)
	if length < 0.05:
		return
	var dir: Vector2 = (b - a) / length
	var inward: Vector2 = inward_of(a, b, outline)
	var cursor: float = 0.0
	var gaps: Array = gaps_on(a, b, doors)
	for gap in gaps:
		var half: float = EnvPanels.TILE * 0.5
		_run(a, dir, inward, cursor, float(gap.at) - half, turn, places, lamps, count)
		if gap.culvert:
			var mouth: Vector2 = a + dir * float(gap.at)
			_stand(places, EnvPanels.wall_mesh("culvert"), mouth, inward, 1.0)
			_culvert_torch(lamps, mouth, dir, inward, float(gap.at), length, gaps)
			cursor = float(gap.at) + half
			continue
		var lit: bool = gap.style == "a" and gap.kind == ""
		_stand(places, EnvPanels.door_wall_mesh(gap.style, lit), a + dir * float(gap.at), inward, 1.0)
		if lit or gap.kind != "":
			lamps.append(_lamp(a + dir * float(gap.at), inward, EnvLights.DOOR))
			lamps[-1]["theme"] = gap.kind
		cursor = float(gap.at) + half
	_run(a, dir, inward, cursor, length, turn + 1, places, lamps, count)

## Fits whole panels between two points. They stretch a little rather than being cut.
static func _run(origin: Vector2, dir: Vector2, inward: Vector2, start: float, end: float, turn: int, places: Dictionary, lamps: Array[Dictionary], count: Array[int]) -> void:
	var length: float = end - start
	if length < 0.05:
		return
	var panels: int = maxi(1, roundi(length / EnvPanels.TILE))
	var width: float = length / panels
	var mix: Array = EnvPanels.Later.look(EnvPanels.biome).get("panels", []) if EnvPanels.Later.has(EnvPanels.biome) else []
	for i in panels:
		var at: Vector2 = origin + dir * (start + (i + 0.5) * width)
		var lit: bool = count[0] % LAMP_EVERY == 0
		count[0] += 1
		var torch: bool = EnvPanels.biome == "undercity"
		var id: String = LAMPED[(i + turn) % LAMPED.size()] if lit and not torch else PANELS[(i + turn) % PANELS.size()]
		if not lit and not mix.is_empty():
			id = mix[(i + turn) % mix.size()]
		if EnvPanels.Later.HOMES.has(EnvPanels.biome):
			var own: Array = EnvPanels.Later.HOMES[EnvPanels.biome].panel(at, i + turn)
			id = own[0]
			lit = own[1]
		_stand(places, EnvPanels.wall_mesh(id, lit and not torch), at, inward, width / EnvPanels.TILE)
		if lit:
			lamps.append(_lamp(at, inward, EnvLights.WALL))

## Hangs a torch beside a culvert when none is close, so the grate can be seen.
static func _culvert_torch(lamps: Array[Dictionary], mouth: Vector2, dir: Vector2, inward: Vector2, at: float, length: float, gaps: Array) -> void:
	var here := Vector3(mouth.x, 1.9, mouth.y)
	for lamp in lamps:
		if (lamp.at as Vector3).distance_to(here) < 3.5:
			return
	for shift in [2.0, -2.0]:
		var spot: float = at + shift
		if spot < 0.8 or spot > length - 0.8:
			continue
		if gaps.any(func(gap: Dictionary) -> bool: return absf(float(gap.at) - spot) < 1.8):
			continue
		lamps.append(_lamp(mouth + dir * shift, inward, EnvLights.WALL))
		return

static func _lamp(at: Vector2, inward: Vector2, kind: Dictionary) -> Dictionary:
	var out: Vector2 = at + inward * 0.7
	return {"at": Vector3(out.x, 1.9, out.y), "kind": kind}

static func _stand(places: Dictionary, mesh: ArrayMesh, at: Vector2, inward: Vector2, stretch: float) -> void:
	var centre: Vector2 = at - inward * EnvPanels.WALL_THICK * 0.5
	var facing := Basis(Vector3.UP, atan2(inward.x, inward.y)) * Basis.from_scale(Vector3(stretch, 1.0, 1.0))
	if not places.has(mesh):
		places[mesh] = []
	places[mesh].append(Transform3D(facing, Vector3(centre.x, 0.0, centre.y)))

static func _corner(root: Node3D, outline: PackedVector2Array, i: int) -> void:
	var at: Vector2 = outline[i]
	var before: Vector2 = inward_of(outline[i - 1], at, outline)
	var after: Vector2 = inward_of(at, outline[(i + 1) % outline.size()], outline)
	var out: Vector2 = -(before + after).normalized() * EnvPanels.WALL_THICK * 0.5 * sqrt(2.0)
	root.add_child(EnvPanels.single(EnvPanels.corner_mesh(), Transform3D(Basis(Vector3.UP, atan2(before.x, before.y)), Vector3(at.x + out.x, 0.0, at.y + out.y))))

static func _solid(root: Node3D, origin: Vector2, dir: Vector2, inward: Vector2, start: float, end: float, bottom: float = 0.0) -> void:
	if end - start < 0.02:
		return
	var mid: Vector2 = origin + dir * (start + end) * 0.5 - inward * SOLID_THICK * 0.5
	box(root, Vector3(mid.x, (SOLID_HEIGHT + bottom) * 0.5, mid.y), Vector3(SOLID_THICK, SOLID_HEIGHT - bottom, end - start), atan2(dir.x, dir.y))

static func box(root: Node3D, at: Vector3, size: Vector3, yaw: float) -> StaticBody3D:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	body.position = at
	body.rotation.y = yaw
	root.add_child(body)
	return body
