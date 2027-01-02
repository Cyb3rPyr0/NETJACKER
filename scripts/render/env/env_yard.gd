class_name EnvYard
extends RefCounted
## Ground and fittings outside the walls, so a room does not sit in a black void.
## The camera-side edge stays low, so the fight stays readable.

const Props := preload("res://scripts/render/test_prop_models.gd")
const Kit := preload("res://scripts/render/cutscene/cutscene_kit.gd")
const TILE := 2.0
## How far the yard runs past the outer walls.
const PAD := 12.0
## Extra south pad, because the camera sits on that side.
const SOUTH_PAD := 16.0
const DECK := -0.04
const DROP := 1.45
## Nothing on the south yard rises above this.
const SOUTH_CAP := 0.38

## Paints follow each floor. `mode` picks the shader the room already uses.
const LOOKS: Dictionary = {
	"forge": {"mode": "panel", "deck": "dark", "plate": "gun", "alt": "metal", "grout": "black", "trim": "metal", "glow": "orange", "wet": "water", "accent": "orange"},
	"undercity": {"mode": "panel", "deck": "dark", "plate": "polymer", "alt": "gun", "grout": "black", "trim": "metal", "glow": "orange", "wet": "water", "accent": "gunlight"},
	"clinic": {"mode": "panel", "deck": "dark", "plate": "polymer", "alt": "gunlight", "grout": "black", "trim": "metal", "glow": "orange", "wet": "water", "accent": "gunlight"},
	"vault": {"mode": "panel", "deck": "black", "plate": "dark", "alt": "gun", "grout": "black", "trim": "metal", "glow": "orange", "wet": "water", "accent": "metal"},
	"market": {"mode": "later", "deck": "black", "plate": "stone", "alt": "dark", "grout": "black", "trim": "steel", "glow": "glow_amber", "wet": "blue", "accent": "glow_green"},
	"casino": {"mode": "later", "deck": "black", "plate": "dark", "alt": "purple", "grout": "black", "trim": "brass", "glow": "glow_red", "wet": "blue", "accent": "yellow"},
	"transit": {"mode": "later", "deck": "dark", "plate": "stone", "alt": "grey", "grout": "black", "trim": "steel", "glow": "glow_amber", "wet": "blue", "accent": "yellow"},
	"station": {"mode": "later", "deck": "black", "plate": "iron", "alt": "dark", "grout": "black", "trim": "steel", "glow": "glow_cyan", "wet": "blue", "accent": "chrome"},
	"dojo": {"mode": "later", "deck": "dark", "plate": "stone", "alt": "cardboard", "grout": "black", "trim": "iron", "glow": "glow_amber", "wet": "sewage", "accent": "cloth"},
	"plant": {"mode": "kit", "deck": "dark", "plate": "iron", "alt": "stone", "grout": "black", "trim": "steel", "glow": "glow_cyan", "wet": "teal", "accent": "yellow"},
	"armoury": {"mode": "kit", "deck": "dark", "plate": "iron", "alt": "stone", "grout": "black", "trim": "steel", "glow": "glow_amber", "wet": "teal", "accent": "yellow"},
	"archive": {"mode": "kit", "deck": "dark", "plate": "iron", "alt": "grey", "grout": "black", "trim": "steel", "glow": "glow_cyan", "wet": "teal", "accent": "white"},
	"factory": {"mode": "kit", "deck": "dark", "plate": "iron", "alt": "rust", "grout": "black", "trim": "steel", "glow": "glow_cyan", "wet": "teal", "accent": "yellow"},
	"hub": {"mode": "later", "deck": "dark", "plate": "iron", "alt": "stone", "grout": "black", "trim": "steel", "glow": "glow_cyan", "wet": "teal", "accent": "yellow"},
}

static var _look: Dictionary = {}
static var _mode := "panel"
static var _biome := "forge"
static var _doors: Array = []
static var _st: SurfaceTool
static var _rng := RandomNumberGenerator.new()


