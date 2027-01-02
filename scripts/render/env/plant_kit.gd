extends RefCounted
## Assembly plant rooms, built from the tutorial factory kit.

const Kit := preload("res://scripts/render/cutscene/cutscene_kit.gd")
const F := preload("res://scripts/render/cutscene/factory_kit.gd")
const Pose := preload("res://scripts/render/cutscene/cutscene_rig.gd")
const Parts := preload("res://scripts/render/robot/robot_parts.gd")
const Toon := preload("res://scripts/render/test_toon.gd")
const BAY := 4.0
const WALLS: Array[String] = ["wall", "pods", "booth", "board", "pods", "wall", "shutter", "wall"]
const GAPS: Array = [["head", "arms.L"], ["legs"], ["chest", "arms.R"], ["arms"], ["legs.L", "hands.R"], ["head"]]

static var _made: Dictionary = {}
static var _wreck_paint: ShaderMaterial
static var _scar_paint: StandardMaterial3D
static var _scrape_paint: StandardMaterial3D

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
	drawn.layers = Kit.Toon.DRAW_LAYER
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
		"wreck":
			_wreck_on(root, ["arms.L", "feet.R"], "sit", 11, 0.0)
		"wreck2":
			_wreck_on(root, ["head", "arms.R"], "lie", 19, 0.0)
		"junk":
			_junk_on(root, 23)
		"table":
			_add(root, F.mesh("table"), Vector3.ZERO)
			_wreck_on(root, ["head", "arms.R", "legs.L"], "lie", 29, 0.8)
		"stock":
			_add(root, F.mesh("shelf"), Vector3.ZERO)
			_stock_on(root)
		"reactor":
			_add(root, F.mesh("reactor"), Vector3.ZERO)
		_:
			_add(root, F.mesh("crate"), Vector3.ZERO)
	preload("res://scripts/render/env/screen_detail.gd").attach(root, stem)
	return root

static func door_paint() -> ShaderMaterial:
	return Kit.paint()

## Discarded robots and loose parts along the walls, clear of doors and the fight floor.
static func dress(parent: Node3D, outline: PackedVector2Array, doors: Array, theme: String, blocked: Array, middle: Vector2, seed_value: int) -> Array[Dictionary]:
	var root := Node3D.new()
	root.name = "EnvPlant"
	parent.add_child(root)
	var solid: Array[Dictionary] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 17 + 404
	var clear: float = 6.2 if theme == "boss" else 3.4 if theme in ["fight", "plant", "challenge"] else 2.4
	var step: float = 2.8 if theme == "boss" else 2.2
	for i in outline.size():
		var a: Vector2 = outline[i]
		var b: Vector2 = outline[(i + 1) % outline.size()]
		var length: float = a.distance_to(b)
		if length < 3.0:
			continue
		var dir: Vector2 = (b - a) / length
		var inward: Vector2 = EnvWalls.inward_of(a, b, outline)
		var yaw: float = atan2(-inward.x, -inward.y)
		var along := 1.6
		while along < length - 1.6:
			var at: Vector2 = a + dir * along + inward * 1.35
			along += step
			if not _free(at, outline, doors, blocked, solid, middle, clear, 0.85):
				continue
			var pick: int = rng.randi_range(0, 2)
			var kind := "wreck" if pick == 0 else "wreck2" if pick == 1 else "junk"
			_stand_prop(root, kind, at, yaw + rng.randf_range(-0.35, 0.35), solid)
	return solid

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
		if id == "pods" and not low:
			var yaw := atan2(inward.x, inward.y)
			var side := Vector2(inward.y, -inward.x)
			for s in 2:
				var p: Vector2 = at + side * (-0.85 + s * 1.7) + inward * 0.55
				_hang(root, p, yaw, turn * 2 + s)
		if not low:
			var warm: bool = id in ["wall", "shutter", "board"]
			lamps.append(_lamp(at, inward, Color(1.0, 0.65, 0.3) if warm else Color(0.35, 0.8, 1.0), 2.2 if warm else 2.0, 6.0))

