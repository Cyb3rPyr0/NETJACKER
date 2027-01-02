extends RefCounted
## Assembly plant rooms, built from the tutorial factory kit.

const Kit := preload("res://scripts/render/cutscene/cutscene_kit.gd")
const F := preload("res://scripts/render/cutscene/factory_kit.gd")
const Pose := preload("res://scripts/render/cutscene/cutscene_rig.gd")
const Parts := preload("res://scripts/render/robot/robot_parts.gd")
const Paint := preload("res://scripts/render/paint.gd")
const Toon := preload("res://scripts/render/test_toon.gd")
const BAY := 4.0
const WALLS: Array[String] = ["wall", "pods", "booth", "board", "pods", "wall", "shutter", "wall"]
const GAPS: Array = [["head", "arms.L"], ["arms.R", "hands.L"], ["chest", "arms.R"], ["arms"], ["hands.R"], ["head"]]

static var _made: Dictionary = {}
static var _wreck_paint: ShaderMaterial
## Tutorial scrap wears the player model's shine and ink, kept off the shared wreck paint.
static var _player_scrap_paint: ShaderMaterial
static var _player_scrap_line: ShaderMaterial
## Last character and paint stamp written into the scrap materials.
static var _scrap_look := ""
static var _scar_paint: ShaderMaterial
static var _scrape_paint: ShaderMaterial
## Wall bays from the last plant shell, so wrecks can sit against the real face.
static var _bays: Array[Dictionary] = []
## Room host during the late seat, after crates have spawned.
static var _seat_host: Node3D
static var _pose_serial := 0

## Tall factory bays, with the camera-side wall kept low.
static func walls(parent: Node3D, outline: PackedVector2Array, doors: Array, seed_value: int) -> Array[Dictionary]:
	var root := Node3D.new()
	root.name = "EnvWalls"
	parent.add_child(root)
	_bays.clear()
	_pose_serial = 0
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

static func floor(root: Node3D, outline: PackedVector2Array, _seed_value: int) -> void:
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
	var x := bounds.position.x + 0.7
	while x < bounds.end.x:
		var z := bounds.position.y + 0.7
		while z < bounds.end.y:
			var c := Vector2(x, z)
			if Geometry2D.is_point_in_polygon(c, outline):
				k.patch(Vector3(c.x, 0.0, c.y), 1.94, 1.94, Kit.IRON)
				for s in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
					k.patch(Vector3(c.x + s.x * 0.85, 0.004, c.y + s.y * 0.85), 0.07, 0.07, Kit.GRIME)
			z += 2.0
		x += 2.0
	for i in rim.size():
		var a: Vector2 = rim[i]
		var b: Vector2 = rim[(i + 1) % rim.size()]
		var inward: Vector2 = EnvWalls.inward_of(a, b, rim)
		var m: Vector2 = (a + b) * 0.5 + inward * 0.22
		var along_z: bool = absf(a.x - b.x) < 0.1
		k.band(Vector3(m.x, 0.016, m.y), a.distance_to(b), 0.3, along_z)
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
			_wreck_on(root, ["arms.L", "feet.R"], _next_pose(), _next_seed(11), 0.0)
		"wreck2":
			_wreck_on(root, ["head", "arms.R"], _next_pose(), _next_seed(19), 0.0)
		"junk":
			_junk_on(root, 23)
		"table":
			_add(root, F.mesh("table"), Vector3.ZERO)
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
		# Face into the room so the back rests on the wall.
		var yaw: float = atan2(inward.x, inward.y)
		var along := 1.6
		while along < length - 1.6:
			var wall_at: Vector2 = a + dir * along
			along += step
			var pick: int = rng.randi_range(0, 2)
			var kind := "wreck" if pick == 0 else "wreck2" if pick == 1 else "junk"
			var bay := _bay_near(wall_at, inward)
			# Pod bays already hold seated wrecks. A second wreck there sits out on the floor.
			if kind != "junk" and str(bay.get("id", "")) == "pods":
				continue
			var inset := 0.42
			if kind != "junk":
				inset = _floor_inset(kind, bay)
			var at: Vector2 = wall_at + inward * inset
			if not _free(at, outline, doors, blocked, solid, middle, clear, 0.7):
				continue
			if kind != "junk" and (_origin_blocked(at, 0.35) or _body_blocked(at, yaw, 0.28)):
				continue
			if kind != "junk" and not _back_to_support(at, yaw, outline, kind):
				continue
			if kind == "junk" and at.distance_to(_closest_on_outline(at, outline)) > 0.7:
				continue
			_stand_prop(root, kind, at, yaw if kind != "junk" else yaw + rng.randf_range(-0.2, 0.2), solid)
	_seat_wrecks(parent, outline, doors)
	_seat_after_props(parent, outline, doors)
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
		_bays.append({"at": at, "inward": inward, "id": id, "low": low, "half": width * 0.5})
		if id == "pods" and not low:
			var yaw := atan2(inward.x, inward.y)
			var side := Vector2(inward.y, -inward.x)
			for s in 2:
				var n := turn * 2 + s
				var missing: Array = GAPS[n % GAPS.size()]
				var pose := _next_pose()
				# Pod floor is raised. Sit on the room floor in front, back against the bay lip.
				var p: Vector2 = at + side * (-0.85 + s * 1.7) + inward * (1.04 + _mesh_back_of(missing, pose, 40 + n) + 0.05)
				_hang(root, p, yaw, n, pose)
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

