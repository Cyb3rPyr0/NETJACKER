class_name EnvFloor
extends RefCounted
## Lays grey floor tiles inside a room outline. Every tile covers whole 2 m cells, so edges always meet.
## The walkway between the doors stays plain. Same seed lays the same floor.

const PATH_HALF_WIDTH := 1.5
const PATH_TILE := "a"
const SMALL: Array[String] = ["a", "a", "b", "c", "e", "f", "g", "h", "i", "j"]
## Cells covered by each larger tile, before turning.
const LARGE: Dictionary = {
	"4x4-a": Vector2i(2, 2),
	"4x4-b": Vector2i(2, 2),
	"2x4-a": Vector2i(1, 2),
	"2x4-b": Vector2i(1, 2),
}
const HOLES: Dictionary = {
	"hole-2x2": Vector2i(1, 1),
	"hole-2x4": Vector2i(1, 2),
	"hole-4x4": Vector2i(2, 2),
}
## One of each large tile for about this many cells.
const CELLS_PER_LARGE := 26.0
const CELLS_PER_HOLE := 45.0

## Only characters that walk collide with this layer. Shots and flyers cross it.
const HOLE_LAYER := 8
const HOLE_HEIGHT := 1.2
## Free floor kept between a hole's rim and the doors, the room middle and the next hole.
const HOLE_DOOR_GAP := 3.6
const HOLE_SPAWN_GAP := 2.8
const HOLE_GAP := 2.4
## Shop stands and rewards line up here, so the ground stays whole.
const STANDS := Rect2(-5.4, -0.8, 10.8, 3.6)
const STANDS_GAP := 1.0
## The secret stash stands in this corner.
const STASH := Vector2(1.6, 1.6)

## Returns every hole as {at, radius}. Nothing should stand inside one.
static func build(parent: Node3D, outline: PackedVector2Array, doors: Array, seed_value: int, holes: bool = true) -> Array[Dictionary]:
	var root := Node3D.new()
	root.name = "EnvFloor"
	parent.add_child(root)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value + 91
	var bounds := Rect2(outline[0], Vector2.ZERO)
	for point in outline:
		bounds = bounds.expand(point)
	var count := Vector2i((bounds.size / EnvPanels.TILE).round())
	var step := Vector2(bounds.size.x / count.x, bounds.size.y / count.y)
	var places: Dictionary = {}
	var open: Dictionary = {}
	for x in count.x:
		for y in count.y:
			var at := bounds.position + Vector2((x + 0.5) * step.x, (y + 0.5) * step.y)
			var corners: int = 0
			for corner in [Vector2(-0.4, -0.4), Vector2(0.4, -0.4), Vector2(0.4, 0.4), Vector2(-0.4, 0.4)]:
				if Geometry2D.is_point_in_polygon(at + corner * step, outline):
					corners += 1
			if corners == 0:
				continue
			if corners < 4:
				_cut_tile(root, _place(at, rng.randi_range(0, 3), step), at, outline)
			elif on_path(at, doors):
				_lay(places, PATH_TILE, _place(at, rng.randi_range(0, 3), step))
			else:
				open[Vector2i(x, y)] = true
	var broken: Array[Dictionary] = []
	var area: int = open.size()
	if holes:
		var kinds: Array = _shuffled(HOLES.keys(), rng)
		for i in clampi(roundi(area / CELLS_PER_HOLE), 1, kinds.size()):
			_fit(places, open, kinds[i], HOLES[kinds[i]], bounds, step, rng, doors, broken)
	for id in LARGE:
		for i in maxi(1, roundi(area / CELLS_PER_LARGE)):
			_fit(places, open, id, LARGE[id], bounds, step, rng, doors, broken)
	for cell in open:
		_lay(places, SMALL[rng.randi_range(0, SMALL.size() - 1)], _place(_middle(cell, Vector2i.ONE, bounds, step), rng.randi_range(0, 3), step))
	for id in places:
		var laid: Array[Transform3D] = []
		laid.assign(places[id])
		EnvPanels.scatter(root, EnvPanels.floor_mesh(id), laid)
	for hole in broken:
		_block_hole(root, hole)
	return broken

