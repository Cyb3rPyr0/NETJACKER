extends RefCounted
## Assembly plant rooms, built from the tutorial factory kit.

const Kit := preload("res://scripts/render/cutscene/cutscene_kit.gd")
const F := preload("res://scripts/render/cutscene/factory_kit.gd")
const BAY := 4.0
const WALLS: Array[String] = ["wall", "pods", "booth", "shutter", "board"]

static var _made: Dictionary = {}

## Tall factory bays, with the camera-side wall kept low.
static func walls(parent: Node3D, outline: PackedVector2Array, doors: Array, seed_value: int) -> Array[Dictionary]:
	var root := Node3D.new()
	root.name = "EnvWalls"
	parent.add_child(root)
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
			_run(root, a, dir, inward, cursor, float(gap.at) - half, low, n, lamps)
			_stand(root, door_wall(low), a + dir * float(gap.at), inward, 1.0)
			lamps.append(_lamp(a + dir * float(gap.at), inward, Color(0.35, 0.8, 1.0), 2.0, 6.0))
			cursor = float(gap.at) + half
			n += 1
		_run(root, a, dir, inward, cursor, length, low, n, lamps)
		_stand(root, F.mesh("corner"), a, Vector2(0, 1), 1.0)
	var mid := Vector2.ZERO
	for p in outline:
		mid += p
	mid /= outline.size()
	for spot in [Vector2(-0.35, -0.25), Vector2(0.35, -0.25), Vector2(-0.35, 0.3), Vector2(0.35, 0.3)]:
		var at: Vector2 = mid + spot * Vector2(8, 6)
		lamps.append({"at": Vector3(at.x, 5.0, at.y), "kind": {"energy": 1.2, "reach": 10.0}, "colour": Color(0.8, 0.9, 1.0)})
	return lamps

static func floor(root: Node3D, outline: PackedVector2Array, seed_value: int) -> void:
	var k = F.new()
	k.ink = false
	var rim := outline
	outline = EnvEdge.outer(outline)
	var grown := PackedVector2Array()
	var centre := Vector2.ZERO
	for p in outline:
		centre += p
	centre /= outline.size()
	for p in outline:
		grown.append(p + (p - centre).normalized() * 0.35)
	outline = grown
	var index := Geometry2D.triangulate_polygon(outline)
	for i in range(0, index.size(), 3):
		var tri: Array = [outline[index[i]], outline[index[i + 1]], outline[index[i + 2]]]
		if (tri[1] - tri[0]).cross(tri[2] - tri[0]) < 0.0:
			tri.reverse()
		k.shape(tri, -0.01, Kit.GRIME)
	var bounds := Rect2(outline[0], Vector2.ZERO)
	for p in outline:
		bounds = bounds.expand(p)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 31 + 977
	var x := bounds.position.x + 0.7
	while x < bounds.end.x:
		var z := bounds.position.y + 0.7
		while z < bounds.end.y:
			var c := Vector2(x, z)
			if Geometry2D.is_point_in_polygon(c, outline):
				var r := rng.randf()
				var tone: int = Kit.IRON if r < 0.7 else (Kit.STONE if r < 0.85 else Kit.RUST)
				k.patch(Vector3(c.x, 0.0, c.y), 1.94, 1.94, tone)
				for s in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
					k.patch(Vector3(c.x + s.x * 0.85, 0.004, c.y + s.y * 0.85), 0.07, 0.07, Kit.GRIME)
				if r > 0.93:
					k.patch(Vector3(c.x, 0.008, c.y), 1.4, 1.0, Kit.BLACK)
					for n in 9:
						k.patch(Vector3(c.x - 0.6 + n * 0.15, 0.012, c.y), 0.07, 0.95, Kit.GREY)
			z += 2.0
		x += 2.0
	for i in rim.size():
		var a: Vector2 = rim[i]
		var b: Vector2 = rim[(i + 1) % rim.size()]
		var inward: Vector2 = EnvWalls.inward_of(a, b, rim)
		var m: Vector2 = (a + b) * 0.5 + inward * 0.22
		var along_z: bool = absf(a.x - b.x) < 0.1
		k.band(Vector3(m.x, 0.016, m.y), a.distance_to(b), 0.3, along_z)
		var m2: Vector2 = (a + b) * 0.5 + inward * 0.6
		k.patch(Vector3(m2.x, 0.016, m2.y), 0.06 if along_z else a.distance_to(b) - 1.2, a.distance_to(b) - 1.2 if along_z else 0.06, Kit.OCHRE)
	var mid := bounds.get_center()
	if bounds.size.x > 8.0 and bounds.size.y > 8.0:
		var half := Vector2(minf(bounds.size.x, 14.0), minf(bounds.size.y, 10.0)) * 0.32
		k.band(Vector3(mid.x, 0.016, mid.y - half.y), half.x * 2.0, 0.3, false)
		k.band(Vector3(mid.x, 0.016, mid.y + half.y), half.x * 2.0, 0.3, false)
		k.band(Vector3(mid.x - half.x, 0.016, mid.y), half.y * 2.0, 0.3, true)
		k.band(Vector3(mid.x + half.x, 0.016, mid.y), half.y * 2.0, 0.3, true)
		var c := Vector3(mid.x, 0.018, mid.y)
		k.arc(c, 3.0, 3.2, Kit.OCHRE, 48)
		k.arc(c + Vector3(0, 0.004, 0), 1.8, 1.9, Kit.STONE, 40)
		k.arc(c + Vector3(0, 0.004, 0), 0.7, 0.82, Kit.OCHRE, 24)
		for i in 4:
			var a := TAU * i / 4.0 + PI / 4.0
			k.arc(c + Vector3(0, 0.006, 0), 2.2, 2.28, Kit.G_CYAN, 8, a - 0.4, a + 0.4)
	var drawn := MeshInstance3D.new()
	drawn.mesh = k.commit()
	drawn.material_override = Kit.paint()
	root.add_child(drawn)