## Writes the active character's colours onto the shared scrap paints.
static func refresh_scrap_paint() -> void:
	var look := "%s:%d" % [Paint.character_id(), Paint.stamp]
	if _wreck_paint != null and _scrap_look == look:
		return
	# Same source the player model uses: character frame colours, then the saved body paint.
	var tones: Dictionary = Parts.tones("head", "frame")
	var keys: Array[String] = []
	keys.assign(Parts.TONES.keys())
	if _wreck_paint == null:
		_wreck_paint = Toon.many(keys, 1.0, 0.0, tones)
	else:
		Toon.fill(_wreck_paint, keys, 1.0, tones)
	if _player_scrap_paint == null:
		_player_scrap_paint = _wreck_paint.duplicate()
	else:
		Toon.fill(_player_scrap_paint, keys, 1.0, tones)
	_player_scrap_paint.set_shader_parameter("player_shine", true)
	_scrap_look = look

static func wreck_paint() -> ShaderMaterial:
	refresh_scrap_paint()
	return _wreck_paint

## Same paints as the player, plus the metal shine the player model uses.
static func player_scrap_paint() -> ShaderMaterial:
	refresh_scrap_paint()
	return _player_scrap_paint

static func player_scrap_line() -> ShaderMaterial:
	if _player_scrap_line == null:
		var line := ShaderMaterial.new()
		line.shader = Toon.OUTLINE
		line.set_shader_parameter("width", 0.007)
		_player_scrap_line = line
	return _player_scrap_line

## The wreck mesh keeps a body surface and an ink surface. A body override hides the ink,
## so the tutorial robots put the player paint and outline back on those two surfaces.
static func wear_player_textures(drawn: MeshInstance3D) -> void:
	if drawn == null or drawn.mesh == null or drawn.mesh.get_surface_count() < 1:
		return
	drawn.material_override = null
	drawn.set_surface_override_material(0, player_scrap_paint())
	if drawn.mesh.get_surface_count() > 1:
		drawn.set_surface_override_material(1, player_scrap_line())

static func paint_tutorial_scrap(parent: Node3D) -> void:
	paint_scrap_robots(parent)

## Scrap robots that copy the player frame wear the active character's paints and outline.
static func paint_scrap_robots(parent: Node3D) -> void:
	if parent == null:
		return
	refresh_scrap_paint()
	for host_name in ["EnvPlant", "EnvInterior", "EnvWalls"]:
		var host := parent.get_node_or_null(host_name)
		if host == null:
			continue
		_paint_scrap_under(host)

static func _paint_scrap_under(node: Node) -> void:
	if node is MeshInstance3D and _scrap_robot_mesh(node as MeshInstance3D):
		wear_player_textures(node as MeshInstance3D)
	for child in node.get_children():
		_paint_scrap_under(child)

static func _scrap_robot_mesh(drawn: MeshInstance3D) -> bool:
	if drawn.mesh == null:
		return false
	if drawn.material_override == wreck_paint() or drawn.material_override == _player_scrap_paint:
		return true
	if drawn.get_surface_override_material(0) == _player_scrap_paint:
		return true
	return drawn.mesh.has_meta("pose")

static func _tool() -> SurfaceTool:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	return s

