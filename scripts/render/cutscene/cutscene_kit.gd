extends RefCounted
## Builds the robot factory's machinery out of bevelled blocks.

const Props := preload("res://scripts/render/test_prop_models.gd")
const Toon := preload("res://scripts/render/test_toon.gd")

enum { WHITE, GREY, STEEL, DARK, BLACK, TEAL, RED, GREEN, YELLOW, BLUE, CARD, ORANGE,
	G_CYAN, G_GREEN, G_RED, G_AMBER, SCREEN, GLASS, PURPLE, CHROME, IRON, RUST, BRASS, STONE, GRIME, VERD, PAINT, OCHRE }

static var _made: Dictionary = {}
static var _paint: ShaderMaterial

var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _uv := PackedVector2Array()
var _c := PackedColorArray()
var _i := PackedInt32Array()
var _ink_v := PackedVector3Array()
var _ink_n := PackedVector3Array()
var _ink_i := PackedInt32Array()
var at := Transform3D.IDENTITY
## Off for flat floor detail, which needs no ink line.
var ink := true

## A model by name, built once and shared.
static func make(parent: Node, id: String, where := Vector3.ZERO) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh(id)
	node.position = where
	node.layers = Toon.DRAW_LAYER
	parent.add_child(node)
	return node

static func mesh(id: String) -> ArrayMesh:
	if not _made.has(id):
		var k = load("res://scripts/render/cutscene/cutscene_kit.gd").new()
		k.call("_" + id)
		_made[id] = k.commit()
	return _made[id]

static var _shader: Shader

## The prop shader with a switch for its lamps.
static func shader() -> Shader:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = Props.KIT.code.replace("uniform bool joined = false;", "uniform bool joined = false;\nuniform float lamps_on = 1.0;").replace("ALBEDO = tone;\n\t\tEMISSION = tone * 0.9 * lamp_flicker;", "ALBEDO = tone * mix(0.12, 1.0, lamps_on);\n\t\tEMISSION = tone * 0.9 * lamps_on * lamp_flicker;")
	return _shader

static func switch(k: float) -> void:
	paint().set_shader_parameter("lamps_on", k)

static func paint() -> ShaderMaterial:
	if _paint == null:
		_paint = Props._kit("kit", false, true).duplicate()
		_paint.shader = shader()
		_paint.next_pass = null
		_paint.set_shader_parameter("clean", true)
		var tones: PackedColorArray = _paint.get_shader_parameter("palette")
		# Cool factory steel, off-white casings and safety yellow. The spare slots hold floor and wall tones.
		var look := {WHITE: "959ca4", GREY: "5a6270", STEEL: "7c8694", DARK: "323844", BLACK: "171a21", TEAL: "2f6f78",
			YELLOW: "c49a2a", ORANGE: "b8642a", BLUE: "34486c", G_CYAN: "35d6ff", G_AMBER: "ffb030", SCREEN: "1a5c8c",
			IRON: "464a52", RUST: "3c4048", BRASS: "a8843c", STONE: "4e525a", GRIME: "202328", VERD: "36444c", PAINT: "8a3a34", OCHRE: "7a6634"}
		for slot: int in look:
			tones[slot] = Color(look[slot])
		_paint.set_shader_parameter("palette", tones)
	return _paint

func commit() -> ArrayMesh:
	var m := ArrayMesh.new()
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _v
	a[Mesh.ARRAY_NORMAL] = _n
	a[Mesh.ARRAY_TEX_UV2] = _uv
	a[Mesh.ARRAY_INDEX] = _i
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	m.surface_set_material(0, paint())
	if not _ink_i.is_empty():
		var b := []
		b.resize(Mesh.ARRAY_MAX)
		b[Mesh.ARRAY_VERTEX] = _ink_v
		b[Mesh.ARRAY_NORMAL] = _ink_n
		b[Mesh.ARRAY_INDEX] = _ink_i
		var col := PackedColorArray()
		col.resize(_ink_v.size())
		col.fill(Color(0, 1, 1))
		b[Mesh.ARRAY_COLOR] = col
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b)
		m.surface_set_material(1, _ink())
	return m

static var _line: ShaderMaterial
static func _ink() -> ShaderMaterial:
	if _line == null:
		_line = ShaderMaterial.new()
		_line.shader = Toon.OUTLINE
		_line.set_shader_parameter("width", 0.014)
	return _line

func _glowing(slot: int) -> bool:
	return slot >= 12 and slot <= 16

