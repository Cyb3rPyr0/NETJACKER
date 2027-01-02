extends RefCounted
## A few tiny theme pieces on the floor. They have no collision and stay off doors, paths and tells.

const Props := preload("res://scripts/render/test_prop_models.gd")
const Path := preload("res://scripts/render/env/env_path.gd")
const SCALE := 1.15
const PIECES: Dictionary = {
	"forge": ["forge-clutter-slag", "forge-clutter-bolts", "forge-clutter-coupon"],
	"market": ["market-clutter-cup", "market-clutter-bag", "market-clutter-wrapper"],
	"vault": ["vault-clutter-drive", "vault-clutter-plug", "vault-clutter-tag"],
	"clinic": ["clinic-clutter-vial", "clinic-clutter-pack", "clinic-clutter-tray"],
	"undercity": ["undercity-clutter-can", "undercity-clutter-rag", "undercity-clutter-shard", "undercity-clutter-bottle"],
	"transit": ["transit-clutter-ticket", "transit-clutter-cup", "transit-clutter-tag"],
	"casino": ["casino-clutter-chips", "casino-clutter-card", "casino-clutter-die"],
	"station": ["station-clutter-ration", "station-clutter-clip", "station-clutter-bolt"],
	"dojo": ["dojo-clutter-cup", "dojo-clutter-wrap", "dojo-clutter-incense"],
}

## Places sparse clutter in the current room. Returns the spots used.
static func dress(parent: Node3D, biome: String, outline: PackedVector2Array, doors: Array, middle: Vector2, stash: Vector2, props: Array, holes: Array, theme: String, seed_value: int) -> Array[Dictionary]:
	var spots: Array[Dictionary] = []
	if not PIECES.has(biome) or theme == "malware" or outline.is_empty():
		return spots
	var old := parent.get_node_or_null("EnvClutter")
	if old != null:
		old.free()
	var area := 0.0
	for i in outline.size():
		area += outline[i].cross(outline[(i + 1) % outline.size()]) * 0.5
	area = absf(area)
	var want := _want(biome, theme, area)
	if want <= 0:
		return spots
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 1301 + 47
	var anchors: Array[Vector2] = []
	for fit in EnvBiome.fittings:
		anchors.append(fit.at)
	for prop in props:
		var at: Vector3 = prop.at
		anchors.append(Vector2(at.x, at.z))
	var placed: Array[Vector2] = []
	# Most pieces sit beside something already in the room.
	var beside := maxi(want - 1, 1)
	var order: Array = anchors.duplicate()
	_shuffle(order, rng)
	for anchor in order:
		if placed.size() >= beside:
			break
		var spot := _beside(anchor, outline, doors, middle, stash, props, holes, placed, rng)
		if spot != Vector2.INF:
			placed.append(spot)
	# One piece can sit in a large empty patch.
	var tries := 0
	while placed.size() < want and tries < 40:
		tries += 1
		var spot := _open(outline, doors, middle, stash, props, holes, placed, anchors, rng)
		if spot != Vector2.INF:
			placed.append(spot)
	if placed.is_empty():
		return spots
	var holder := Node3D.new()
	holder.name = "EnvClutter"
	parent.add_child(holder)
	var kinds: Array = PIECES[biome]
	for i in placed.size():
		var stem: String = kinds[rng.randi_range(0, kinds.size() - 1)]
		var piece: Node3D = Props.clutter(stem, biome)
		piece.scale = Vector3.ONE * SCALE
		piece.position = Vector3(placed[i].x, 0.0, placed[i].y)
		piece.rotation.y = rng.randf() * TAU
		holder.add_child(piece)
		spots.append({"stem": stem, "at": placed[i]})
	return spots

static func _want(biome: String, theme: String, area: float) -> int:
	var n := 4 if biome == "undercity" else 3
	if theme == "boss":
		n = 2
	elif theme in ["shop", "item", "cache"]:
		n = 2
	elif area > 480.0 and biome == "undercity":
		n = 4
	return n

static func _beside(anchor: Vector2, outline: PackedVector2Array, doors: Array, middle: Vector2, stash: Vector2, props: Array, holes: Array, placed: Array[Vector2], rng: RandomNumberGenerator) -> Vector2:
	for i in 8:
		var way := Vector2.from_angle(rng.randf() * TAU)
		var at := anchor + way * rng.randf_range(0.7, 1.15)
		if _clear(at, outline, doors, middle, stash, props, holes, placed):
			return at
	return Vector2.INF

static func _open(outline: PackedVector2Array, doors: Array, middle: Vector2, stash: Vector2, props: Array, holes: Array, placed: Array[Vector2], anchors: Array[Vector2], rng: RandomNumberGenerator) -> Vector2:
	var bounds := Rect2(outline[0], Vector2.ZERO)
	for p in outline:
		bounds = bounds.expand(p)
	var at := Vector2(rng.randf_range(bounds.position.x, bounds.end.x), rng.randf_range(bounds.position.y, bounds.end.y))
	if not _clear(at, outline, doors, middle, stash, props, holes, placed):
		return Vector2.INF
	# Prefer floor that is actually empty, not another pile beside a prop.
	for anchor in anchors:
		if at.distance_to(anchor) < 2.2:
			return Vector2.INF
	return at

static func _clear(at: Vector2, outline: PackedVector2Array, doors: Array, middle: Vector2, stash: Vector2, props: Array, holes: Array, placed: Array[Vector2]) -> bool:
	if not Geometry2D.is_point_in_polygon(at, outline):
		return false
	if EnvShapes.wall_distance(outline, at) < 0.85:
		return false
	if at.distance_to(middle) < 2.8 or at.distance_to(stash) < 1.4:
		return false
	if EnvFloor.on_path(at, doors, middle, 0.25):
		return false
	for door in doors:
		var pos: Vector2 = door.position if door.has("position") else Vector2(door.at.x, door.at.z)
		if at.distance_to(pos) < 2.8:
			return false
	if Path.active() and Path.touches(Rect2(at - Vector2(0.28, 0.28), Vector2(0.56, 0.56)), 0.2):
		return false
	if EnvFloor.pad.has_area() and EnvFloor.pad.grow(0.4).has_point(at):
		return false
	for cell in EnvFloor.wet_cells:
		if at.distance_to(cell) < 1.3:
			return false
	for cell in EnvFloor.tube_cells:
		if at.distance_to(cell) < 0.7:
			return false
	for bridge in EnvFloor.bridges_at:
		if at.distance_to(bridge) < 2.2:
			return false
	for point in EnvFloor.walkways:
		if at.distance_to(point) < 1.0:
			return false
	for hole in holes:
		if at.distance_to(Vector2(hole.at.x, hole.at.z)) < float(hole.radius) + 0.6:
			return false
	for fit in EnvBiome.fittings:
		var half: Vector2 = fit.size * 0.5 + Vector2(0.35, 0.35)
		var local: Vector2 = (at - fit.at).rotated(-float(fit.turn))
		if absf(local.x) < half.x and absf(local.y) < half.y:
			return false
	for prop in props:
		var pat: Vector3 = prop.at
		if at.distance_to(Vector2(pat.x, pat.z)) < 0.85:
			return false
	for other in placed:
		if at.distance_to(other) < 1.1:
			return false
	return true

static func _shuffle(list: Array, rng: RandomNumberGenerator) -> void:
	for i in range(list.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var hold = list[i]
		list[i] = list[j]
		list[j] = hold