static func prop(stem: String) -> Node3D:
	var piece := stem.trim_prefix("plant-")
	var root := Node3D.new()
	root.name = stem
	match piece:
		"crates":
			_add(root, F.mesh("crate"), Vector3.ZERO)
			_add(root, F.mesh("crate_small"), Vector3(0.05, 0.98, 0.02))
		"rack", "rack2":
			_add(root, F.mesh("shelf"), Vector3.ZERO)
		"shop-shelf":
			_add(root, _shelf(2.5), Vector3.ZERO)
		"shop-shelf-wide":
			_add(root, _shelf(3.6), Vector3.ZERO)
		"shop-shelf-small":
			_add(root, _shelf(2.0), Vector3.ZERO)
		"bench":
			_add(root, F.mesh("bench"), Vector3.ZERO)
		"shop-counter":
			_add(root, _counter(3.1), Vector3.ZERO)
		"shop-counter-wide":
			_add(root, _counter(3.6), Vector3.ZERO)
		"arm":
			_add(root, F.mesh("press"), Vector3.ZERO)
			_add(root, F.mesh("ram"), Vector3(0, 2.2, 0))
		"item-shrine":
			_add(root, _shrine(), Vector3.ZERO)
		"belt":
			_add(root, F.mesh("tunnel"), Vector3.ZERO)
		"frame":
			_add(root, F.mesh("block"), Vector3.ZERO)
		"tank", "canister":
			_add(root, F.mesh("tanks"), Vector3.ZERO)
		"console", "screen":
			_add(root, F.mesh("console"), Vector3.ZERO)
		"item-post":
			_add(root, _post(), Vector3.ZERO)
		"coil", "parts":
			_add(root, F.mesh("stack"), Vector3.ZERO)
		"shop-heap":
			_add(root, _heap(), Vector3.ZERO)
		"barrier":
			_add(root, F.mesh("rail"), Vector3.ZERO)
		"boss-low":
			_add(root, _low(), Vector3.ZERO)
		"crate":
			_add(root, F.mesh("crate"), Vector3.ZERO)
		"bins":
			_add(root, F.mesh("bin"), Vector3.ZERO)
		"case", "heads":
			_add(root, F.mesh("crate_small"), Vector3.ZERO)
		"spool":
			_add(root, F.mesh("cart"), Vector3.ZERO)
		"lamp":
			_add(root, _lamp_post(), Vector3.ZERO)
		"cell":
			_add(root, _cell(), Vector3.ZERO)
		"boss-pillar":
			_add(root, F.mesh("reactor"), Vector3.ZERO)
		"boss-gate":
			_add(root, _gate(), Vector3.ZERO)
		"trigger":
			_add(root, _trigger(), Vector3.ZERO)
			var act := Node3D.new()
			act.name = "act"
			act.position = Vector3(0.18, 1.45, 0.0)
			root.add_child(act)
			_add(act, _lever(), Vector3.ZERO)
		_:
			_add(root, F.mesh("crate"), Vector3.ZERO)
	return root