## Builds the yard. Returns extra lamps for the room lights.
static func build(parent: Node3D, outline: PackedVector2Array, doors: Array, biome: String, seed_value: int, theme: String = "fight") -> Array[Dictionary]:
	_biome = biome if LOOKS.has(biome) else "forge"
	_look = LOOKS[_biome]
	_mode = str(_look.mode)
	_doors = doors
	var special: bool = theme in EnvShapes.SPECIAL
	_rng.seed = seed_value + 91
	var root := Node3D.new()
	root.name = "EnvYard"
	parent.add_child(root)
	_st = SurfaceTool.new()
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var walls: PackedVector2Array = outline if _biome == "factory" else EnvEdge.outer(outline)
	var box: Rect2 = _bounds(walls)
	_ground(box, outline)
	_cliff(box)
	_rim(box)
	var lamps: Array[Dictionary] = []
	for i in walls.size():
		_wall_run(walls[i], walls[(i + 1) % walls.size()], walls, doors, lamps, special)
		_corner_post(walls, i)
	_distant(box, lamps)
	var drawn := MeshInstance3D.new()
	drawn.name = "YardMesh"
	drawn.mesh = _st.commit()
	drawn.material_override = _paint()
	if _mode == "kit":
		drawn.layers = 2
	root.add_child(drawn)
	return lamps


static func _paint() -> Material:
	if _mode == "kit":
		return Kit.paint()
	return EnvPanels.material()


static func _bounds(outline: PackedVector2Array) -> Rect2:
	var min_p: Vector2 = outline[0]
	var max_p: Vector2 = outline[0]
	for p in outline:
		min_p = Vector2(minf(min_p.x, p.x), minf(min_p.y, p.y))
		max_p = Vector2(maxf(max_p.x, p.x), maxf(max_p.y, p.y))
	var thick: float = EnvPanels.WALL_THICK
	min_p -= Vector2(thick + PAD, thick + PAD)
	max_p += Vector2(thick + PAD, thick + SOUTH_PAD)
	return Rect2(min_p, max_p - min_p)


static func _ground(box: Rect2, outline: PackedVector2Array) -> void:
	_quad_y(box.position, box.position + box.size, DECK - 0.02, str(_look.deck))
	var x0: float = floorf(box.position.x / TILE) * TILE
	var z0: float = floorf(box.position.y / TILE) * TILE
	var x1: float = box.position.x + box.size.x
	var z1: float = box.position.y + box.size.y
	var x: float = x0
	while x < x1 - 0.05:
		var z: float = z0
		while z < z1 - 0.05:
			if _tile_outside(outline, x, z) and not _in_door_corridor(x, z):
				var tone: String = str(_look.plate) if _rng.randf() < 0.72 else str(_look.alt)
				var inset := 0.05
				_quad_y(Vector2(x + inset, z + inset), Vector2(x + TILE - inset, z + TILE - inset), DECK, tone)
				if _rng.randf() < 0.08:
					_quad_y(Vector2(x + 0.7, z + 0.7), Vector2(x + 1.3, z + 1.3), DECK + 0.012, str(_look.trim))
			z += TILE
		x += TILE


## True when a deck plate would read as a lit spoke through a doorway seen from inside.
static func _in_door_corridor(x: float, z: float) -> bool:
	var center := Vector2(x + TILE * 0.5, z + TILE * 0.5)
	for door in _doors:
		var out := Vector2(door.dir)
		var along := Vector2(out.y, -out.x)
		var off: Vector2 = center - door.position
		var side: float = absf(off.dot(along))
		var front: float = off.dot(out)
		if side < EnvPanels.DOOR_OPENING * 0.55 and front > -TILE * 0.25 and front < PAD + 2.0:
			return true
	return false


## True when the whole 2 m plate sits outside the room, so no deck leaks in through a doorway.
static func _tile_outside(outline: PackedVector2Array, x: float, z: float) -> bool:
	for p in [Vector2(x, z), Vector2(x + TILE, z), Vector2(x + TILE, z + TILE), Vector2(x, z + TILE)]:
		if Geometry2D.is_point_in_polygon(p, outline):
			return false
	return true