static func _wreck_mesh(missing: Array, pose: String, seed_value: int) -> ArrayMesh:
	var key := "wreck-%s-%s-%d" % [pose, str(missing), seed_value]
	if _made.has(key):
		return _made[key]
	var holder := Node3D.new()
	# Bone globals only settle once the rig is in the tree.
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null:
		tree.root.add_child(holder)
	var body := _tool()
	var ink := _tool()
	var wreck := Pose.wreck(holder, missing, pose, seed_value)
	var rig = wreck.get_meta("rig")
	rig.sk.force_update_all_bone_transforms()
	var stumps := _limb_stumps(wreck, missing)
	Pose.freeze(wreck, body, ink)
	if holder.get_parent() != null:
		holder.get_parent().remove_child(holder)
	holder.free()
	var mesh := Pose.still_mesh(body, ink)
	var lift := maxf(-mesh.get_aabb().position.y, 0.0)
	mesh = _ground_mesh(mesh, lift)
	for i in stumps.size():
		stumps[i].y += lift
	_made[key + "-stumps"] = stumps
	mesh.surface_set_material(0, wreck_paint())
	mesh.set_meta("pose", pose)
	_made[key] = mesh
	return mesh

## Lift a posed wreck so its lowest point sits on the floor.
static func _ground_mesh(mesh: ArrayMesh, lift: float) -> ArrayMesh:
	if lift <= 0.005:
		return mesh
	var grounded := ArrayMesh.new()
	for s in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(s)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for i in verts.size():
			verts[i].y += lift
		arrays[Mesh.ARRAY_VERTEX] = verts
		grounded.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		grounded.surface_set_material(s, mesh.surface_get_material(s))
	return grounded

## Shoulder, wrist, hip or ankle left open by a missing limb. Head and chest gaps stay quiet.
static func _limb_stumps(wreck: Node3D, missing: Array) -> Array[Vector3]:
	var me = wreck.get_meta("rig")
	var place: Transform3D = wreck.transform * (wreck.get_child(0) as Node3D).transform
	var spots: Array[Vector3] = []
	for side in ["L", "R"]:
		if "arms" in missing or ("arms." + side) in missing:
			spots.append(place * me.sk.get_bone_global_pose(me.sk.find_bone("upper." + side)).origin)
		elif ("hands." + side) in missing:
			spots.append(place * me.sk.get_bone_global_pose(me.sk.find_bone("hand." + side)).origin)
		if "legs" in missing or ("legs." + side) in missing:
			spots.append(place * me.sk.get_bone_global_pose(me.sk.find_bone("thigh." + side)).origin)
		elif ("feet." + side) in missing:
			spots.append(place * me.sk.get_bone_global_pose(me.sk.find_bone("foot." + side)).origin)
	return spots

static func _wreck_stumps(missing: Array, pose: String, seed_value: int) -> Array[Vector3]:
	_wreck_mesh(missing, pose, seed_value)
	var spots: Array[Vector3] = []
	spots.assign(_made["wreck-%s-%s-%d-stumps" % [pose, str(missing), seed_value]])
	return spots

static func _junk_mesh(seed_value: int) -> ArrayMesh:
	var key := "junk-%d" % seed_value
	if _made.has(key):
		return _made[key]
	var body := _tool()
	var ink := _tool()
	# Loose limbs only. A head and chest laid together read as a whole robot lying flat.
	var bits := [["arms.L", Vector3(-0.28, 0.1, 0.08), Vector3(0.2, 1.1, 0.5)], ["legs.R", Vector3(0.22, 0.1, -0.12), Vector3(1.3, 0.2, 0.4)],
		["hands.R", Vector3(0.02, 0.08, 0.26), Vector3(0.1, 0.4, 0.8)], ["feet.L", Vector3(-0.08, 0.08, -0.22), Vector3(0.4, 0.9, 0.2)]]
	for p: Array in bits:
		Pose.loose_part("%s/frame/%s/1.00/1.00" % [str(p[0]).get_slice(".", 0), str(p[0]).get_slice(".", 1) if str(p[0]).contains(".") else ""], Transform3D(Basis.from_euler(p[2]).scaled(Vector3.ONE * 1.15), p[1]), body, ink)
	var mesh := Pose.still_mesh(body, ink)
	mesh.surface_set_material(0, wreck_paint())
	_made[key] = mesh
	return mesh

static func _show_wreck(root: Node3D, mesh: ArrayMesh, at: Vector3, yaw: float, spots: Array[Vector3] = []) -> void:
	var drawn := MeshInstance3D.new()
	drawn.mesh = mesh
	drawn.position = at
	drawn.rotation.y = yaw
	drawn.layers = Kit.Toon.DRAW_LAYER
	root.add_child(drawn)
	# Override hides the ink line. Wear the same body paint, shine and outline as the player.
	wear_player_textures(drawn)
	_mark_damage(root, mesh, at, yaw)