static func _stand(root: Node3D, mesh: ArrayMesh, at: Vector2, inward: Vector2, stretch: float) -> void:
	var drawn := MeshInstance3D.new()
	drawn.mesh = mesh
	var facing := Basis(Vector3.UP, atan2(inward.x, inward.y)) * Basis.from_scale(Vector3(stretch, 1.0, 1.0))
	drawn.transform = Transform3D(facing, Vector3(at.x, 0.0, at.y))
	drawn.layers = Kit.Toon.DRAW_LAYER
	drawn.material_override = Kit.paint()
	root.add_child(drawn)
	preload("res://scripts/render/env/screen_detail.gd").attach_wall(root, drawn, "plant-wall")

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
	k.box(Vector3(0, 0.08, 0), Vector3(width + 0.04, 0.16, 0.9), Kit.DARK, 0.02)
	k.box(Vector3(0, 0.55, 0.44), Vector3(width - 0.2, 0.08, 0.03), Kit.G_CYAN, 0.0)
	k.stripes(Vector3(0, 0.18, 0.45), width - 0.3, 0.12)
	var bays := maxi(2, int(width / 0.7))
	for i in bays:
		var x := -width * 0.5 + (i + 0.5) * width / float(bays)
		k.box(Vector3(x, 0.62, 0.44), Vector3(width / float(bays) - 0.08, 0.42, 0.03), Kit.DARK, 0.01)
		k.box(Vector3(x, 0.62, 0.46), Vector3(width / float(bays) - 0.16, 0.32, 0.02), Kit.STEEL, 0.0)
		k.box(Vector3(x, 0.7, 0.475), Vector3(0.1, 0.03, 0.02), Kit.G_CYAN, 0.0)
	k.vents(Vector3(-width * 0.28, 0.42, 0.45), width * 0.28, 3)
	k.box(Vector3(width * 0.28, 1.12, -0.1), Vector3(0.42, 0.28, 0.28), Kit.DARK, 0.02)
	k.box(Vector3(width * 0.28, 1.14, 0.05), Vector3(0.32, 0.18, 0.02), Kit.SCREEN, 0.0)
	k.bolts(Vector3(-width * 0.42, 0.9, 0.44), Vector2(0, 0.5), 2)
	k.bolts(Vector3(width * 0.42, 0.9, 0.44), Vector2(0, 0.5), 2)
	_made[key] = k.commit()
	return _made[key]