static func _cliff(box: Rect2) -> void:
	var a := box.position
	var b := box.position + Vector2(box.size.x, 0.0)
	var c := box.position + box.size
	var d := box.position + Vector2(0.0, box.size.y)
	_face_drop(a, b)
	_face_drop(b, c)
	_face_drop(c, d)
	_face_drop(d, a)
	var far := 8.0
	_quad_y(a + Vector2(-far, -far), Vector2(c.x + far, a.y), DECK - DROP, str(_look.grout))
	_quad_y(Vector2(a.x - far, c.y), c + Vector2(far, far), DECK - DROP, str(_look.grout))
	_quad_y(Vector2(a.x - far, a.y), Vector2(a.x, c.y), DECK - DROP, str(_look.grout))
	_quad_y(Vector2(c.x, a.y), Vector2(c.x + far, c.y), DECK - DROP, str(_look.grout))


static func _rim(box: Rect2) -> void:
	var h: float = 0.28
	var t := 0.22
	var y: float = DECK + h * 0.5
	var a := box.position
	var s := box.size
	# South lip stays low for the camera.
	_box(Vector3(a.x + s.x * 0.5, y, a.y + s.y - t * 0.5), Vector3(s.x, h, t), str(_look.trim))
	_box(Vector3(a.x + s.x * 0.5, DECK + 0.55, a.y + t * 0.5), Vector3(s.x, 1.1, t), str(_look.deck))
	_box(Vector3(a.x + t * 0.5, DECK + 0.5, a.y + s.y * 0.5), Vector3(t, 1.0, s.y), str(_look.deck))
	_box(Vector3(a.x + s.x - t * 0.5, DECK + 0.5, a.y + s.y * 0.5), Vector3(t, 1.0, s.y), str(_look.deck))
	# A glow strip along the south lip.
	_box(Vector3(a.x + s.x * 0.5, DECK + h + 0.02, a.y + s.y - t * 0.5), Vector3(s.x - 0.4, 0.04, 0.06), str(_look.glow))


static func _wall_run(a: Vector2, b: Vector2, outline: PackedVector2Array, doors: Array, lamps: Array[Dictionary], special: bool) -> void:
	var length: float = a.distance_to(b)
	if length < 0.4:
		return
	var dir: Vector2 = (b - a) / length
	var inward: Vector2 = EnvWalls.inward_of(a, b, outline)
	var outward: Vector2 = -inward
	var south: bool = inward.y < -0.7
	var yaw: float = atan2(dir.x, dir.y)
	var gaps: Array = EnvWalls.gaps_on(a, b, doors)
	var lip: float = EnvPanels.TILE * 0.5
	var seg := 0.0
	if not special:
		for gap in gaps:
			_service_strip(a, dir, outward, seg, float(gap.at) - lip, yaw)
			seg = float(gap.at) + lip
		_service_strip(a, dir, outward, seg, length, yaw)
	var cursor := 0.8
	while cursor < length - 0.8:
		var at: Vector2 = a + dir * cursor + outward * 1.35
		if _near_gap(cursor, gaps) or Geometry2D.is_point_in_polygon(at, outline):
			cursor += 2.0
			continue
		_fitting(at, dir, outward, south, cursor)
		if not south and int(cursor) % 6 == 0:
			lamps.append({"at": Vector3(at.x, 1.6, at.y), "kind": EnvLights.FLOOR})
		cursor += 2.4 if south else 2.0
	if not special:
		_pipe_run(a, dir, outward, south, length, gaps, yaw)


## Pipe or rail outside the wall, broken at doors like the service strips.
static func _pipe_run(origin: Vector2, dir: Vector2, outward: Vector2, south: bool, length: float, gaps: Array, yaw: float) -> void:
	var lip: float = EnvPanels.TILE * 0.5
	var seg := 0.0
	var pipe_h: float = 0.16 if south else 0.28
	for gap in gaps:
		_pipe_piece(origin, dir, outward, south, seg, float(gap.at) - lip, pipe_h, yaw)
		seg = float(gap.at) + lip
	_pipe_piece(origin, dir, outward, south, seg, length, pipe_h, yaw)