static func _wreck_on(root: Node3D, missing: Array, pose: String, seed_value: int, y: float) -> void:
	_show_wreck(root, _wreck_mesh(missing, pose, seed_value), Vector3(0, y, 0), 0.0, _wreck_stumps(missing, pose, seed_value))

static func _junk_on(root: Node3D, seed_value: int) -> void:
	_show_wreck(root, _junk_mesh(seed_value), Vector3.ZERO, 0.0)

static func _stock_on(root: Node3D) -> void:
	# Loose limbs only. Heads and chests on a shelf read as robots lying flat.
	for i in 3:
		_part_on(root, "arms.L" if i % 2 else "arms.R", Vector3(-0.75 + i * 0.75, 2.02, 0.06), Vector3(0.15, (i - 1) * 0.25, 0.9))
		_part_on(root, "legs.L" if i % 2 else "legs.R", Vector3(-0.75 + i * 0.75, 1.22, 0.04), Vector3(0.2, 0.15, 0.35))
		_part_on(root, "hands.R" if i % 2 else "feet.L", Vector3(-0.75 + i * 0.75, 0.40, 0.02), Vector3(0.3, 0.2, 0.4))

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

## Distinct floor poses for discarded frames. Each one stays seated or slumped.
const FLOOR_POSES: Array[String] = ["seated", "seated-fold", "seated-wide", "slumped", "slumped-fold", "slumped-side"]

static func _floor_pose(n: int) -> String:
	return FLOOR_POSES[posmod(n, FLOOR_POSES.size())]

static func _next_pose() -> String:
	var pose := _floor_pose(_pose_serial)
	_pose_serial += 1
	return pose

static func _next_seed(base: int) -> int:
	return base + _pose_serial * 3

static func _hang(root: Node3D, at: Vector2, yaw: float, n: int, pose: String) -> void:
	var missing: Array = GAPS[n % GAPS.size()]
	var seed := 40 + int(at.x * 23 + at.y * 17) + n * 11
	_show_wreck(root, _wreck_mesh(missing, pose, seed), Vector3(at.x, 0.0, at.y), yaw, _wreck_stumps(missing, pose, seed))
	for child in root.get_children():
		if child is MeshInstance3D:
			child.name = "plant-hang"
			break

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
		if _inside_box(at, Vector2(fit.at), float(fit.turn), Vector2(fit.size) * 0.5, radius):
			return false
	if _origin_blocked(at, radius):
		return false
	return true

## How far the baked wreck reaches behind its origin.
static func _mesh_back_of(missing: Array, pose: String, seed_value: int) -> float:
	var mesh := _wreck_mesh(missing, pose, seed_value)
	return maxf(-mesh.get_aabb().position.z, 0.04)

static func _piece_back(kind: String) -> float:
	# Dress wrecks cycle poses, so clear the wall with the deepest back in the set.
	var missing: Array = ["head", "arms.R"] if kind == "wreck2" else ["arms.L", "feet.R"]
	var seed_value := 19 if kind == "wreck2" else 11
	var back := 0.04
	for pose in FLOOR_POSES:
		back = maxf(back, _mesh_back_of(missing, pose, seed_value))
	return back

## Inset from the inner floor edge so the wreck's back meets the wall face.
static func _floor_inset(kind: String, bay: Dictionary) -> float:
	var face := 0.04
	if str(bay.get("id", "")) == "pods":
		# Sit on the open floor. The bay lip stands about 1.02 m in from the wall face.
		face = 1.04
	elif bool(bay.get("low", false)):
		face = 0.02
	else:
		face = 0.06
	return maxf(face, 0.02) + _piece_back(kind) + 0.05

static func _bay_near(at: Vector2, inward: Vector2) -> Dictionary:
	var best := {}
	var best_d := INF
	var side := Vector2(inward.y, -inward.x)
	for bay in _bays:
		if (bay.inward as Vector2).dot(inward) < 0.7:
			continue
		# Stay inside this bay. A neighbour pod must not pull a plain-wall wreck inward.
		if absf((at - Vector2(bay.at)).dot(side)) > float(bay.half) + 0.2:
			continue
		var d: float = at.distance_to(bay.at)
		if d < best_d:
			best_d = d
			best = bay
	if not best.is_empty():
		return best
	for bay in _bays:
		if (bay.inward as Vector2).dot(inward) < 0.7:
			continue
		var d: float = at.distance_to(bay.at)
		if d < best_d:
			best_d = d
			best = bay
	return best