## Puts one tile on free cells picked at random. Skips it when nothing fits.
static func _fit(places: Dictionary, open: Dictionary, id: String, size: Vector2i, bounds: Rect2, step: Vector2, rng: RandomNumberGenerator, doors: Array, broken: Array[Dictionary]) -> void:
	for start in _shuffled(open.keys(), rng):
		var turn: int = rng.randi_range(0, 3)
		for swap in ([0, 1] if size.x != size.y else [0]):
			var quarter: int = (turn + swap) % 4
			var span: Vector2i = size if quarter % 2 == 0 else Vector2i(size.y, size.x)
			var cells: Array[Vector2i] = []
			for x in span.x:
				for y in span.y:
					if open.has(start + Vector2i(x, y)):
						cells.append(start + Vector2i(x, y))
			if cells.size() < span.x * span.y:
				continue
			var place := _place(_middle(start, span, bounds, step), quarter, step)
			if HOLES.has(id):
				var gap: AABB = EnvPanels.hole_bounds(id)
				var middle: Vector3 = place * gap.get_center()
				var hole := {"at": Vector3(middle.x, 0.0, middle.z), "radius": maxf(gap.size.x, gap.size.z) * 0.5}
				if not _clear_for_hole(hole, doors, broken, bounds):
					continue
				broken.append(hole)
			for cell in cells:
				open.erase(cell)
			_lay(places, id, place)
			return

static func _lay(places: Dictionary, id: String, place: Transform3D) -> void:
	if not places.has(id):
		places[id] = []
	places[id].append(place)

static func _middle(cell: Vector2i, span: Vector2i, bounds: Rect2, step: Vector2) -> Vector2:
	return bounds.position + (Vector2(cell) + Vector2(span) * 0.5) * step

static func _place(at: Vector2, quarter: int, step: Vector2) -> Transform3D:
	var stretch := Vector3(step.x / EnvPanels.TILE, 1.0, step.y / EnvPanels.TILE)
	return Transform3D(Basis(Vector3.UP, quarter * PI * 0.5).scaled(stretch), Vector3(at.x, -EnvPanels.FLOOR_DROP, at.y))

static func _shuffled(list: Array, rng: RandomNumberGenerator) -> Array:
	var mixed: Array = list.duplicate()
	for i in range(mixed.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var held: Variant = mixed[i]
		mixed[i] = mixed[j]
		mixed[j] = held
	return mixed

## True on the straight walk from any door to the middle of the room.
static func on_path(at: Vector2, doors: Array, spare: float = 0.0) -> bool:
	for door in doors:
		var near: Vector2 = Geometry2D.get_closest_point_to_segment(at, door.position, Vector2.ZERO)
		if at.distance_to(near) < PATH_HALF_WIDTH + spare:
			return true
	return at.length() < PATH_HALF_WIDTH + spare

static func _clear_for_hole(hole: Dictionary, doors: Array, broken: Array[Dictionary], bounds: Rect2) -> bool:
	var at := Vector2(hole.at.x, hole.at.z)
	var radius: float = hole.radius
	if at.length() - radius < HOLE_SPAWN_GAP or at.distance_to(bounds.position + STASH) - radius < 1.2:
		return false
	if at.distance_to(at.clamp(STANDS.position, STANDS.end)) - radius < STANDS_GAP:
		return false
	for door in doors:
		if at.distance_to(door.position) - radius < HOLE_DOOR_GAP:
			return false
	for other in broken:
		if hole.at.distance_to(other.at) - radius - float(other.radius) < HOLE_GAP:
			return false
	return true

## Round, so a walker that runs into a hole slides past it.
static func _block_hole(root: Node3D, hole: Dictionary) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = HOLE_LAYER
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var post := CylinderShape3D.new()
	post.radius = hole.radius
	post.height = HOLE_HEIGHT
	shape.shape = post
	body.add_child(shape)
	body.position = hole.at + Vector3(0.0, HOLE_HEIGHT * 0.5, 0.0)
	root.add_child(body)

## A tile under a slanted wall. Only the half inside the room is drawn.
static func _cut_tile(root: Node3D, place: Transform3D, at: Vector2, outline: PackedVector2Array) -> void:
	var tile: MeshInstance3D = EnvPanels.single(EnvPanels.floor_mesh("a"), place)
	var best: float = INF
	for i in outline.size():
		var a: Vector2 = outline[i]
		var b: Vector2 = outline[(i + 1) % outline.size()]
		var away: float = at.distance_to(Geometry2D.get_closest_point_to_segment(at, a, b))
		if away >= best:
			continue
		best = away
		var inward: Vector2 = EnvWalls.inward_of(a, b, outline)
		var paint: ShaderMaterial = EnvPanels.material().duplicate() as ShaderMaterial
		paint.set_shader_parameter("cut", Vector3(inward.x, inward.y, inward.dot(a)))
		tile.material_override = paint
	root.add_child(tile)