static func _pipe_piece(origin: Vector2, dir: Vector2, outward: Vector2, south: bool, start: float, end: float, pipe_h: float, yaw: float) -> void:
	var span: float = end - start
	if span < 0.35:
		return
	var at: Vector2 = origin + dir * (start + span * 0.5) + outward * 0.95
	_box(Vector3(at.x, DECK + 0.22, at.y), Vector3(span - 0.2, pipe_h, 0.16), str(_look.trim), yaw)
	if not south:
		_box(Vector3(at.x, DECK + 0.55, at.y) + Vector3(outward.x, 0.0, outward.y) * 0.22, Vector3(span - 0.4, 0.12, 0.12), str(_look.accent), yaw)


## Apron and glow outside the wall, broken at every door so nothing reads as a spoke across the floor.
static func _service_strip(origin: Vector2, dir: Vector2, outward: Vector2, start: float, end: float, yaw: float) -> void:
	var span: float = end - start
	if span < 0.35:
		return
	var at: Vector2 = origin + dir * (start + span * 0.5) + outward * 0.7
	_box(Vector3(at.x, DECK + 0.02, at.y), Vector3(span + 0.4, 0.04, 1.4), str(_look.plate), yaw)
	_box(Vector3(at.x, DECK + 0.05, at.y), Vector3(span - 0.2, 0.03, 0.16), str(_look.glow), yaw)


static func _fitting(at: Vector2, dir: Vector2, outward: Vector2, south: bool, cursor: float) -> void:
	var yaw: float = atan2(dir.x, dir.y)
	var pick: int = int(cursor) % 5
	if south:
		match pick:
			0:
				_box(Vector3(at.x, DECK + 0.1, at.y), Vector3(0.9, 0.2, 0.55), str(_look.plate), yaw)
			1:
				_box(Vector3(at.x, DECK + 0.08, at.y), Vector3(1.2, 0.16, 0.28), str(_look.trim), yaw)
			2:
				_box(Vector3(at.x, DECK + 0.12, at.y), Vector3(0.45, 0.24, 0.45), str(_look.alt), yaw)
				_box(Vector3(at.x, DECK + 0.26, at.y), Vector3(0.2, 0.04, 0.2), str(_look.glow), yaw)
			3:
				_box(Vector3(at.x, DECK + 0.07, at.y), Vector3(1.4, 0.14, 0.4), str(_look.wet), yaw)
			_:
				_box(Vector3(at.x, DECK + 0.11, at.y), Vector3(0.7, 0.22, 0.5), str(_look.deck), yaw)
		return
	match pick:
		0:
			_stack(at, 1.5, yaw)
		1:
			_box(Vector3(at.x, DECK + 0.55, at.y), Vector3(0.7, 1.1, 0.7), str(_look.plate), yaw)
			_box(Vector3(at.x, DECK + 1.16, at.y), Vector3(0.74, 0.08, 0.74), str(_look.trim), yaw)
		2:
			_pipe_riser(at, outward, yaw)
		3:
			_box(Vector3(at.x, DECK + 0.4, at.y), Vector3(1.3, 0.8, 0.55), str(_look.alt), yaw)
			_box(Vector3(at.x, DECK + 0.86, at.y), Vector3(1.1, 0.08, 0.4), str(_look.glow), yaw)
		_:
			_box(Vector3(at.x, DECK + 0.7, at.y), Vector3(0.35, 1.4, 0.35), str(_look.trim), yaw)
			_box(Vector3(at.x, DECK + 1.48, at.y), Vector3(0.5, 0.12, 0.5), str(_look.glow), yaw)


static func _stack(at: Vector2, height: float, yaw: float) -> void:
	_box(Vector3(at.x, DECK + height * 0.5, at.y), Vector3(0.85, height, 0.85), str(_look.plate), yaw)
	_box(Vector3(at.x, DECK + height + 0.05, at.y), Vector3(0.9, 0.1, 0.9), str(_look.trim), yaw)