## True when the wreck's back is against a wall or a permanent prop.
static func _back_to_support(at: Vector2, yaw: float, outline: PackedVector2Array, kind: String = "wreck") -> bool:
	var back := Vector2(-sin(yaw), -cos(yaw))
	var mesh_back := _piece_back(kind)
	var edge := _closest_on_outline(at, outline)
	var inward_gap := at.distance_to(edge)
	var outward := _outward(at, edge, outline)
	if inward_gap <= mesh_back + 0.28 and back.dot(outward) > 0.55:
		return true
	var behind: Vector2 = at + back * (mesh_back + 0.08)
	for fit in EnvBiome.fittings:
		var fit_kind := str(fit.kind)
		if fit_kind.contains("wreck") or fit_kind.contains("junk"):
			continue
		if _prop_holds(behind, at, back, fit):
			return true
	return false

## Direction from the room out through the nearest wall.
static func _outward(at: Vector2, edge: Vector2, outline: PackedVector2Array) -> Vector2:
	var delta := edge - at
	if delta.length() < 0.001:
		return Vector2(0, -1)
	if Geometry2D.is_point_in_polygon(at, outline):
		return delta.normalized()
	return -delta.normalized()

static func _closest_on_outline(at: Vector2, outline: PackedVector2Array) -> Vector2:
	var best: Vector2 = outline[0]
	var best_d := INF
	for i in outline.size():
		var p: Vector2 = Geometry2D.get_closest_point_to_segment(at, outline[i], outline[(i + 1) % outline.size()])
		var d := at.distance_to(p)
		if d < best_d:
			best_d = d
			best = p
	return best

## True when `behind` sits on the prop and the wreck's back faces it.
static func _prop_holds(behind: Vector2, at: Vector2, back: Vector2, fit: Dictionary) -> bool:
	var to_fit: Vector2 = Vector2(fit.at) - at
	if to_fit.length() < 0.05 or back.dot(to_fit.normalized()) < 0.55:
		return false
	var half: Vector2 = Vector2(fit.size) * 0.5
	var local := (behind - Vector2(fit.at)).rotated(-float(fit.turn))
	return absf(local.x) <= half.x + 0.18 and absf(local.y) <= half.y + 0.18

## Slide every floor wreck until its back meets a wall or prop, or remove it.
static func _seat_wrecks(parent: Node3D, outline: PackedVector2Array, doors: Array) -> void:
	var wrecks: Array[Node3D] = []
	_collect_wrecks(parent, wrecks)
	for node in wrecks:
		if not is_instance_valid(node):
			continue
		_seat_one(node, outline, doors)
	# A late crate or belt must not keep a wreck on the conveyor.
	wrecks.clear()
	_collect_wrecks(parent, wrecks)
	for node in wrecks:
		if is_instance_valid(node) and _on_belt(node):
			_drop_wreck(node)

## Godot renames a second plant-wreck sibling, so recognise the baked mesh too.
static func _is_floor_wreck(node: Node) -> bool:
	var node_name := str(node.name)
	if node_name.begins_with("plant-hang") or node_name.begins_with("plant-wreck"):
		return true
	if node is MeshInstance3D:
		var mesh := (node as MeshInstance3D).mesh
		return mesh != null and mesh.has_meta("pose")
	if node.get_child_count() == 0:
		return false
	var child := node.get_child(0)
	if not child is MeshInstance3D or (child as MeshInstance3D).mesh == null:
		return false
	if (child as MeshInstance3D).mesh.has_meta("pose"):
		return true
	if not node_name.begins_with("@"):
		return false
	var worn: Material = (child as MeshInstance3D).material_override
	if worn != wreck_paint() and worn != _player_scrap_paint and (child as MeshInstance3D).get_surface_override_material(0) != _player_scrap_paint:
		return false
	var box: AABB = (child as MeshInstance3D).mesh.get_aabb()
	return box.size.y > 0.7 and box.size.y < 1.85 and box.size.x < 1.45

static func _collect_wrecks(node: Node, out: Array[Node3D]) -> void:
	if node is Node3D and _is_floor_wreck(node):
		if node.get_parent() == null or not str(node.get_parent().name).begins_with("plant-table"):
			out.append(node)
	for child in node.get_children():
		_collect_wrecks(child, out)