## One flat face, turned away from `mid`.
func _face(p: Array, mid: Vector3, slot: int, bevel := 0.0) -> void:
	var n: Vector3 = ((p[2] as Vector3) - p[0]).cross((p[1] as Vector3) - p[0])
	if n.length_squared() < 1e-14:
		return
	n = n.normalized()
	var c := Vector3.ZERO
	for q: Vector3 in p:
		c += q
	c /= p.size()
	var flip := n.dot(c - mid) < 0.0
	if flip:
		n = -n
	var base := _v.size()
	var wn := (at.basis * n).normalized()
	for q: Vector3 in p:
		_v.append(at * q)
		_n.append(wn)
		_uv.append(Vector2(slot + 0.25, bevel))
	for k in range(1, p.size() - 1):
		_i.append(base)
		_i.append(base + (k + 1 if flip else k))
		_i.append(base + (k if flip else k + 1))

## A hull for the ink line: points with outward directions and faces.
func _hull(p: Array, d: Array, faces: Array) -> void:
	var base := _ink_v.size()
	var mid := Vector3.ZERO
	for q: Vector3 in p:
		mid += q
	mid /= p.size()
	for k in p.size():
		_ink_v.append(at * p[k])
		_ink_n.append((at.basis * (d[k] as Vector3)).normalized())
	for f: Array in faces:
		var n: Vector3 = ((p[f[2]] as Vector3) - p[f[0]]).cross((p[f[1]] as Vector3) - p[f[0]])
		var flip := n.dot((p[f[0]] as Vector3) - mid) < 0.0
		for k in range(1, f.size() - 1):
			_ink_i.append(base + f[0])
			_ink_i.append(base + (f[k + 1] if flip else f[k]))
			_ink_i.append(base + (f[k] if flip else f[k + 1]))