static func _post() -> ArrayMesh:
	if _made.has("post"):
		return _made.post
	var k = F.new()
	k.cyl(Vector3(0, 0.08, 0), 0.42, 0.16, Kit.DARK, "y", 10)
	k.box(Vector3(0, 1.15, 0), Vector3(0.42, 2.1, 0.42), Kit.GREY, 0.03)
	for side in [-1.0, 1.0]:
		k.box(Vector3(side * 0.2, 1.15, 0), Vector3(0.05, 2.0, 0.44), Kit.DARK, 0.01)
		k.box(Vector3(0, 1.15, side * 0.2), Vector3(0.44, 2.0, 0.05), Kit.DARK, 0.01)
	k.box(Vector3(0, 1.2, 0.23), Vector3(0.22, 1.5, 0.03), Kit.DARK, 0.0)
	k.box(Vector3(0, 1.2, 0.25), Vector3(0.14, 1.28, 0.02), Kit.G_CYAN, 0.0)
	k.box(Vector3(0, 1.2, -0.23), Vector3(0.22, 1.5, 0.03), Kit.DARK, 0.0)
	k.vents(Vector3(0, 0.7, -0.24), 0.22, 4)
	k.box(Vector3(0.23, 1.55, 0), Vector3(0.03, 0.7, 0.16), Kit.STEEL, 0.0)
	k.box(Vector3(-0.23, 1.55, 0), Vector3(0.03, 0.7, 0.16), Kit.STEEL, 0.0)
	k.box(Vector3(0, 2.28, 0), Vector3(0.7, 0.16, 0.7), Kit.DARK, 0.02)
	k.box(Vector3(0, 2.4, 0), Vector3(0.46, 0.08, 0.46), Kit.G_CYAN, 0.0)
	k.stripes(Vector3(0, 0.28, 0.28), 0.5, 0.1)
	k.bolts(Vector3(0, 2.28, 0.36), Vector2(0.42, 0), 3)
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
	k.box(Vector3(-0.25, 0.4, 0.05), Vector3(0.74, 0.08, 0.59), Kit.DARK, 0.01)
	k.box(Vector3(-0.25, 0.66, 0.05), Vector3(0.62, 0.04, 0.48), Kit.STEEL, 0.01)
	k.box(Vector3(-0.25, 0.42, 0.34), Vector3(0.28, 0.18, 0.02), Kit.WHITE, 0.0)
	k.box(Vector3(0.3, 0.35, -0.08), Vector3(0.55, 0.4, 0.45), Kit.WHITE, 0.03)
	k.box(Vector3(0.3, 0.56, -0.08), Vector3(0.5, 0.04, 0.4), Kit.STEEL, 0.01)
	k.box(Vector3(0.3, 0.36, 0.16), Vector3(0.22, 0.12, 0.02), Kit.DARK, 0.0)
	k.box(Vector3(0.05, 0.78, 0.0), Vector3(0.5, 0.36, 0.4), Kit.YELLOW, 0.02)
	k.box(Vector3(0.05, 0.78, 0.0), Vector3(0.54, 0.06, 0.44), Kit.DARK, 0.01)
	k.box(Vector3(0.05, 0.97, 0.0), Vector3(0.42, 0.04, 0.34), Kit.STEEL, 0.01)
	k.cyl(Vector3(0.4, 0.7, 0.15), 0.16, 0.28, Kit.STEEL, "y", 8)
	k.cyl(Vector3(0.4, 0.86, 0.15), 0.18, 0.05, Kit.DARK, "y", 8)
	k.box(Vector3(0.4, 0.7, 0.15), Vector3(0.34, 0.04, 0.34), Kit.YELLOW, 0.0)
	_made.heap = k.commit()
	return _made.heap