static func _seat_one(node: Node3D, outline: PackedVector2Array, doors: Array) -> void:
	var at := Vector2(node.global_position.x, node.global_position.z)
	var yaw := node.global_rotation.y
	var mesh_back := _node_back(node)
	var edge := _closest_on_outline(at, outline)
	var wall_gap := at.distance_to(edge)
	var outward := _outward(at, edge, outline)
	var back := Vector2(-sin(yaw), -cos(yaw))
	# A wreck set near a wall must face into the room.
	if wall_gap < 1.8 and back.dot(outward) < 0.35 and Vector2(sin(yaw), cos(yaw)).dot(outward) > 0.45:
		yaw += PI
		back = -back
		_move_wreck(node, at, yaw)
	var bay := _bay_near(edge + outward * EnvEdge.DEPTH, -outward)
	var face := 0.04
	if str(bay.get("id", "")) == "pods":
		face = 1.04
	var target_gap := face + mesh_back + 0.05
	if str(node.name).begins_with("plant-hang"):
		# Pod wrecks sit in front of the raised bay, back against the lip.
		if back.dot(outward) < 0.45:
			_drop_wreck(node)
			return
		var hang_gap := wall_gap - mesh_back
		if hang_gap >= face - 0.06 and hang_gap <= face + 0.22 and _finish_seat(node, outline):
			return
		var hang_target: Vector2 = edge - outward * target_gap
		if _seat_clear(hang_target, outline, doors, node):
			_move_wreck(node, hang_target, yaw)
			_note_fitting(at, hang_target)
			if _finish_seat(node, outline):
				return
		_drop_wreck(node)
		return
	if wall_gap < 2.4 and back.dot(outward) > 0.55:
		var target: Vector2 = edge - outward * target_gap
		if _seat_clear(target, outline, doors, node):
			_move_wreck(node, target, yaw)
			_note_fitting(at, target)
			if _finish_seat(node, outline):
				return
	if _back_to_support(at, yaw, outline, "wreck2" if _node_back(node) < 0.1 else "wreck") and _finish_seat(node, outline):
		return
	var propped := _prop_target(at, back, mesh_back)
	if not propped.is_empty() and _seat_clear(propped.target, outline, doors, node):
		_move_wreck(node, propped.target, yaw)
		_note_fitting(at, propped.target)
		if _finish_seat(node, outline):
			return
	_drop_wreck(node)
	_forget_fitting(at)

static func _node_back(node: Node3D) -> float:
	if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
		return maxf(-(node as MeshInstance3D).mesh.get_aabb().position.z, 0.04)
	for child in node.get_children():
		if child is MeshInstance3D and (child as MeshInstance3D).mesh != null:
			return maxf(-(child as MeshInstance3D).mesh.get_aabb().position.z, 0.04)
	return 0.2

static func _prop_behind(at: Vector2, back: Vector2) -> bool:
	# The back itself must meet the prop. A gap leaves the wreck out on the floor.
	var behind := at + back * 0.22
	for fit in EnvBiome.fittings:
		var kind := str(fit.kind)
		if kind.contains("wreck") or kind.contains("junk"):
			continue
		if _prop_holds(behind, at, back, fit):
			return true
	return false

static func _prop_target(at: Vector2, back: Vector2, mesh_back: float) -> Dictionary:
	var best := {}
	var best_d := INF
	for fit in EnvBiome.fittings:
		var kind := str(fit.kind)
		if kind.contains("wreck") or kind.contains("junk"):
			continue
		var to_fit: Vector2 = Vector2(fit.at) - at
		var dist := to_fit.length()
		if dist < 0.05 or dist > maxf(float(fit.size.x), float(fit.size.y)) * 0.7 + 1.3:
			continue
		if back.dot(to_fit.normalized()) < 0.55:
			continue
		var local_back := back.rotated(-float(fit.turn))
		var half: Vector2 = Vector2(fit.size) * 0.5
		var extent := absf(local_back.x) * half.x + absf(local_back.y) * half.y
		var target: Vector2 = Vector2(fit.at) - back * (extent + mesh_back + 0.06)
		if dist < best_d:
			best_d = dist
			best = {"target": target}
	return best

static func _seat_clear(at: Vector2, outline: PackedVector2Array, doors: Array, skip: Node3D) -> bool:
	if not Geometry2D.is_point_in_polygon(at, outline):
		return false
	for door in doors:
		if at.distance_to(door.position) < 2.2:
			return false
	if _origin_blocked(at, 0.28) or _body_blocked(at, skip.global_rotation.y, 0.22):
		return false
	var skip_at := Vector2(skip.global_position.x, skip.global_position.z)
	for other in _wreck_nodes(skip):
		if other == skip:
			continue
		var other_at := Vector2(other.global_position.x, other.global_position.z)
		if other_at.distance_to(skip_at) < 0.05:
			continue
		if at.distance_to(other_at) < 1.45:
			return false
	return true