static func _pipe_riser(at: Vector2, outward: Vector2, yaw: float) -> void:
	_box(Vector3(at.x, DECK + 0.7, at.y), Vector3(0.22, 1.4, 0.22), str(_look.trim), yaw)
	var elbow: Vector2 = at + outward * 0.45
	_box(Vector3(elbow.x, DECK + 1.35, elbow.y), Vector3(0.18, 0.18, 0.9), str(_look.accent), yaw)


static func _corner_post(outline: PackedVector2Array, i: int) -> void:
	var before: Vector2 = EnvWalls.inward_of(outline[i - 1], outline[i], outline)
	var after: Vector2 = EnvWalls.inward_of(outline[i], outline[(i + 1) % outline.size()], outline)
	var outward: Vector2 = -(before + after).normalized()
	var south: bool = outward.y > 0.55
	var at: Vector2 = outline[i] + outward * 0.7
	var h: float = SOUTH_CAP if south else 1.7
	_box(Vector3(at.x, DECK + h * 0.5, at.y), Vector3(0.38, h, 0.38), str(_look.trim))
	_box(Vector3(at.x, DECK + h + 0.04, at.y), Vector3(0.46, 0.08, 0.46), str(_look.glow))


static func _distant(box: Rect2, lamps: Array[Dictionary]) -> void:
	var a := box.position
	var s := box.size
	# North and side silhouettes. South stays a low skyline.
	_block_row(Vector2(a.x + 2.0, a.y + 1.6), Vector2(1.0, 0.0), s.x - 4.0, false)
	_block_row(Vector2(a.x + 1.6, a.y + 2.0), Vector2(0.0, 1.0), s.y - 4.0, false)
	_block_row(Vector2(a.x + s.x - 1.6, a.y + 2.0), Vector2(0.0, 1.0), s.y - 4.0, false)
	_block_row(Vector2(a.x + 2.0, a.y + s.y - 2.2), Vector2(1.0, 0.0), s.x - 4.0, true)
	lamps.append({"at": Vector3(a.x + s.x * 0.5, 1.2, a.y + 2.4), "kind": EnvLights.WALL})
	lamps.append({"at": Vector3(a.x + 2.2, 1.2, a.y + s.y * 0.5), "kind": EnvLights.FLOOR})
	lamps.append({"at": Vector3(a.x + s.x - 2.2, 1.2, a.y + s.y * 0.5), "kind": EnvLights.FLOOR})


static func _block_row(origin: Vector2, dir: Vector2, length: float, south: bool) -> void:
	var cursor := 0.0
	var yaw: float = atan2(dir.x, dir.y)
	while cursor < length:
		var at: Vector2 = origin + dir * cursor
		var w: float = 1.6 + _rng.randf() * 1.4
		var h: float = (0.22 + _rng.randf() * 0.14) if south else (1.1 + _rng.randf() * 1.3)
		var d: float = 0.7 + _rng.randf() * 0.5
		_box(Vector3(at.x, DECK + h * 0.5, at.y), Vector3(w, h, d), str(_look.plate if _rng.randf() < 0.6 else _look.alt), yaw)
		if not south and _rng.randf() < 0.45:
			_box(Vector3(at.x, DECK + h + 0.04, at.y), Vector3(w * 0.5, 0.06, 0.08), str(_look.glow), yaw)
		elif south:
			_box(Vector3(at.x, DECK + h + 0.02, at.y), Vector3(w * 0.6, 0.04, 0.06), str(_look.glow), yaw)
		cursor += w + 0.7


static func _near_gap(cursor: float, gaps: Array) -> bool:
	for gap in gaps:
		if absf(float(gap.at) - cursor) < 1.6:
			return true
	return false


static func _face_drop(a: Vector2, b: Vector2) -> void:
	var top_a := Vector3(a.x, DECK, a.y)
	var top_b := Vector3(b.x, DECK, b.y)
	var bot_a := Vector3(a.x, DECK - DROP, a.y)
	var bot_b := Vector3(b.x, DECK - DROP, b.y)
	var n: Vector3 = (top_b - top_a).cross(bot_a - top_a).normalized()
	# Outward normal: reverse if it points toward the yard centre.
	_tri(top_a, bot_a, top_b, n, str(_look.deck))
	_tri(top_b, bot_a, bot_b, n, str(_look.deck))