static func door_wall(low: bool) -> ArrayMesh:
	var key := "door-low" if low else "door"
	if _made.has(key):
		return _made[key]
	var k = F.new()
	var tall: float = 2.6 if low else F.TALL
	for side in [-1.0, 1.0]:
		k.box(Vector3(side * 0.78, tall * 0.5, -0.2), Vector3(0.44, tall, 0.5), Kit.GREY, 0.03)
		k.box(Vector3(side * 0.62, 1.15, 0.08), Vector3(0.12, 2.3, 0.16), Kit.YELLOW, 0.02)
	k.box(Vector3(0, 2.28, -0.1), Vector3(2.0, 0.4, 0.55), Kit.DARK, 0.03)
	k.box(Vector3(0, 2.5, 0.12), Vector3(1.3, 0.08, 0.04), Kit.G_CYAN, 0.0)
	if not low:
		k.box(Vector3(0, (tall + 2.5) * 0.5, -0.25), Vector3(2.0, tall - 2.5, 0.5), Kit.GRIME, 0.0)
		k.box(Vector3(0, tall + 0.08, -0.15), Vector3(2.0, 0.16, 0.8), Kit.DARK, 0.02)
	_made[key] = k.commit()
	return _made[key]

static func door_leaf() -> ArrayMesh:
	if _made.has("leaf"):
		return _made.leaf
	var k = F.new()
	k.box(Vector3(0, 1.04, 0), Vector3(1.08, 2.08, 0.08), Kit.DARK, 0.02)
	for i in 7:
		k.box(Vector3(0, 0.18 + i * 0.28, 0.05), Vector3(0.96, 0.22, 0.04), Kit.STEEL if i % 2 else Kit.GREY, 0.01)
	k.box(Vector3(0, 1.04, 0.08), Vector3(0.7, 0.06, 0.02), Kit.G_CYAN, 0.0)
	_made.leaf = k.commit()
	return _made.leaf

static func door_frame() -> ArrayMesh:
	if _made.has("frame"):
		return _made.frame
	var k = F.new()
	for side in [-1.0, 1.0]:
		k.box(Vector3(side * 0.7, 1.15, 0.06), Vector3(0.16, 2.3, 0.2), Kit.YELLOW, 0.02)
	k.box(Vector3(0, 2.32, 0.06), Vector3(1.56, 0.16, 0.22), Kit.DARK, 0.02)
	k.box(Vector3(0, 2.42, 0.16), Vector3(0.8, 0.05, 0.03), Kit.G_AMBER, 0.0)
	_made.frame = k.commit()
	return _made.frame