static func _wreck_nodes(node: Node) -> Array[Node3D]:
	var out: Array[Node3D] = []
	var root := node
	while root.get_parent() != null:
		root = root.get_parent()
	_collect_wrecks(root, out)
	return out

static func _move_wreck(node: Node3D, next: Vector2, yaw: float) -> void:
	var old := Vector2(node.global_position.x, node.global_position.z)
	var host := node.get_parent()
	node.global_position = Vector3(next.x, node.global_position.y, next.y)
	node.global_rotation.y = yaw
	if host == null:
		return
	for child in host.get_children():
		if child is StaticBody3D and Vector2(child.global_position.x, child.global_position.z).distance_to(old) < 0.08:
			(child as Node3D).global_position = Vector3(next.x, child.global_position.y, next.y)
			(child as Node3D).global_rotation.y = yaw

static func _drop_wreck(node: Node3D) -> void:
	var old := Vector2(node.global_position.x, node.global_position.z)
	var host := node.get_parent()
	if host != null:
		for child in host.get_children():
			if child is StaticBody3D and Vector2(child.global_position.x, child.global_position.z).distance_to(old) < 0.08:
				child.free()
	node.free()

static func _note_fitting(old: Vector2, next: Vector2) -> void:
	for fit in EnvBiome.fittings:
		if str(fit.kind).contains("wreck") and Vector2(fit.at).distance_to(old) < 0.08:
			fit.at = next

## Seat again once crates and bins are in the room.
static func _seat_after_props(parent: Node3D, outline: PackedVector2Array, doors: Array) -> void:
	var pass_node := SeatPass.new()
	pass_node.name = "PlantWreckSeat"
	pass_node.host = parent
	pass_node.outline = outline.duplicate()
	pass_node.doors = doors.duplicate(true)
	parent.add_child(pass_node)

## Hips stay down against a wall or prop, and the forward legs stay off conveyors and crates.
static func _finish_seat(node: Node3D, outline: PackedVector2Array) -> bool:
	if not is_instance_valid(node):
		return false
	var at := Vector2(node.global_position.x, node.global_position.z)
	var yaw := node.global_rotation.y
	if _origin_blocked(at, 0.28) or _body_blocked(at, yaw, 0.2) or _on_belt(node):
		return false
	return _tight_back(node, outline)

## Legs reach about a metre forward. Keep that span off belts, shelves and crates.
static func _body_blocked(at: Vector2, yaw: float, pad: float) -> bool:
	var face := Vector2(sin(yaw), cos(yaw))
	for dist in [0.42, 0.84]:
		if _origin_blocked(at + face * dist, pad):
			return true
	return false

## True when the hips or the forward legs sit on a conveyor.
static func _on_belt(node: Node3D) -> bool:
	var at := Vector2(node.global_position.x, node.global_position.z)
	var yaw := node.global_rotation.y
	var face := Vector2(sin(yaw), cos(yaw))
	for fit in EnvBiome.fittings:
		var kind := str(fit.kind)
		if not (kind.contains("belt") or kind.contains("conveyor")):
			continue
		for dist in [0.0, 0.45, 0.9]:
			var sample: Vector2 = at + face * dist
			if _inside_box(sample, Vector2(fit.at), float(fit.turn), Vector2(fit.size) * 0.5, 0.12):
				return true
	return false

static func _tight_back(node: Node3D, outline: PackedVector2Array) -> bool:
	var at := Vector2(node.global_position.x, node.global_position.z)
	var yaw := node.global_rotation.y
	var back := Vector2(-sin(yaw), -cos(yaw))
	var mesh_back := _node_back(node)
	var edge := _closest_on_outline(at, outline)
	var wall_gap := at.distance_to(edge)
	var outward := _outward(at, edge, outline)
	var face := 0.04
	if str(node.name).begins_with("plant-hang"):
		face = 1.04
	var gap := wall_gap - mesh_back
	if back.dot(outward) > 0.55 and gap >= face - 0.08 and gap <= face + 0.24:
		return true
	return _prop_behind(at, back)

## True when a seat sits inside furniture or a crate that has not spawned yet.
static func _origin_blocked(at: Vector2, pad: float) -> bool:
	for fit in EnvBiome.fittings:
		var kind := str(fit.kind)
		if kind.contains("wreck") or kind.contains("junk"):
			continue
		if _inside_box(at, Vector2(fit.at), float(fit.turn), Vector2(fit.size) * 0.5, pad):
			return true
	for prop in EnvBiome.Layout.props:
		var half := _prop_half(str(prop.kind))
		var spot := Vector2(prop.at.x, prop.at.z) if prop.at is Vector3 else Vector2(prop.at)
		if _inside_box(at, spot, float(prop.turn), half, pad):
			return true
	if _seat_host != null:
		for child in _seat_host.get_children():
			if not str(child.name).begins_with("Breakable") or not child is Node3D:
				continue
			var prop := child as Node3D
			var half := _prop_half(str(prop.get("kind")))
			if _inside_box(at, Vector2(prop.global_position.x, prop.global_position.z), prop.global_rotation.y, half, pad):
				return true
	return false

