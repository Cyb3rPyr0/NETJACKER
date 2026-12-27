class_name EnvFloor
extends RefCounted
## Lays grey floor tiles inside a room outline. The walkway between the doors stays plain.
## Same seed lays the same floor.

const PATH_HALF_WIDTH := 1.5
const HOLE_RADIUS := 0.46
const HOLE_DOOR_GAP := 4.5
const HOLE_SPAWN_GAP := 3.5
const MAX_HOLES := 2

## Returns the centres of the broken tiles, which nothing should stand on.
static func build(parent: Node3D, outline: PackedVector2Array, doors: Array, seed_value: int, holes: bool = true) -> Array[Vector3]:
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
	var places: Dictionary = {"a": [], "b": [], "c": [], "d": []}
	var broken: Array[Vector3] = []
	for x in count.x:
		for y in count.y:
			var at := bounds.position + Vector2((x + 0.5) * step.x, (y + 0.5) * step.y)
			var turn: int = rng.randi_range(0, 3)
			var roll: float = rng.randf()
			var corners: int = 0
			for corner in [Vector2(-0.4, -0.4), Vector2(0.4, -0.4), Vector2(0.4, 0.4), Vector2(-0.4, 0.4)]:
				if Geometry2D.is_point_in_polygon(at + corner * step, outline):
					corners += 1
			if corners == 0:
				continue
			var place := Transform3D(Basis(Vector3.UP, turn * PI * 0.5).scaled(Vector3(step.x / EnvPanels.TILE, 1.0, step.y / EnvPanels.TILE)), Vector3(at.x, -EnvPanels.FLOOR_DROP, at.y))
			if corners < 4:
				_cut_tile(root, place, at, outline)
				continue
			var id: String = "a"
			if not on_path(at, doors):
				if holes and roll > 0.9 and broken.size() < MAX_HOLES and _clear_for_hole(at, doors, broken):
					id = "d"
					broken.append(Vector3(at.x, 0.0, at.y))
				elif roll < 0.3:
					id = "b"
				elif roll < 0.55:
					id = "c"
			(places[id] as Array).append(place)
	for id in places:
		var laid: Array[Transform3D] = []
		laid.assign(places[id])
		if not laid.is_empty():
			EnvPanels.scatter(root, EnvPanels.floor_mesh(id), laid)
	for at in broken:
		_block_hole(root, at)
	return broken

## True on the straight walk from any door to the middle of the room.
static func on_path(at: Vector2, doors: Array, spare: float = 0.0) -> bool:
	for door in doors:
		var near: Vector2 = Geometry2D.get_closest_point_to_segment(at, door.position, Vector2.ZERO)
		if at.distance_to(near) < PATH_HALF_WIDTH + spare:
			return true
	return at.length() < PATH_HALF_WIDTH + spare

static func _clear_for_hole(at: Vector2, doors: Array, broken: Array[Vector3]) -> bool:
	if at.length() < HOLE_SPAWN_GAP:
		return false
	for door in doors:
		if at.distance_to(door.position) < HOLE_DOOR_GAP:
			return false
	for other in broken:
		if at.distance_to(Vector2(other.x, other.z)) < EnvPanels.TILE * 2.5:
			return false
	return true

## Knee-high, so nobody walks over the hole but shots still cross it.
static func _block_hole(root: Node3D, at: Vector3) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var post := CylinderShape3D.new()
	post.radius = HOLE_RADIUS
	post.height = 0.3
	shape.shape = post
	body.add_child(shape)
	body.position = at + Vector3(0.0, 0.15, 0.0)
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
