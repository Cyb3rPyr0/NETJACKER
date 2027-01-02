class_name EnvEdge
extends RefCounted
## Raised border between the floor and the walls: straight runs, corner blocks and door thresholds.

const DEPTH := 0.42
const LONG := EnvPanels.TILE * 2.0
## Stops feet at the border. Shots fly over it and hit the wall.
const SOLID_HEIGHT := 0.58
## Lifts corner blocks a hair, so their tops never flicker against a run they overlap.
const CORNER_LIFT := 0.004

## Raised strips at plain doors read as lit spokes on the floor.
static func _wants_door_sill() -> bool:
	if EnvInterior.theme in EnvShapes.SPECIAL or EnvInterior.theme == "fight":
		return false
	if EnvPanels.Later.has(EnvPanels.biome) and EnvInterior.theme == EnvPanels.biome:
		return false
	return true

static func build(parent: Node3D, outline: PackedVector2Array, doors: Array, drains: Array = []) -> void:
	var openings: Array = doors.duplicate()
	for drain in drains:
		openings.append({"position": drain.at, "culvert": true})
	var root := Node3D.new()
	root.name = "EnvEdge"
	parent.add_child(root)
	var places: Dictionary = {}
	for i in outline.size():
		var a: Vector2 = outline[i]
		var b: Vector2 = outline[(i + 1) % outline.size()]
		var dir: Vector2 = (b - a).normalized()
		var inward: Vector2 = EnvWalls.inward_of(a, b, outline)
		var end: float = a.distance_to(b) - _tuck(outline, (i + 1) % outline.size())
		var cursor: float = _tuck(outline, i)
		for gap in EnvWalls.gaps_on(a, b, openings):
			var half: float = EnvPanels.TILE * 0.5
			_run(places, a, dir, inward, cursor, float(gap.at) - half)
			# A culvert carries its own water through this gap.
			if not gap.culvert and _wants_door_sill():
				_put(places, EnvPanels.edge_mesh("door"), a + dir * float(gap.at), inward, 1.0)
			cursor = float(gap.at) + half
		_run(places, a, dir, inward, cursor, end)
		_corner(places, outline, i)
	for mesh in places:
		var laid: Array[Transform3D] = []
		laid.assign(places[mesh])
		EnvPanels.scatter(root, mesh, laid)

## The solid part of the border, with an opening at every door.
static func solids(parent: Node3D, outline: PackedVector2Array, doors: Array) -> void:
	var root := Node3D.new()
	root.name = "EnvEdgeSolids"
	parent.add_child(root)
	var half: float = EnvPanels.DOOR_OPENING * 0.5
	for i in outline.size():
		var a: Vector2 = outline[i]
		var b: Vector2 = outline[(i + 1) % outline.size()]
		var dir: Vector2 = (b - a).normalized()
		var inward: Vector2 = EnvWalls.inward_of(a, b, outline)
		var from: float = 0.0
		for gap in EnvWalls.gaps_on(a, b, doors):
			_solid(root, a, dir, inward, from, float(gap.at) - half)
			from = float(gap.at) + half
		_solid(root, a, dir, inward, from, a.distance_to(b))

## The outline pushed outward by the border, where the walls stand.
static func outer(outline: PackedVector2Array) -> PackedVector2Array:
	var grown := PackedVector2Array()
	for i in outline.size():
		var before: Vector2 = EnvWalls.inward_of(outline[i - 1], outline[i], outline)
		var after: Vector2 = EnvWalls.inward_of(outline[i], outline[(i + 1) % outline.size()], outline)
		grown.append(outline[i] - (before + after) * DEPTH / (1.0 + before.dot(after)))
	return grown

## Where the room bends inward both runs would cover the corner block, so each stops short of it.
static func _tuck(outline: PackedVector2Array, i: int) -> float:
	var before: Vector2 = EnvWalls.inward_of(outline[i - 1], outline[i], outline)
	var onward: Vector2 = outline[(i + 1) % outline.size()] - outline[i]
	if before.dot(onward) > -0.01:
		return 0.0
	var turn: float = before.dot(EnvWalls.inward_of(outline[i], outline[(i + 1) % outline.size()], outline))
	return DEPTH * sqrt((1.0 - turn) / (1.0 + turn))

## Whole pieces only: long ones first, then a short one. They stretch a little rather than being cut.
static func _run(places: Dictionary, origin: Vector2, dir: Vector2, inward: Vector2, start: float, end: float) -> void:
	if end - start < 0.05:
		return
	var modules: int = maxi(1, roundi((end - start) / EnvPanels.TILE))
	var width: float = (end - start) / modules
	var i: int = 0
	while i < modules:
		var span: int = 2 if i + 2 <= modules else 1
		_put(places, EnvPanels.edge_mesh("straight-4m" if span == 2 else "straight"), origin + dir * (start + (i + span * 0.5) * width), inward, width / EnvPanels.TILE)
		i += span

static func _put(places: Dictionary, mesh: ArrayMesh, at: Vector2, inward: Vector2, stretch: float) -> void:
	var middle: Vector2 = at - inward * DEPTH * 0.5
	var facing := Basis(Vector3.UP, atan2(inward.x, inward.y)) * Basis.from_scale(Vector3(stretch, 1.0, 1.0))
	_add(places, mesh, Transform3D(facing, Vector3(middle.x, -EnvPanels.FLOOR_DROP, middle.y)))

## The cut side of the block points out of the room.
static func _corner(places: Dictionary, outline: PackedVector2Array, i: int) -> void:
	var before: Vector2 = EnvWalls.inward_of(outline[i - 1], outline[i], outline)
	var after: Vector2 = EnvWalls.inward_of(outline[i], outline[(i + 1) % outline.size()], outline)
	var out: Vector2 = -(before + after).normalized()
	var middle: Vector2 = outline[i] + out * DEPTH * 0.5 * sqrt(2.0)
	var yaw: float = atan2(out.x, out.y) - PI * 0.75
	_add(places, EnvPanels.edge_mesh("corner"), Transform3D(Basis(Vector3.UP, yaw), Vector3(middle.x, CORNER_LIFT - EnvPanels.FLOOR_DROP, middle.y)))

static func _add(places: Dictionary, mesh: ArrayMesh, place: Transform3D) -> void:
	if not places.has(mesh):
		places[mesh] = []
	places[mesh].append(place)

static func _solid(root: Node3D, origin: Vector2, dir: Vector2, inward: Vector2, start: float, end: float) -> void:
	if end - start < 0.02:
		return
	var mid: Vector2 = origin + dir * (start + end) * 0.5 - inward * DEPTH * 0.5
	EnvWalls.box(root, Vector3(mid.x, SOLID_HEIGHT * 0.5, mid.y), Vector3(DEPTH, SOLID_HEIGHT, end - start), atan2(dir.x, dir.y))