static func _inside_box(at: Vector2, centre: Vector2, turn: float, half: Vector2, pad: float) -> bool:
	var local := (at - centre).rotated(-turn)
	return absf(local.x) < half.x + pad and absf(local.y) < half.y + pad

static func _prop_half(kind: String) -> Vector2:
	var Later = load("res://scripts/render/env/themes/kit.gd")
	if Later.PROPS.has(kind):
		var solid: Vector3 = Later.PROPS[kind].solid
		return Vector2(solid.x, solid.z) * 0.5 * 1.15
	return Vector2(0.7, 0.7)

## Move a wreck off a conveyor or crate and rest its back on that prop.
static func _step_off(node: Node3D, outline: PackedVector2Array, doors: Array) -> bool:
	var at := Vector2(node.global_position.x, node.global_position.z)
	var mesh_back := _node_back(node)
	var blocker := _blocker_at(at)
	if blocker.is_empty():
		return false
	var centre: Vector2 = blocker.at
	var mid := Vector2.ZERO
	for point in outline:
		mid += point
	mid /= float(outline.size())
	var away := mid - centre
	if away.length() < 0.05:
		away = at - centre
	if away.length() < 0.05:
		return false
	away = away.normalized()
	var target := at
	var clear := false
	for step in 16:
		target = centre + away * (0.35 + mesh_back + float(step) * 0.12)
		if not _origin_blocked(target, 0.28) and Geometry2D.is_point_in_polygon(target, outline):
			clear = true
			break
	if not clear:
		return false
	var yaw := atan2(away.x, away.y)
	if not _seat_clear(target, outline, doors, node):
		return false
	var old := at
	_move_wreck(node, target, yaw)
	_note_fitting(old, target)
	return true

static func _blocker_at(at: Vector2) -> Dictionary:
	for fit in EnvBiome.fittings:
		var kind := str(fit.kind)
		if kind.contains("wreck") or kind.contains("junk"):
			continue
		if _inside_box(at, Vector2(fit.at), float(fit.turn), Vector2(fit.size) * 0.5, 0.28):
			return {"at": Vector2(fit.at), "half": Vector2(fit.size) * 0.5}
	for prop in EnvBiome.Layout.props:
		var half := _prop_half(str(prop.kind))
		var spot := Vector2(prop.at.x, prop.at.z) if prop.at is Vector3 else Vector2(prop.at)
		if _inside_box(at, spot, float(prop.turn), half, 0.28):
			return {"at": spot, "half": half}
	return {}

static func _forget_fitting(old: Vector2) -> void:
	for i in range(EnvBiome.fittings.size() - 1, -1, -1):
		var fit: Dictionary = EnvBiome.fittings[i]
		if str(fit.kind).contains("wreck") and Vector2(fit.at).distance_to(old) < 0.08:
			EnvBiome.fittings.remove_at(i)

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

static func _wear_paint(bright: bool) -> ShaderMaterial:
	if bright:
		if _scrape_paint == null:
			_scrape_paint = _flat_paint(Color(0.62, 0.64, 0.70))
		return _scrape_paint
	if _scar_paint == null:
		_scar_paint = _flat_paint(Color(0.05, 0.055, 0.07))
	return _scar_paint

static func _flat_paint(colour: Color) -> ShaderMaterial:
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://scripts/render/chip_look.gdshader")
	paint.set_shader_parameter("colour", colour)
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


## Runs after the room has spawned its crates, then seats the wrecks again.
class SeatPass extends Node:
	var host: Node3D
	var outline: PackedVector2Array
	var doors: Array

	func _ready() -> void:
		await get_tree().process_frame
		await get_tree().process_frame
		await get_tree().process_frame
		if not is_instance_valid(host) or not host.is_inside_tree():
			queue_free()
			return
		var KitScript := load("res://scripts/render/env/plant_kit.gd")
		KitScript._seat_host = host
		KitScript._seat_wrecks(host, outline, doors)
		KitScript._seat_host = null
		KitScript.paint_scrap_robots(host)
		queue_free()