static func _low() -> ArrayMesh:
	if _made.has("low"):
		return _made.low
	var k = F.new()
	k.box(Vector3(0, 0.4, 0), Vector3(6.2, 0.8, 0.9), Kit.GREY, 0.03)
	k.box(Vector3(0, 0.84, 0), Vector3(6.3, 0.08, 0.96), Kit.STEEL, 0.02)
	k.box(Vector3(0, 0.08, 0), Vector3(6.28, 0.16, 0.96), Kit.DARK, 0.02)
	for x in [-2.9, 2.9]:
		k.box(Vector3(x, 0.48, 0), Vector3(0.28, 0.96, 0.98), Kit.DARK, 0.02)
		k.box(Vector3(x, 0.7, 0.5), Vector3(0.1, 0.1, 0.04), Kit.G_AMBER, 0.0)
	for i in 5:
		var x := -2.2 + i * 1.1
		k.box(Vector3(x, 0.48, 0.46), Vector3(0.9, 0.46, 0.03), Kit.DARK, 0.01)
		k.box(Vector3(x, 0.48, 0.48), Vector3(0.74, 0.32, 0.02), Kit.STEEL, 0.0)
		k.bolts(Vector3(x, 0.48, 0.5), Vector2(0.6, 0), 2)
	k.stripes(Vector3(0, 0.28, 0.47), 5.4, 0.12)
	k.box(Vector3(0, 0.68, 0.47), Vector3(4.2, 0.04, 0.03), Kit.G_CYAN, 0.0)
	k.vents(Vector3(0, 0.48, -0.47), 1.4, 4)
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
	k.box(Vector3(0, 1.22, 0), Vector3(0.76, 0.08, 0.6), Kit.DARK, 0.02)
	k.box(Vector3(0, 1.15, 0.28), Vector3(0.5, 0.28, 0.04), Kit.DARK, 0.0)
	k.box(Vector3(0, 1.15, 0.31), Vector3(0.42, 0.2, 0.02), Kit.SCREEN, 0.0)
	k.box(Vector3(-0.16, 0.72, 0.29), Vector3(0.12, 0.12, 0.04), Kit.G_GREEN, 0.0)
	k.box(Vector3(0.16, 0.72, 0.29), Vector3(0.12, 0.12, 0.04), Kit.G_RED, 0.0)
	k.vents(Vector3(0, 0.42, 0.29), 0.36, 3)
	k.box(Vector3(0.36, 0.7, 0), Vector3(0.04, 0.9, 0.4), Kit.STEEL, 0.01)
	k.box(Vector3(-0.36, 0.7, 0), Vector3(0.04, 0.9, 0.4), Kit.STEEL, 0.01)
	k.bolts(Vector3(0, 1.05, 0.29), Vector2(0.4, 0), 3)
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
	k.cyl(Vector3(0, 0.16, 0), 0.2, 0.08, Kit.STEEL, "y", 8)
	k.cyl(Vector3(0, 1.15, 0), 0.07, 2.1, Kit.STEEL, "y", 8)
	k.cyl(Vector3(0, 0.55, 0), 0.1, 0.08, Kit.DARK, "y", 8)
	k.cyl(Vector3(0, 1.45, 0), 0.1, 0.08, Kit.DARK, "y", 8)
	k.box(Vector3(0.08, 1.1, 0), Vector3(0.03, 1.5, 0.03), Kit.DARK, 0.0)
	k.box(Vector3(0, 2.18, 0), Vector3(0.22, 0.1, 0.22), Kit.STEEL, 0.02)
	k.box(Vector3(0, 2.28, 0), Vector3(0.74, 0.08, 0.32), Kit.DARK, 0.02)
	k.box(Vector3(0, 2.34, 0), Vector3(0.66, 0.04, 0.24), Kit.GREY, 0.01)
	k.box(Vector3(0, 2.16, 0), Vector3(0.58, 0.05, 0.2), Kit.G_CYAN, 0.0)
	k.box(Vector3(0.28, 2.28, 0), Vector3(0.06, 0.1, 0.18), Kit.STEEL, 0.01)
	k.box(Vector3(-0.28, 2.28, 0), Vector3(0.06, 0.1, 0.18), Kit.STEEL, 0.01)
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
	k.cyl(Vector3(0, 0.7, 0), 0.255, 0.05, Kit.STEEL, "y", 12)
	for i in 4:
		var a := float(i) * PI * 0.5
		k.box(Vector3(cos(a) * 0.24, 0.7, sin(a) * 0.24), Vector3(0.04, 0.9, 0.04), Kit.STEEL, 0.0)
	k.box(Vector3(0, 0.7, 0.25), Vector3(0.16, 0.22, 0.03), Kit.DARK, 0.0)
	k.box(Vector3(0, 0.7, 0.27), Vector3(0.1, 0.08, 0.02), Kit.G_CYAN, 0.0)
	k.cyl(Vector3(0, 1.22, 0), 0.12, 0.08, Kit.DARK, "y", 8)
	k.box(Vector3(0, 1.32, 0), Vector3(0.16, 0.1, 0.16), Kit.G_RED, 0.0)
	k.box(Vector3(0.1, 1.22, 0), Vector3(0.08, 0.06, 0.06), Kit.STEEL, 0.0)
	_made.cell = k.commit()
	return _made.cell