static func _run(root: Node3D, origin: Vector2, dir: Vector2, inward: Vector2, start: float, end: float, low: bool, turn: int, lamps: Array[Dictionary]) -> void:
	var length: float = end - start
	if length < 0.05:
		return
	var count: int = maxi(1, roundi(length / BAY))
	var width: float = length / count
	for i in count:
		var at: Vector2 = origin + dir * (start + (i + 0.5) * width)
		var id: String = "low_wall" if low else WALLS[(i + turn) % WALLS.size()]
		_stand(root, F.mesh(id), at, inward, width / BAY)
		if not low:
			var warm: bool = id in ["wall", "shutter", "board"]
			lamps.append(_lamp(at, inward, Color(1.0, 0.65, 0.3) if warm else Color(0.35, 0.8, 1.0), 2.2 if warm else 2.0, 6.0))

static func _stand(root: Node3D, mesh: ArrayMesh, at: Vector2, inward: Vector2, stretch: float) -> void:
	var drawn := MeshInstance3D.new()
	drawn.mesh = mesh
	var facing := Basis(Vector3.UP, atan2(inward.x, inward.y)) * Basis.from_scale(Vector3(stretch, 1.0, 1.0))
	drawn.transform = Transform3D(facing, Vector3(at.x, 0.0, at.y))
	root.add_child(drawn)

static func _lamp(at: Vector2, inward: Vector2, colour: Color, energy: float, reach: float) -> Dictionary:
	var out: Vector2 = at + inward * 1.4
	return {"at": Vector3(out.x, 3.0, out.y), "kind": {"energy": energy, "reach": reach}, "colour": colour}

static func _add(root: Node3D, mesh: ArrayMesh, at: Vector3) -> void:
	var drawn := MeshInstance3D.new()
	drawn.mesh = mesh
	drawn.position = at
	drawn.layers = Kit.Toon.DRAW_LAYER
	root.add_child(drawn)

static func _shelf(width: float) -> ArrayMesh:
	var key := "shelf-%.1f" % width
	if _made.has(key):
		return _made[key]
	var k = F.new()
	var half := width * 0.5
	for x in [-half + 0.06, half - 0.06]:
		for z in [-0.32, 0.32]:
			k.box(Vector3(x, 1.1, z), Vector3(0.08, 2.2, 0.08), Kit.BLUE, 0.015)
	for y in [0.28, 0.95, 1.62]:
		k.box(Vector3(0, y, 0), Vector3(width, 0.07, 0.7), Kit.GREY, 0.015)
		k.box(Vector3(0, y - 0.02, 0.34), Vector3(width, 0.08, 0.04), Kit.ORANGE, 0.01)
		k.box(Vector3(-width * 0.28, y + 0.16, 0.05), Vector3(0.28, 0.22, 0.28), Kit.WHITE, 0.02)
		k.box(Vector3(width * 0.22, y + 0.14, -0.04), Vector3(0.34, 0.18, 0.24), Kit.TEAL, 0.02)
	k.box(Vector3(0, 2.16, -0.32), Vector3(width, 0.08, 0.08), Kit.BLUE, 0.015)
	k.box(Vector3(0, 2.05, 0.0), Vector3(width * 0.7, 0.04, 0.04), Kit.G_CYAN, 0.0)
	_made[key] = k.commit()
	return _made[key]

static func _counter(width: float) -> ArrayMesh:
	var key := "counter-%.1f" % width
	if _made.has(key):
		return _made[key]
	var k = F.new()
	k.box(Vector3(0, 0.48, 0), Vector3(width, 0.9, 0.86), Kit.GREY, 0.03)
	k.box(Vector3(0, 0.96, 0), Vector3(width + 0.08, 0.08, 0.92), Kit.STEEL, 0.02)
	k.box(Vector3(0, 0.55, 0.44), Vector3(width - 0.2, 0.08, 0.03), Kit.G_CYAN, 0.0)
	k.stripes(Vector3(0, 0.18, 0.45), width - 0.3, 0.12)
	for i in 4:
		k.box(Vector3(-width * 0.32 + i * 0.22, 0.62, 0.44), Vector3(0.12, 0.08, 0.03), Kit.DARK, 0.0)
	k.box(Vector3(width * 0.28, 1.12, -0.1), Vector3(0.42, 0.28, 0.28), Kit.DARK, 0.02)
	k.box(Vector3(width * 0.28, 1.14, 0.05), Vector3(0.32, 0.18, 0.02), Kit.SCREEN, 0.0)
	_made[key] = k.commit()
	return _made[key]