static func _quad_y(a: Vector2, b: Vector2, y: float, paint: String) -> void:
	var p0 := Vector3(a.x, y, a.y)
	var p1 := Vector3(b.x, y, a.y)
	var p2 := Vector3(b.x, y, b.y)
	var p3 := Vector3(a.x, y, b.y)
	_tri(p0, p1, p2, Vector3.UP, paint)
	_tri(p0, p2, p3, Vector3.UP, paint)


static func _box(at: Vector3, size: Vector3, paint: String, yaw: float = 0.0) -> void:
	if at.z > 0.0 and size.y > SOUTH_CAP and _south_of_room(at):
		size.y = SOUTH_CAP
		at.y = DECK + size.y * 0.5
	var turn := Basis(Vector3.UP, yaw)
	var hx: float = size.x * 0.5
	var hy: float = size.y * 0.5
	var hz: float = size.z * 0.5
	var faces: Array = [
		[Vector3(-hx, -hy, hz), Vector3(hx, -hy, hz), Vector3(hx, hy, hz), Vector3(-hx, hy, hz), Vector3.BACK],
		[Vector3(hx, -hy, -hz), Vector3(-hx, -hy, -hz), Vector3(-hx, hy, -hz), Vector3(hx, hy, -hz), Vector3.FORWARD],
		[Vector3(hx, -hy, hz), Vector3(hx, -hy, -hz), Vector3(hx, hy, -hz), Vector3(hx, hy, hz), Vector3.RIGHT],
		[Vector3(-hx, -hy, -hz), Vector3(-hx, -hy, hz), Vector3(-hx, hy, hz), Vector3(-hx, hy, -hz), Vector3.LEFT],
		[Vector3(-hx, hy, hz), Vector3(hx, hy, hz), Vector3(hx, hy, -hz), Vector3(-hx, hy, -hz), Vector3.UP],
		[Vector3(-hx, -hy, -hz), Vector3(hx, -hy, -hz), Vector3(hx, -hy, hz), Vector3(-hx, -hy, hz), Vector3.DOWN],
	]
	for face in faces:
		var n: Vector3 = turn * (face[4] as Vector3)
		var p0: Vector3 = at + turn * (face[0] as Vector3)
		var p1: Vector3 = at + turn * (face[1] as Vector3)
		var p2: Vector3 = at + turn * (face[2] as Vector3)
		var p3: Vector3 = at + turn * (face[3] as Vector3)
		_tri(p0, p1, p2, n, paint)
		_tri(p0, p2, p3, n, paint)


## True when a point sits on the camera side of a typical room.
static func _south_of_room(at: Vector3) -> bool:
	return at.z > 4.0


static func _tri(a: Vector3, b: Vector3, c: Vector3, n: Vector3, paint: String) -> void:
	var slot: int = _slot(paint)
	for p in [a, b, c]:
		if _mode == "kit":
			_st.set_uv2(Vector2(slot, 0.0))
		elif _mode == "later":
			_st.set_color(Color8(slot * 8, 0, 0))
		else:
			_st.set_color(Color8(slot * 16, 0, 0))
		_st.set_normal(n)
		_st.add_vertex(p)


static func _slot(paint: String) -> int:
	if _mode == "kit":
		var names: Array[String] = ["white", "grey", "steel", "dark", "black", "teal", "red", "green", "yellow", "blue", "cardboard", "orange", "glow_cyan", "glow_green", "glow_red", "glow_amber", "screen", "glass", "purple", "chrome", "iron", "rust", "brass", "stone", "sewage", "verdigris", "paintred", "cloth"]
		var i: int = names.find(paint)
		return i if i >= 0 else 3
	if _mode == "later":
		var i: int = Props.KIT_TONES.keys().find(paint)
		return i if i >= 0 else 3
	var i: int = EnvPanels.PAINTS.find(paint)
	return i if i >= 0 else 4