static func wreck_paint() -> ShaderMaterial:
	if _wreck_paint == null:
		# Read the player model's paints, then wear those same colours on plant robots.
		var tones: Dictionary = Parts.tones("head", "frame")
		var keys: Array[String] = []
		keys.assign(Parts.TONES.keys())
		_wreck_paint = Toon.many(keys, 1.0, 0.0, tones)
	return _wreck_paint

static func _tool() -> SurfaceTool:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	return s

static func _wreck_mesh(missing: Array, pose: String, seed_value: int) -> ArrayMesh:
	var key := "wreck-%s-%s-%d" % [pose, str(missing), seed_value]
	if _made.has(key):
		return _made[key]
	var holder := Node3D.new()
	var body := _tool()
	var ink := _tool()
	Pose.freeze(Pose.wreck(holder, missing, pose, seed_value), body, ink)
	holder.free()
	var mesh := Pose.still_mesh(body, ink)
	mesh.surface_set_material(0, wreck_paint())
	_made[key] = mesh
	return mesh

static func _junk_mesh(seed_value: int) -> ArrayMesh:
	var key := "junk-%d" % seed_value
	if _made.has(key):
		return _made[key]
	var body := _tool()
	var ink := _tool()
	var bits := [["head", Vector3(-0.45, 0.16, 0.1), Vector3(0.3, 0.5, 0.6)], ["arms.R", Vector3(0.2, 0.12, -0.2), Vector3(0, 0.4, 0.3)],
		["legs.L", Vector3(0.35, 0.16, 0.15), Vector3(0.4, 0, 1.1)], ["chest", Vector3(-0.05, 0.12, 0.15), Vector3(-1.2, 0.3, 0)],
		["hands.L", Vector3(0.55, 0.1, -0.2), Vector3(0, 1, 0.5)]]
	for p: Array in bits:
		Pose.loose_part("%s/frame/%s/1.00/1.00" % [str(p[0]).get_slice(".", 0), str(p[0]).get_slice(".", 1) if str(p[0]).contains(".") else ""], Transform3D(Basis.from_euler(p[2]).scaled(Vector3.ONE * 1.15), p[1]), body, ink)
	var mesh := Pose.still_mesh(body, ink)
	mesh.surface_set_material(0, wreck_paint())
	_made[key] = mesh
	return mesh

static func _show_wreck(root: Node3D, mesh: ArrayMesh, at: Vector3, yaw: float) -> void:
	var drawn := MeshInstance3D.new()
	drawn.mesh = mesh
	drawn.position = at
	drawn.rotation.y = yaw
	drawn.layers = Kit.Toon.DRAW_LAYER
	drawn.material_override = wreck_paint()
	root.add_child(drawn)
	_mark_damage(root, mesh, at, yaw)

static func _wreck_on(root: Node3D, missing: Array, pose: String, seed_value: int, y: float) -> void:
	_show_wreck(root, _wreck_mesh(missing, pose, seed_value), Vector3(0, y, 0), PI * 0.5 if pose == "lie" and y > 0.2 else 0.0)

static func _junk_on(root: Node3D, seed_value: int) -> void:
	_show_wreck(root, _junk_mesh(seed_value), Vector3.ZERO, 0.0)

static func _stock_on(root: Node3D) -> void:
	for i in 3:
		_part_on(root, "head", Vector3(-0.75 + i * 0.75, 2.07, 0.05), Vector3(0, (i - 1) * 0.2, 0))
		_part_on(root, "chest", Vector3(-0.75 + i * 0.75, 1.28, 0.05), Vector3.ZERO)
		_part_on(root, "legs.L" if i % 2 else "legs.R", Vector3(-0.75 + i * 0.75, 0.42, 0.0), Vector3(PI / 2, 0, 0))

