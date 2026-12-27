class_name EnvWalls
extends RefCounted
## Stands grey wall panels along a room outline. Doors get a doorway panel around the opening.

const HEIGHT := EnvPanels.WALL_HEIGHT
## The solid part behind a panel is thicker than the panel, so nothing slips through at speed.
const SOLID_THICK := 0.42
const SOLID_HEIGHT := 3.2
const PANELS: Array[String] = ["a", "c", "b", "d"]

static func build(parent: Node3D, outline: PackedVector2Array, doors: Array, seed_value: int) -> void:
	var root := Node3D.new()
	root.name = "EnvWalls"
	parent.add_child(root)
	var places: Dictionary = {}
	for i in outline.size():
		_edge(root, outline[i], outline[(i + 1) % outline.size()], outline, doors, seed_value + i, places)
		_corner(root, outline, i)
	for mesh in places:
		var stood: Array[Transform3D] = []
		stood.assign(places[mesh])
		EnvPanels.scatter(root, mesh, stood)

static func inward_of(a: Vector2, b: Vector2, outline: PackedVector2Array) -> Vector2:
	var inward: Vector2 = (b - a).normalized().orthogonal()
	return inward if Geometry2D.is_point_in_polygon((a + b) * 0.5 + inward * 0.3, outline) else -inward

## Doorways on one side of the outline, in order, as {at, style}.
static func gaps_on(a: Vector2, b: Vector2, doors: Array) -> Array:
	var length: float = a.distance_to(b)
	var dir: Vector2 = (b - a) / length
	var gaps: Array = []
	for door in doors:
		var along: float = (door.position - a).dot(dir)
		if along > 0.0 and along < length and (a + dir * along).distance_to(door.position) < 0.35:
			gaps.append({"at": along, "style": str(door.get("style", "a"))})
	gaps.sort_custom(func(x, y): return float(x.at) < float(y.at))
	return gaps

static func _edge(root: Node3D, a: Vector2, b: Vector2, outline: PackedVector2Array, doors: Array, turn: int, places: Dictionary) -> void:
	var length: float = a.distance_to(b)
	if length < 0.05:
		return
	var dir: Vector2 = (b - a) / length
	var inward: Vector2 = inward_of(a, b, outline)
	var cursor: float = 0.0
	var gaps: Array = gaps_on(a, b, doors)
	for gap in gaps:
		var half: float = EnvPanels.TILE * 0.5
		_run(a, dir, inward, cursor, float(gap.at) - half, turn, places)
		_stand(places, EnvPanels.door_wall_mesh(gap.style), a + dir * float(gap.at), inward, 1.0)
		_solid(root, a, dir, inward, cursor, float(gap.at) - EnvPanels.DOOR_OPENING * 0.5)
		_solid(root, a, dir, inward, float(gap.at) - EnvPanels.DOOR_OPENING * 0.5, float(gap.at) + EnvPanels.DOOR_OPENING * 0.5, EnvPanels.DOOR_HEIGHT)
		cursor = float(gap.at) + half
	_run(a, dir, inward, cursor, length, turn + 1, places)
	var last: float = 0.0 if gaps.is_empty() else float(gaps[-1].at) + EnvPanels.DOOR_OPENING * 0.5
	_solid(root, a, dir, inward, last, length)

## Fits whole panels between two points. They stretch a little rather than being cut.
static func _run(origin: Vector2, dir: Vector2, inward: Vector2, start: float, end: float, turn: int, places: Dictionary) -> void:
	var length: float = end - start
	if length < 0.05:
		return
	var count: int = maxi(1, roundi(length / EnvPanels.TILE))
	var width: float = length / count
	for i in count:
		var id: String = PANELS[(i + turn) % PANELS.size()]
		_stand(places, EnvPanels.wall_mesh(id), origin + dir * (start + (i + 0.5) * width), inward, width / EnvPanels.TILE)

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
	var plug := Vector2(at.x, at.y) + out.normalized() * SOLID_THICK * 0.5 * sqrt(2.0)
	box(root, Vector3(plug.x, SOLID_HEIGHT * 0.5, plug.y), Vector3(SOLID_THICK, SOLID_HEIGHT, SOLID_THICK), 0.0)

static func _solid(root: Node3D, origin: Vector2, dir: Vector2, inward: Vector2, start: float, end: float, bottom: float = 0.0) -> void:
	if end - start < 0.02:
		return
	var mid: Vector2 = origin + dir * (start + end) * 0.5 - inward * SOLID_THICK * 0.5
	box(root, Vector3(mid.x, (SOLID_HEIGHT + bottom) * 0.5, mid.y), Vector3(SOLID_THICK, SOLID_HEIGHT - bottom, end - start), atan2(dir.x, dir.y))

static func box(root: Node3D, at: Vector3, size: Vector3, yaw: float) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	body.position = at
	body.rotation.y = yaw
	root.add_child(body)