static func _post() -> ArrayMesh:
	if _made.has("post"):
		return _made.post
	var k = F.new()
	k.cyl(Vector3(0, 0.08, 0), 0.42, 0.16, Kit.DARK, "y", 10)
	k.box(Vector3(0, 1.15, 0), Vector3(0.42, 2.1, 0.42), Kit.GREY, 0.03)
	k.box(Vector3(0, 1.2, 0.22), Vector3(0.18, 1.4, 0.04), Kit.G_CYAN, 0.0)
	k.box(Vector3(0, 2.28, 0), Vector3(0.7, 0.16, 0.7), Kit.DARK, 0.02)
	k.box(Vector3(0, 2.4, 0), Vector3(0.46, 0.08, 0.46), Kit.G_CYAN, 0.0)
	k.stripes(Vector3(0, 0.28, 0.28), 0.5, 0.1)
	_made.post = k.commit()
	return _made.post

static func _shrine() -> ArrayMesh:
	if _made.has("shrine"):
		return _made.shrine
	var k = F.new()
	k.box(Vector3(0, 0.12, 0), Vector3(2.8, 0.24, 0.8), Kit.DARK, 0.03)
	k.stripes(Vector3(0, 0.16, 0.42), 2.4, 0.12)
	for x in [-1.15, 1.15]:
		k.box(Vector3(x, 1.15, 0), Vector3(0.18, 2.0, 0.18), Kit.STEEL, 0.02)
	k.box(Vector3(0, 2.15, 0), Vector3(2.6, 0.16, 0.28), Kit.DARK, 0.02)
	k.box(Vector3(0, 1.15, -0.28), Vector3(2.2, 1.7, 0.08), Kit.GREY, 0.02)
	k.box(Vector3(0, 1.2, -0.22), Vector3(1.4, 0.9, 0.04), Kit.SCREEN, 0.0)
	k.box(Vector3(0, 1.45, -0.19), Vector3(0.9, 0.06, 0.02), Kit.G_CYAN, 0.0)
	k.box(Vector3(0, 1.2, -0.19), Vector3(0.7, 0.06, 0.02), Kit.G_AMBER, 0.0)
	k.box(Vector3(0, 0.55, 0.1), Vector3(1.2, 0.7, 0.4), Kit.TEAL, 0.03)
	_made.shrine = k.commit()
	return _made.shrine

static func _heap() -> ArrayMesh:
	if _made.has("heap"):
		return _made.heap
	var k = F.new()
	k.box(Vector3(0, 0.08, 0), Vector3(1.4, 0.16, 0.9), Kit.DARK, 0.02)
	k.box(Vector3(-0.25, 0.4, 0.05), Vector3(0.7, 0.5, 0.55), Kit.BLUE, 0.03)
	k.box(Vector3(0.3, 0.35, -0.08), Vector3(0.55, 0.4, 0.45), Kit.WHITE, 0.03)
	k.box(Vector3(0.05, 0.78, 0.0), Vector3(0.5, 0.36, 0.4), Kit.YELLOW, 0.02)
	k.cyl(Vector3(0.4, 0.7, 0.15), 0.16, 0.28, Kit.STEEL, "y", 8)
	_made.heap = k.commit()
	return _made.heap

static func _low() -> ArrayMesh:
	if _made.has("low"):
		return _made.low
	var k = F.new()
	k.box(Vector3(0, 0.4, 0), Vector3(6.2, 0.8, 0.9), Kit.GREY, 0.03)
	k.box(Vector3(0, 0.84, 0), Vector3(6.3, 0.08, 0.96), Kit.STEEL, 0.02)
	k.stripes(Vector3(0, 0.42, 0.46), 5.6, 0.16)
	k.box(Vector3(0, 0.55, 0.46), Vector3(4.0, 0.05, 0.03), Kit.G_CYAN, 0.0)
	_made.low = k.commit()
	return _made.low