static func _part_on(root: Node3D, key: String, at: Vector3, turn: Vector3) -> void:
	var slot := key.get_slice(".", 0)
	var side := key.get_slice(".", 1) if key.contains(".") else ""
	var cache := "part-%s" % key
	if not _made.has(cache):
		var body := _tool()
		var ink := _tool()
		Pose.loose_part("%s/frame/%s/1.00/1.00" % [slot, side], Transform3D.IDENTITY, body, ink)
		var mesh := Pose.still_mesh(body, ink)
		mesh.surface_set_material(0, wreck_paint())
		_made[cache] = mesh
	_show_wreck(root, _made[cache], at, turn.y)

static func _hang(root: Node3D, at: Vector2, yaw: float, n: int) -> void:
	_show_wreck(root, _wreck_mesh(GAPS[n % GAPS.size()], "hang", 40 + n), Vector3(at.x, 0.75, at.y), yaw)

static func _stand_prop(root: Node3D, kind: String, at: Vector2, yaw: float, solid: Array[Dictionary]) -> void:
	var piece := prop("plant-" + kind)
	piece.position = Vector3(at.x, 0.0, at.y)
	piece.rotation.y = yaw
	root.add_child(piece)
	var size := Vector3(1.3, 1.2, 1.1) if kind != "junk" else Vector3(1.4, 0.5, 1.1)
	EnvWalls.box(root, Vector3(at.x, size.y * 0.5, at.y), size, yaw)
	solid.append({"at": Vector3(at.x, 0.0, at.y), "radius": 0.75})

static func _free(at: Vector2, outline: PackedVector2Array, doors: Array, blocked: Array, solid: Array, middle: Vector2, clear: float, radius: float) -> bool:
	if not Geometry2D.is_point_in_polygon(at, outline) or at.distance_to(middle) < clear:
		return false
	for door in doors:
		if at.distance_to(door.position) < 2.6:
			return false
	for hole in blocked:
		if at.distance_to(Vector2(hole.at.x, hole.at.z) if hole.at is Vector3 else hole.at) < float(hole.radius) + radius:
			return false
	for hole in solid:
		if at.distance_to(Vector2(hole.at.x, hole.at.z)) < float(hole.radius) + radius:
			return false
	for fit in EnvBiome.fittings:
		if at.distance_to(fit.at) < maxf(fit.size.x, fit.size.y) * 0.45 + radius:
			return false
	return true

## Dark cuts and lighter scrapes laid on the existing robot surface. The body mesh stays as it is.
static func _mark_damage(root: Node3D, mesh: ArrayMesh, at: Vector3, yaw: float) -> void:
	var marks := Node3D.new()
	marks.position = at
	marks.rotation.y = yaw
	root.add_child(marks)
	var scar := MeshInstance3D.new()
	scar.mesh = _scar_mesh(mesh)
	scar.layers = Kit.Toon.DRAW_LAYER
	marks.add_child(scar)
	var spark := WreckSpark.new()
	spark.spots = _spark_spots(mesh)
	marks.add_child(spark)

static func _scar_mesh(src: ArrayMesh) -> ArrayMesh:
	var key := "scar-%s" % _mesh_key(src)
	if _made.has(key):
		return _made[key]
	var arrays := src.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var norms: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var body := _tool()
	var scrape := _tool()
	if not verts.is_empty():
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(_mesh_key(src))
		var cuts: int = clampi(verts.size() / 80, 4, 8)
		for i in cuts:
			var idx: int = rng.randi_range(0, verts.size() - 1)
			var n := Vector3.UP
			if norms.size() == verts.size() and norms[idx].length() > 0.2:
				n = norms[idx].normalized()
			var tangent := n.cross(Vector3.UP)
			if tangent.length() < 0.2:
				tangent = n.cross(Vector3.RIGHT)
			tangent = tangent.normalized()
			var bitangent := n.cross(tangent).normalized()
			var tilt := rng.randf_range(-0.8, 0.8)
			var along := (tangent * cos(tilt) + bitangent * sin(tilt)).normalized()
			var across := n.cross(along).normalized()
			var origin: Vector3 = verts[idx] + n * 0.014
			var length := rng.randf_range(0.09, 0.20)
			var width := rng.randf_range(0.010, 0.018)
			_ribbon(body, origin, along, across, length, width)
			_ribbon(scrape, origin + across * width * 1.6 + n * 0.003, along, across, length * 0.72, width * 0.35)
	var mesh := body.commit()
	mesh.surface_set_material(0, _wear_paint(false))
	scrape.commit(mesh)
	mesh.surface_set_material(1, _wear_paint(true))
	_made[key] = mesh
	return mesh