## A block with cut edges. `top` narrows its upper face.
func box(c: Vector3, s: Vector3, slot: int, cut := 0.025, turn := Vector3.ZERO, top := Vector2.ONE) -> void:
	var keep := at
	at = keep * Transform3D(Basis.from_euler(turn), c)
	var h := s * 0.5
	var e := minf(cut, minf(h.x, minf(h.y, h.z)) * 0.6)
	var corner := func(x: float, y: float, z: float, axis: int) -> Vector3:
		var q := Vector3(x * (h.x - e), y * (h.y - e), z * (h.z - e))
		if axis >= 0:
			q[axis] = [x, y, z][axis] * h[axis]
		elif e <= 0.0:
			q = Vector3(x, y, z) * h
		if y > 0.0:
			q.x *= top.x
			q.z *= top.y
		return q
	var ring := [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
	for axis in 3:
		for sg in [-1.0, 1.0]:
			var f := []
			for r: Vector2 in ring:
				var q := Vector3.ZERO
				q[axis] = sg
				q[(axis + 1) % 3] = r.x
				q[(axis + 2) % 3] = r.y
				f.append(corner.call(q.x, q.y, q.z, axis if e > 0.0 else -1))
			_face(f, Vector3.ZERO, slot)
	if e > 0.0:
		for axis in 3:
			var a1 := (axis + 1) % 3
			var a2 := (axis + 2) % 3
			for r: Vector2 in ring:
				var f := []
				for w in [[-1.0, a1], [1.0, a1], [1.0, a2], [-1.0, a2]]:
					var q := Vector3.ZERO
					q[axis] = w[0]
					q[a1] = r.x
					q[a2] = r.y
					f.append(corner.call(q.x, q.y, q.z, w[1]))
				_face(f, Vector3.ZERO, slot, 1.0)
		for x in [-1.0, 1.0]:
			for y in [-1.0, 1.0]:
				for z in [-1.0, 1.0]:
					_face([corner.call(x, y, z, 0), corner.call(x, y, z, 1), corner.call(x, y, z, 2)], Vector3.ZERO, slot, 1.0)
	if ink and not _glowing(slot) and maxf(s.x, maxf(s.y, s.z)) > 0.07:
		var p := []
		var d := []
		for k in 8:
			var q := Vector3(1 if k & 1 else -1, 1 if k & 2 else -1, 1 if k & 4 else -1)
			var w := q * (h - Vector3.ONE * e * 0.5)
			if q.y > 0.0:
				w.x *= top.x
				w.z *= top.y
			p.append(w)
			d.append(q.normalized())
		_hull(p, d, [[0, 1, 3, 2], [4, 5, 7, 6], [0, 1, 5, 4], [2, 3, 7, 6], [0, 2, 6, 4], [1, 3, 7, 5]])
	at = keep

## A turned shape along y. `rings` holds (radius, y) from bottom to top.
func lathe(c: Vector3, rings: Array, slot: int, sides := 12, turn := Vector3.ZERO) -> void:
	var keep := at
	at = keep * Transform3D(Basis.from_euler(turn), c)
	var y0: float = rings[0].y
	var y1: float = rings[-1].y
	var mid := Vector3(0, (y0 + y1) * 0.5, 0)
	var pt := func(i: int, s: int) -> Vector3:
		var a := TAU * (s + 0.5) / sides
		return Vector3(cos(a) * rings[i].x, rings[i].y, sin(a) * rings[i].x)
	var last := rings.size() - 1
	for s in sides:
		for i in last:
			var a: Vector3 = pt.call(i, s)
			var b: Vector3 = pt.call(i, s + 1)
			var cc: Vector3 = pt.call(i + 1, s + 1)
			var d: Vector3 = pt.call(i + 1, s)
			var dr: float = rings[i + 1].x - rings[i].x
			var dy: float = rings[i + 1].y - rings[i].y
			var out := Vector3(cos(TAU * (s + 1.0) / sides), 0, sin(TAU * (s + 1.0) / sides))
			var want := out * dy - Vector3.UP * dr
			var fc := (a + b + cc + d) * 0.25
			_face([a, b, cc, d], fc - want, slot, 1.0 if absf(dr) > 0.001 and absf(dy) > 0.001 else 0.0)
	for i in [0, last]:
		if rings[i].x > 0.001:
			var f := []
			for s in sides:
				f.append(pt.call(i, s))
			_face(f, mid, slot)
	if ink and not _glowing(slot):
		var p := []
		var d := []
		var faces := []
		for i in rings.size():
			for s in sides:
				var q: Vector3 = pt.call(i, s)
				p.append(q)
				var o := Vector3(q.x, 0, q.z).normalized()
				o.y = -0.7 if i == 0 else (0.7 if i == last else 0.0)
				d.append(o)
				if i < last:
					var n := (s + 1) % sides
					faces.append([i * sides + s, i * sides + n, (i + 1) * sides + n, (i + 1) * sides + s])
		var lo := []
		var hi := []
		for s in sides:
			lo.append(s)
			hi.append(last * sides + s)
		faces.append(lo)
		faces.append(hi)
		_hull(p, d, faces)
	at = keep

## A cylinder along y, or along x or z with `axis`.
func cyl(c: Vector3, r: float, h: float, slot: int, axis := "y", sides := 12) -> void:
	var e := minf(r * 0.15, h * 0.2)
	var turn := Vector3.ZERO if axis == "y" else (Vector3(0, 0, PI / 2) if axis == "x" else Vector3(PI / 2, 0, 0))
	lathe(c, [Vector2(r - e, -h * 0.5), Vector2(r, -h * 0.5 + e), Vector2(r, h * 0.5 - e), Vector2(r - e, h * 0.5)], slot, sides, turn)

## A bar from a to b.
func bar(a: Vector3, b: Vector3, w: float, slot: int, round_bar := false, d := -1.0) -> void:
	var keep := at
	var y := (b - a).normalized()
	var x := y.cross(Vector3.BACK if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	at = keep * Transform3D(Basis(x, y, x.cross(y)), (a + b) * 0.5)
	var l := a.distance_to(b)
	if round_bar:
		cyl(Vector3.ZERO, w * 0.5, l, slot, "y", 8)
	else:
		box(Vector3.ZERO, Vector3(w, l, d if d > 0.0 else w), slot, w * 0.15)
	at = keep

func bolts(c: Vector3, span: Vector2, n: int, face := "z") -> void:
	for i in n:
		var o := span * (float(i) / maxf(n - 1, 1) - 0.5)
		var p := c + (Vector3(o.x, o.y, 0) if face == "z" else (Vector3(o.x, 0, o.y) if face == "y" else Vector3(0, o.y, o.x)))
		var was := ink
		ink = false
		box(p, Vector3(0.04, 0.04, 0.04), CHROME, 0.0)
		ink = was

func stripes(c: Vector3, w: float, h: float, turn := Vector3.ZERO) -> void:
	var keep := at
	at = keep * Transform3D(Basis.from_euler(turn), c)
	box(Vector3.ZERO, Vector3(w, h, 0.02), BLACK, 0.0)
	var step := h * 1.3
	var n := int(w / step)
	for i in n:
		var x := -w * 0.5 + (i + 0.5) * w / n
		var q := step * 0.25
		var s := h * 0.3
		_face([Vector3(x - q - s, -h * 0.5, 0.013), Vector3(x + q - s, -h * 0.5, 0.013), Vector3(x + q + s, h * 0.5, 0.013), Vector3(x - q + s, h * 0.5, 0.013)], Vector3(x, 0, -1), YELLOW)
	at = keep

func vents(c: Vector3, w: float, n: int, turn := Vector3.ZERO) -> void:
	var keep := at
	at = keep * Transform3D(Basis.from_euler(turn), c)
	box(Vector3.ZERO, Vector3(w + 0.06, n * 0.07 + 0.05, 0.02), BLACK, 0.0)
	for i in n:
		box(Vector3(0, (i - (n - 1) * 0.5) * 0.07, 0.015), Vector3(w, 0.03, 0.03), STEEL, 0.0, Vector3(0.5, 0, 0))
	at = keep

## A flat patch facing up, or facing +z when `upright`.
func patch(c: Vector3, w: float, d: float, slot: int, upright := false, yaw := 0.0) -> void:
	var x := Vector3(cos(yaw), 0, -sin(yaw)) * w * 0.5
	var y := Vector3.UP * d * 0.5 if upright else Vector3(sin(yaw), 0, cos(yaw)) * d * 0.5
	var n := Vector3(sin(yaw), 0, cos(yaw)) if upright else Vector3.UP
	_face([c - x - y, c + x - y, c + x + y, c - x + y], c - n, slot)

## A flat shape facing up, from points in x and z.
func shape(points: Array, y: float, slot: int) -> void:
	var f := []
	var mid := Vector3.ZERO
	for q: Vector2 in points:
		f.append(Vector3(q.x, y, q.y))
		mid += Vector3(q.x, y, q.y)
	_face(f, mid / f.size() - Vector3.UP, slot)

## A flat ring facing up, from angle a0 to a1.
func arc(c: Vector3, r0: float, r1: float, slot: int, sides := 32, a0 := 0.0, a1 := TAU) -> void:
	for i in sides:
		var a := lerpf(a0, a1, float(i) / sides)
		var b := lerpf(a0, a1, float(i + 1) / sides)
		var u := Vector3(cos(a), 0, sin(a))
		var v := Vector3(cos(b), 0, sin(b))
		_face([c + u * r0, c + u * r1, c + v * r1, c + v * r0], c + u * r0 - Vector3.UP, slot)

## Hazard stripes painted on the floor along x, or along z.
func band(c: Vector3, length: float, w: float, along_z := false) -> void:
	var keep := at
	at = keep * Transform3D(Basis(Vector3.UP, PI / 2 if along_z else 0.0), c)
	patch(Vector3.ZERO, length, w, BLACK)
	var n := maxi(int(length / (w * 1.2)), 1)
	var step := length / n
	for i in n:
		var x := -length * 0.5 + i * step + step * 0.1
		var q := step * 0.45
		var s := step * 0.35
		shape([Vector2(x, w * 0.5), Vector2(x + q, w * 0.5), Vector2(x + q + s, -w * 0.5), Vector2(x + s, -w * 0.5)], 0.004, YELLOW)
	at = keep

# --- models ---

## Two metres of conveyor bed. Its top is at 0.7.
func _bed() -> void:
	box(Vector3(0, 0.5, 0), Vector3(2.0, 0.3, 1.5), BLACK, 0.02)
	for z in [-1.0, 1.0]:
		box(Vector3(0, 0.52, z * 0.82), Vector3(2.0, 0.42, 0.14), GREY, 0.03)
		box(Vector3(0, 0.75, z * 0.84), Vector3(2.0, 0.06, 0.2), STEEL, 0.015)
		box(Vector3(0, 0.5, z * 0.9), Vector3(1.5, 0.24, 0.04), DARK, 0.012)
		stripes(Vector3(0, 0.5, z * 0.925), 0.8, 0.12, Vector3(0, 0 if z > 0 else PI, 0))
		for x in [-0.6, 0.6]:
			box(Vector3(x, 0.5, z * 0.925), Vector3(0.16, 0.08, 0.03), G_AMBER, 0.0)
		for x in [-0.9, 0.9]:
			box(Vector3(x, 0.36, z * 0.86), Vector3(0.2, 0.72, 0.26), DARK, 0.03)
			box(Vector3(x, 0.04, z * 0.9), Vector3(0.34, 0.08, 0.4), STEEL, 0.02)
			bolts(Vector3(x, 0.5, z * 1.0), Vector2(0, 0.3), 2)
		for i in 5:
			cyl(Vector3(-0.8 + i * 0.4, 0.66, z * 0.9), 0.035, 0.05, BRASS, "z", 8)
	box(Vector3(0, 0.2, 0), Vector3(2.0, 0.1, 1.3), DARK, 0.02)

## One slat of the moving belt.
func _slat() -> void:
	box(Vector3(0, 0.675, 0), Vector3(0.36, 0.05, 1.46), GREY, 0.015)
	box(Vector3(0, 0.702, 0), Vector3(0.06, 0.012, 1.3), DARK, 0.0)
	for z in [-0.6, 0.6]:
		box(Vector3(0.1, 0.702, z), Vector3(0.08, 0.012, 0.12), YELLOW, 0.0)

func _bed_end() -> void:
	cyl(Vector3(0, 0.45, 0), 0.27, 1.5, DARK, "z", 16)
	for z in [-1.0, 1.0]:
		cyl(Vector3(0, 0.45, z * 0.84), 0.34, 0.16, GREY, "z", 16)
		cyl(Vector3(0, 0.45, z * 0.95), 0.16, 0.1, YELLOW, "z", 10)
		cyl(Vector3(0, 0.45, z * 1.02), 0.07, 0.08, CHROME, "z", 8)
	box(Vector3(0.1, 0.12, 0), Vector3(0.6, 0.24, 1.7), DARK, 0.03)

## The pallet the frame rides on, origin at its top.
func _pallet() -> void:
	box(Vector3(0, -0.06, 0), Vector3(1.5, 0.12, 1.3), DARK, 0.03)
	box(Vector3(0, -0.005, 0.05), Vector3(1.2, 0.03, 0.95), GREY, 0.01)
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			box(Vector3(x * 0.66, -0.03, z * 0.56), Vector3(0.22, 0.12, 0.22), YELLOW, 0.025)
		box(Vector3(x * 0.755, -0.06, 0), Vector3(0.02, 0.04, 0.6), G_CYAN, 0.0)
	stripes(Vector3(0, -0.06, 0.655), 0.9, 0.07)

## Mast behind the frame. Origin at the pallet top.
func _mast() -> void:
	box(Vector3(0, 0.1, -0.5), Vector3(0.7, 0.2, 0.3), GREY, 0.03)
	for x in [-0.16, 0.16]:
		box(Vector3(x, 1.1, -0.52), Vector3(0.1, 2.0, 0.14), STEEL, 0.02)
		cyl(Vector3(x * 1.6, 0.9, -0.52), 0.03, 1.5, CHROME, "y", 8)
	box(Vector3(0, 1.1, -0.56), Vector3(0.24, 1.9, 0.05), BLACK, 0.0)
	for i in 8:
		box(Vector3(0, 0.4 + i * 0.2, -0.53), Vector3(0.2, 0.04, 0.04), DARK, 0.0)
	box(Vector3(0, 2.15, -0.52), Vector3(0.56, 0.16, 0.24), YELLOW, 0.03)
	box(Vector3(0, 2.15, -0.395), Vector3(0.3, 0.05, 0.02), G_AMBER, 0.0)

## The cradle that carries the head up the mast. Origin under the head.
func _cradle() -> void:
	box(Vector3(0, -0.06, -0.5), Vector3(0.5, 0.2, 0.22), ORANGE, 0.03)
	box(Vector3(0, -0.08, -0.25), Vector3(0.16, 0.08, 0.5), STEEL, 0.02)
	cyl(Vector3(0, -0.04, 0), 0.17, 0.07, DARK)
	cyl(Vector3(0, -0.04, 0), 0.178, 0.025, G_CYAN)
	for x in [-1.0, 1.0]:
		box(Vector3(x * 0.2, 0.03, 0), Vector3(0.05, 0.14, 0.16), YELLOW, 0.015)

## Clamp that holds the chassis from behind. Origin at the chassis back.
func _clamp() -> void:
	box(Vector3(0, 0, -0.38), Vector3(0.5, 0.18, 0.2), GREY, 0.03)
	box(Vector3(0, 0, -0.18), Vector3(0.14, 0.1, 0.36), STEEL, 0.02)
	for x in [-1.0, 1.0]:
		box(Vector3(x * 0.17, 0, -0.02), Vector3(0.06, 0.12, 0.24), YELLOW, 0.015)
	box(Vector3(0, 0, -0.1), Vector3(0.4, 0.1, 0.06), DARK, 0.015)

## A gantry column behind the belt, with 3 m of truss running along +x.
func _column() -> void:
	_post()
	var z := -2.3
	box(Vector3(1.5, 4.3, z), Vector3(3.0, 0.3, 0.3), DARK, 0.03)
	bar(Vector3(0.2, 4.15, z), Vector3(1.5, 3.5, z), 0.1, STEEL)
	bar(Vector3(2.8, 4.15, z), Vector3(1.5, 3.5, z), 0.1, STEEL)
	box(Vector3(1.5, 3.5, z), Vector3(3.0, 0.12, 0.14), STEEL, 0.02)
	# Lamp housing under the beam.
	box(Vector3(1.5, 4.05, z + 0.3), Vector3(1.4, 0.16, 0.4), BLACK, 0.03)
	box(Vector3(1.5, 3.96, z + 0.3), Vector3(1.2, 0.04, 0.26), G_AMBER, 0.0)

func _post() -> void:
	var z := -2.3
	box(Vector3(0, 0.15, z), Vector3(0.9, 0.3, 0.9), DARK, 0.04)
	box(Vector3(0, 0.34, z), Vector3(0.7, 0.1, 0.7), STEEL, 0.02)
	box(Vector3(0, 2.6, z), Vector3(0.42, 4.6, 0.42), GREY, 0.04)
	box(Vector3(0, 2.6, z + 0.215), Vector3(0.2, 3.6, 0.03), BLACK, 0.0)
	for i in 9:
		box(Vector3(0, 1.0 + i * 0.4, z + 0.23), Vector3(0.3, 0.06, 0.04), STEEL, 0.0)
	box(Vector3(0, 0.75, z), Vector3(0.5, 0.5, 0.5), YELLOW, 0.03)
	stripes(Vector3(0, 0.75, z + 0.255), 0.44, 0.2)
	cyl(Vector3(0.3, 2.5, z - 0.1), 0.07, 4.4, TEAL, "y", 8)
	cyl(Vector3(-0.29, 2.5, z - 0.05), 0.045, 4.4, BRASS, "y", 8)
	for y in [1.4, 2.8, 4.0]:
		box(Vector3(0, y, z - 0.08), Vector3(0.78, 0.08, 0.3), DARK, 0.015)
	box(Vector3(0, 3.3, z + 0.27), Vector3(0.16, 0.5, 0.06), G_AMBER, 0.0)
	box(Vector3(0, 4.95, z), Vector3(0.6, 0.2, 0.6), DARK, 0.03)

## The part of a gantry bay that reaches over the belt.
func _gantry() -> void:
	var z := -2.3
	# Cantilever.
	box(Vector3(0, 4.95, -0.7), Vector3(0.36, 0.4, 3.8), GREY, 0.04)
	box(Vector3(0, 4.72, -0.7), Vector3(0.5, 0.08, 3.8), DARK, 0.02)
	box(Vector3(0, 5.18, -0.7), Vector3(0.5, 0.08, 3.8), DARK, 0.02)
	bar(Vector3(0, 3.9, z), Vector3(0, 4.75, -1.3), 0.18, STEEL)
	box(Vector3(0, 4.95, 1.22), Vector3(0.56, 0.56, 0.12), YELLOW, 0.03)
	for i in 6:
		box(Vector3(0, 4.95, -2.2 + i * 0.6), Vector3(0.4, 0.3, 0.08), STEEL, 0.01)
	# Rails running along the line.
	for rz in [-1.1, 0.6]:
		box(Vector3(1.5, 4.6, rz), Vector3(3.0, 0.18, 0.2), STEEL, 0.02)
		box(Vector3(1.5, 4.5, rz), Vector3(3.0, 0.05, 0.3), DARK, 0.01)

## Trolley that rides the rails. Origin between the rails.
func _trolley() -> void:
	box(Vector3(0, 0, -0.25), Vector3(2.6, 0.3, 2.1), DARK, 0.05)
	box(Vector3(0, -0.2, -0.25), Vector3(2.2, 0.16, 1.7), GREY, 0.04)
	box(Vector3(0, -0.32, -0.3), Vector3(1.0, 0.14, 1.0), STEEL, 0.03)
	stripes(Vector3(0, 0, 0.81), 2.2, 0.16)
	for x in [-1.0, 1.0]:
		for z in [-1.1, 0.6]:
			box(Vector3(x * 1.0, 0.25, z), Vector3(0.4, 0.3, 0.4), YELLOW, 0.03)
			cyl(Vector3(x * 1.0, 0.3, z), 0.12, 0.46, CHROME, "z", 10)
		cyl(Vector3(x * 1.0, -0.36, -0.5), 0.24, 0.2, STEEL)
		box(Vector3(x * 0.8, -0.29, 0.4), Vector3(0.4, 0.03, 0.1), G_AMBER, 0.0)
	vents(Vector3(0, -0.29, 0.4), 0.6, 3, Vector3(PI / 2, 0, 0))

## Upper link of a manipulator, 1.4 m along +y.
func _link_a() -> void:
	cyl(Vector3.ZERO, 0.2, 0.36, DARK, "x", 14)
	cyl(Vector3.ZERO, 0.12, 0.42, YELLOW, "x", 10)
	box(Vector3(0, 0.7, 0), Vector3(0.24, 1.2, 0.26), ORANGE, 0.04, Vector3.ZERO, Vector2(0.75, 0.8))
	box(Vector3(0, 0.7, 0.12), Vector3(0.12, 0.8, 0.04), DARK, 0.01)
	box(Vector3(0, 0.7, 0.145), Vector3(0.04, 0.5, 0.02), G_AMBER, 0.0)
	for x in [-1.0, 1.0]:
		cyl(Vector3(x * 0.16, 0.45, -0.06), 0.05, 0.6, STEEL, "y", 8)
		cyl(Vector3(x * 0.16, 0.95, -0.06), 0.025, 0.5, CHROME, "y", 6)
	box(Vector3(0, 0.3, 0), Vector3(0.3, 0.1, 0.32), DARK, 0.02)
	box(Vector3(0, 1.15, 0), Vector3(0.24, 0.08, 0.26), DARK, 0.02)

## Lower link, 1.3 m along +y.
func _link_b() -> void:
	cyl(Vector3.ZERO, 0.16, 0.3, DARK, "x", 14)
	cyl(Vector3.ZERO, 0.09, 0.36, YELLOW, "x", 10)
	box(Vector3(0, 0.62, 0), Vector3(0.17, 1.1, 0.19), GREY, 0.03, Vector3.ZERO, Vector2(0.7, 0.7))
	box(Vector3(0, 0.5, 0), Vector3(0.21, 0.3, 0.23), YELLOW, 0.03)
	bar(Vector3(0.1, 0.1, -0.1), Vector3(0.08, 1.2, -0.08), 0.04, BLACK, true)
	cyl(Vector3(0, 1.25, 0), 0.1, 0.14, DARK)

## Welding torch, tip 0.4 m along +y.
func _torch() -> void:
	cyl(Vector3(0, 0.06, 0), 0.11, 0.12, STEEL)
	lathe(Vector3(0, 0.12, 0), [Vector2(0.08, 0), Vector2(0.08, 0.1), Vector2(0.035, 0.22), Vector2(0.02, 0.28)], BRASS, 10)
	cyl(Vector3(0, 0.16, 0), 0.09, 0.03, G_CYAN)
	for x in [-1.0, 1.0]:
		box(Vector3(x * 0.11, 0.14, 0), Vector3(0.04, 0.2, 0.08), DARK, 0.01)

## Gripper, holding point 0.35 m along +y.
func _grip() -> void:
	cyl(Vector3(0, 0.06, 0), 0.12, 0.12, STEEL)
	box(Vector3(0, 0.15, 0), Vector3(0.36, 0.08, 0.14), YELLOW, 0.02)
	for x in [-1.0, 1.0]:
		box(Vector3(x * 0.16, 0.27, 0), Vector3(0.05, 0.22, 0.1), DARK, 0.012)
		box(Vector3(x * 0.13, 0.37, 0), Vector3(0.08, 0.05, 0.1), STEEL, 0.01)

## The big claw's hub. Origin at the hub; the held head's centre is 0.42 below.
func _claw() -> void:
	lathe(Vector3.ZERO, [Vector2(0.16, -0.2), Vector2(0.3, -0.1), Vector2(0.32, 0.08), Vector2(0.22, 0.2), Vector2(0.12, 0.26)], GREY, 12)
	cyl(Vector3(0, 0.0, 0), 0.335, 0.07, YELLOW, "y", 12)
	cyl(Vector3(0, -0.2, 0), 0.1, 0.05, G_RED, "y", 12)
	cyl(Vector3(0, 0.36, 0), 0.1, 0.24, DARK)
	cyl(Vector3(0, 0.5, 0), 0.14, 0.08, STEEL)
	cyl(Vector3(0, 4.5, 0), 0.06, 8.0, CHROME, "y", 8)
	for i in 3:
		var a := TAU * i / 3.0 + PI / 6.0
		var o := Vector3(cos(a), 0, sin(a))
		cyl(o * 0.1 + Vector3(0, 4.5, 0), 0.018, 8.0, BLACK, "y", 6)
		box(o * 0.3 + Vector3(0, 0.14, 0), Vector3(0.08, 0.06, 0.1), G_RED, 0.0, Vector3(0, -a, 0))
	for i in 4:
		var a := TAU * i / 4.0 + PI / 4.0
		box(Vector3(cos(a), 0, sin(a)) * 0.3 + Vector3(0, -0.1, 0), Vector3(0.14, 0.14, 0.16), DARK, 0.02, Vector3(0, -a, 0))

## One finger of the claw, hanging from its hinge and reaching out along +x.
func _finger() -> void:
	cyl(Vector3.ZERO, 0.06, 0.14, CHROME, "z", 8)
	bar(Vector3(0, 0, 0), Vector3(0.12, -0.2, 0), 0.08, YELLOW, false, 0.09)
	cyl(Vector3(0.12, -0.2, 0), 0.05, 0.12, DARK, "z", 8)
	bar(Vector3(0.12, -0.2, 0), Vector3(0.04, -0.44, 0), 0.07, STEEL, false, 0.08)
	bar(Vector3(0.04, -0.44, 0), Vector3(-0.06, -0.52, 0), 0.05, DARK, false, 0.07)
	box(Vector3(-0.06, -0.5, 0), Vector3(0.05, 0.08, 0.09), BLACK, 0.01)

## Low plinth the head wakes on. Top at 0.5.
func _plinth() -> void:
	lathe(Vector3.ZERO, [Vector2(0.5, 0), Vector2(0.5, 0.08), Vector2(0.42, 0.14), Vector2(0.36, 0.14), Vector2(0.32, 0.42), Vector2(0.38, 0.45), Vector2(0.38, 0.5)], DARK, 8)
	cyl(Vector3(0, 0.28, 0), 0.355, 0.05, YELLOW, "y", 8)
	cyl(Vector3(0, 0.51, 0), 0.2, 0.03, STEEL, "y", 12)
	for i in 8:
		var a := TAU * i / 8.0
		box(Vector3(cos(a) * 0.4, 0.16, sin(a) * 0.4), Vector3(0.06, 0.06, 0.06), CHROME, 0.01)
	for i in 3:
		var a := 2.2 + i * 0.7
		bar(Vector3(cos(a) * 0.4, 0.1, sin(a) * 0.4), Vector3(cos(a + 0.3) * 1.3, 0.03, sin(a + 0.3) * 1.3), 0.06, BLACK, true)

## A rack that dead frames hang from, 3 m wide.
func _rack() -> void:
	for x in [-1.5, 1.5]:
		box(Vector3(x, 1.3, 0), Vector3(0.16, 2.6, 0.16), GREY, 0.02)
		box(Vector3(x, 0.06, 0), Vector3(0.4, 0.12, 0.9), DARK, 0.02)
		bar(Vector3(x, 0.1, 0.4), Vector3(x, 0.8, 0.05), 0.08, STEEL)
		bar(Vector3(x, 0.1, -0.4), Vector3(x, 0.8, -0.05), 0.08, STEEL)
	box(Vector3(0, 2.6, 0), Vector3(3.3, 0.2, 0.22), YELLOW, 0.03)
	stripes(Vector3(0, 2.6, 0.115), 2.8, 0.12)
	box(Vector3(0, 1.0, -0.3), Vector3(3.0, 0.1, 0.1), STEEL, 0.02)
	for x in [-0.95, 0.0, 0.95]:
		cyl(Vector3(x, 2.3, 0), 0.02, 0.45, CHROME, "y", 6)
		box(Vector3(x, 2.08, 0), Vector3(0.5, 0.06, 0.1), DARK, 0.015)

## A parts feeder behind the belt, mouth facing +z.
func _feeder() -> void:
	box(Vector3(0, 0.7, 0), Vector3(1.1, 1.4, 0.8), GREY, 0.05)
	box(Vector3(0, 1.45, 0), Vector3(1.2, 0.12, 0.9), DARK, 0.03)
	box(Vector3(0, 0.95, 0.4), Vector3(0.8, 0.6, 0.04), BLACK, 0.0)
	box(Vector3(0, 1.3, 0.42), Vector3(0.9, 0.08, 0.08), YELLOW, 0.02)
	box(Vector3(0, 0.62, 0.6), Vector3(0.8, 0.06, 0.45), STEEL, 0.015)
	vents(Vector3(0, 0.3, 0.41), 0.6, 4)
	box(Vector3(0.4, 1.62, 0), Vector3(0.3, 0.24, 0.4), DARK, 0.03)
	box(Vector3(0.4, 1.62, 0.205), Vector3(0.22, 0.14, 0.02), SCREEN, 0.0)
	cyl(Vector3(-0.35, 1.6, 0), 0.08, 0.2, G_AMBER, "y", 8)
	bolts(Vector3(0, 1.52, 0.35), Vector2(0.9, 0), 4, "y")

## Charger that drops onto the shoulders to wake the frame. Contacts at y 0.
func _charger() -> void:
	box(Vector3(0, 1.0, 0), Vector3(1.3, 0.4, 0.7), DARK, 0.05)
	box(Vector3(0, 1.0, 0.36), Vector3(1.0, 0.12, 0.03), G_CYAN, 0.0)
	cyl(Vector3(0, 3.5, 0), 0.12, 4.8, CHROME, "y", 10)
	for x in [-1.0, 1.0]:
		box(Vector3(x * 0.5, 0.6, 0), Vector3(0.16, 0.5, 0.2), YELLOW, 0.03)
		for i in 4:
			cyl(Vector3(x * 0.5, 0.42 + i * 0.1, 0), 0.14, 0.05, BRASS, "y", 10)
		lathe(Vector3(x * 0.5, 0.05, 0), [Vector2(0.03, 0), Vector2(0.1, 0.3)], CHROME, 10)

## Post that hangs a manipulator below the trolley. Origin at its foot.
func _hanger() -> void:
	box(Vector3(0, 0.5, 0), Vector3(0.16, 1.0, 0.18), STEEL, 0.02)
	box(Vector3(0, 0.12, 0), Vector3(0.3, 0.24, 0.3), DARK, 0.03)
	box(Vector3(0, 0.6, 0), Vector3(0.22, 0.12, 0.24), YELLOW, 0.02)
	cyl(Vector3(0.13, 0.55, 0), 0.03, 0.8, CHROME, "y", 6)