static func _gate() -> ArrayMesh:
	if _made.has("gate"):
		return _made.gate
	var k = F.new()
	for x in [-2.9, 2.9]:
		k.box(Vector3(x, 1.5, 0), Vector3(0.4, 3.0, 0.7), Kit.GREY, 0.03)
		k.box(Vector3(x, 1.6, 0.36), Vector3(0.12, 2.2, 0.04), Kit.G_CYAN, 0.0)
	k.box(Vector3(0, 2.85, 0), Vector3(6.4, 0.35, 0.8), Kit.DARK, 0.03)
	k.box(Vector3(0, 2.7, 0.38), Vector3(2.2, 0.08, 0.04), Kit.G_AMBER, 0.0)
	for i in 8:
		k.box(Vector3(0, 0.35 + i * 0.28, 0.05), Vector3(5.4, 0.2, 0.12), Kit.STEEL if i % 2 else Kit.GREY, 0.01)
	k.stripes(Vector3(0, 0.16, 0.4), 5.2, 0.14)
	_made.gate = k.commit()
	return _made.gate

static func _trigger() -> ArrayMesh:
	if _made.has("trigger"):
		return _made.trigger
	var k = F.new()
	k.cyl(Vector3(0, 0.08, 0), 0.55, 0.16, Kit.DARK, "y", 10)
	k.stripes(Vector3(0, 0.1, 0.4), 0.8, 0.1)
	k.box(Vector3(0, 0.7, 0), Vector3(0.7, 1.1, 0.55), Kit.GREY, 0.03)
	k.box(Vector3(0, 1.15, 0.2), Vector3(0.5, 0.28, 0.08), Kit.SCREEN, 0.0)
	var mesh: ArrayMesh = k.commit()
	_made.trigger = mesh
	return mesh

static func _lever() -> ArrayMesh:
	if _made.has("lever"):
		return _made.lever
	var k = F.new()
	k.box(Vector3(0, 0.35, 0), Vector3(0.08, 0.7, 0.08), Kit.YELLOW, 0.01)
	k.box(Vector3(0, 0.72, 0), Vector3(0.22, 0.12, 0.22), Kit.G_AMBER, 0.0)
	_made.lever = k.commit()
	return _made.lever

static func _lamp_post() -> ArrayMesh:
	if _made.has("lamp"):
		return _made.lamp
	var k = F.new()
	k.cyl(Vector3(0, 0.06, 0), 0.28, 0.12, Kit.DARK, "y", 8)
	k.cyl(Vector3(0, 1.15, 0), 0.06, 2.1, Kit.STEEL, "y", 8)
	k.box(Vector3(0, 2.25, 0), Vector3(0.7, 0.12, 0.28), Kit.DARK, 0.02)
	k.box(Vector3(0, 2.16, 0), Vector3(0.58, 0.05, 0.2), Kit.G_CYAN, 0.0)
	_made.lamp = k.commit()
	return _made.lamp

static func _cell() -> ArrayMesh:
	if _made.has("cell"):
		return _made.cell
	var k = F.new()
	k.cyl(Vector3(0, 0.08, 0), 0.28, 0.16, Kit.DARK, "y", 10)
	k.cyl(Vector3(0, 0.7, 0), 0.24, 1.1, Kit.WHITE, "y", 12)
	k.cyl(Vector3(0, 0.45, 0), 0.26, 0.1, Kit.YELLOW, "y", 12)
	k.cyl(Vector3(0, 0.95, 0), 0.26, 0.1, Kit.YELLOW, "y", 12)
	k.box(Vector3(0, 1.28, 0), Vector3(0.16, 0.1, 0.16), Kit.G_RED, 0.0)
	_made.cell = k.commit()
	return _made.cell