static func _spark_spots(src: ArrayMesh) -> Array[Vector3]:
	var spots: Array[Vector3] = []
	var arrays := src.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var norms: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	if verts.is_empty():
		return spots
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(_mesh_key(src)) + 9
	for i in 3:
		var idx: int = rng.randi_range(0, verts.size() - 1)
		var n := Vector3.UP
		if norms.size() == verts.size() and norms[idx].length() > 0.2:
			n = norms[idx].normalized()
		spots.append(verts[idx] + n * 0.08)
	return spots

static func _mesh_key(mesh: ArrayMesh) -> String:
	var box := mesh.get_aabb()
	return "%d-%.3f-%.3f-%.3f" % [mesh.surface_get_array_len(0), box.size.x, box.size.y, box.size.z]

static func _ribbon(st: SurfaceTool, origin: Vector3, along: Vector3, across: Vector3, length: float, width: float) -> void:
	var a := origin - along * length * 0.5 - across * width
	var b := origin + along * length * 0.5 - across * width
	var c := origin + along * length * 0.5 + across * width
	var d := origin - along * length * 0.5 + across * width
	var n := along.cross(across).normalized()
	for p: Vector3 in [a, b, c, a, c, d]:
		st.set_normal(n)
		st.add_vertex(p)

static func _wear_paint(bright: bool) -> StandardMaterial3D:
	if bright:
		if _scrape_paint == null:
			_scrape_paint = _flat_paint(Color(0.62, 0.64, 0.70))
		return _scrape_paint
	if _scar_paint == null:
		_scar_paint = _flat_paint(Color(0.05, 0.055, 0.07))
	return _scar_paint

static func _flat_paint(colour: Color) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = colour
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	return paint

## A short cyan spark, then a quiet gap, on one damaged robot.
class WreckSpark extends Node3D:
	static var _paint: StandardMaterial3D
	var spots: Array[Vector3] = []
	var flashing := false
	var _cool := 0.0
	var _left := 0.0
	var _bits: Array[MeshInstance3D] = []

	func _ready() -> void:
		_cool = randf_range(0.25, 1.4)
		if _paint == null:
			_paint = StandardMaterial3D.new()
			_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			_paint.albedo_color = Color(0.55, 0.95, 1.0)
			_paint.emission_enabled = true
			_paint.emission = Color(0.45, 0.9, 1.0)
			_paint.emission_energy_multiplier = 2.4
		for i in 3:
			var bit := MeshInstance3D.new()
			var box := BoxMesh.new()
			box.size = Vector3(0.07, 0.07, 0.07)
			bit.mesh = box
			bit.layers = 2
			bit.visible = false
			bit.material_override = _paint
			add_child(bit)
			_bits.append(bit)

	func _process(delta: float) -> void:
		if spots.is_empty():
			return
		if _left > 0.0:
			_left -= delta
			if _left <= 0.0:
				flashing = false
				for bit in _bits:
					bit.visible = false
			return
		_cool -= delta
		if _cool > 0.0:
			return
		_cool = randf_range(1.8, 4.6)
		_left = 0.28
		flashing = true
		var at: Vector3 = spots[randi() % spots.size()]
		for i in _bits.size():
			var bit := _bits[i]
			bit.position = at + Vector3(randf_range(-0.05, 0.05), randf_range(0.0, 0.08), randf_range(-0.05, 0.05))
			bit.visible = true
