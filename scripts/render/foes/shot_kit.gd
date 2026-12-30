extends RefCounted
## Builds the small solid models that fly through fights. Each is one mesh with its outline baked in.
## Models point along +z. Parts painted with ACCENT take the colour given to `make`.

const SHADER: Shader = preload("res://scripts/render/foes/shot_kit.gdshader")
const ACCENT := Color(1, 1, 1, 0.5)
const DEEP := Color(0.55, 0.55, 0.55, 0.5)
const STEEL := Color("c4ccd4")
const PALE := Color("eef2f4")
const GREY := Color("7c848e")
const DARK := Color("3a404a")
const GOLD := Color("f0b030")

static var _meshes: Dictionary = {}
static var _paints: Dictionary = {}

var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _c := PackedColorArray()
var _uv := PackedVector2Array()
var _line := 0.025
var _at := Transform3D.IDENTITY

static func make(parent: Node, id: String, c: Color, size := 1.0, at := Vector3.ZERO) -> MeshInstance3D:
	if not _meshes.has(id):
		var k = load("res://scripts/render/foes/shot_kit.gd").new()
		k._build(id)
		_meshes[id] = k._commit()
	var key := c.to_html(false)
	if not _paints.has(key):
		var m := ShaderMaterial.new()
		m.shader = SHADER
		m.set_shader_parameter("colour", c)
		_paints[key] = m
	var node := MeshInstance3D.new()
	node.mesh = _meshes[id]
	node.material_override = _paints[key]
	node.scale = Vector3.ONE * size
	node.position = at
	node.layers = 2
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node

func _commit() -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _v
	a[Mesh.ARRAY_NORMAL] = _n
	a[Mesh.ARRAY_COLOR] = _c
	a[Mesh.ARRAY_TEX_UV] = _uv
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m

func _put(p: Vector3, n: Vector3, c: Color, glow: bool) -> void:
	_v.append(_at * p)
	_n.append((_at.basis * n).normalized())
	_c.append(Color(c.r, c.g, c.b, 1.0))
	_uv.append(Vector2(1.0 if c.a < 0.9 else 0.0, 1.0 if glow else 0.0))

## One face, turned to face away from `mid`. `out` pushes each corner out for the outline.
func _tri(a: Vector3, b: Vector3, c: Vector3, mid: Vector3, col: Color, glow: bool, oa: Vector3, ob: Vector3, oc: Vector3, line: bool) -> void:
	var n := (c - a).cross(b - a)
	if n.length_squared() < 1e-12:
		return
	n = n.normalized()
	if n.dot((a + b + c) / 3.0 - mid) < 0.0:
		var t := b; b = c; c = t
		t = ob; ob = oc; oc = t
		n = -n
	_put(a, n, col, glow); _put(b, n, col, glow); _put(c, n, col, glow)
	if line and _line > 0.0:
		for p in [a + oa * _line, c + oc * _line, b + ob * _line]:
			_v.append(_at * p)
			_n.append(Vector3.UP)
			_c.append(Color(0, 0, 0, 0))
			_uv.append(Vector2.ZERO)

func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, mid: Vector3, col: Color, glow: bool, line: bool) -> void:
	var o := [a, b, c, d].map(func(p): return (p - mid).sign() if _boxy else (p - mid).normalized())
	_tri(a, b, c, mid, col, glow, o[0], o[1], o[2], line)
	_tri(a, c, d, mid, col, glow, o[0], o[2], o[3], line)

var _boxy := false

func box(size: Vector3, at: Vector3, col: Color, glow := false, turn := Vector3.ZERO, line := true) -> void:
	var keep := _at
	_at = keep * Transform3D(Basis.from_euler(turn), at)
	_boxy = true
	var h := size * 0.5
	var k := func(x, y, z): return Vector3(x, y, z) * h
	_quad(k.call(-1, 1, -1), k.call(1, 1, -1), k.call(1, 1, 1), k.call(-1, 1, 1), Vector3.ZERO, col, glow, line)
	_quad(k.call(-1, -1, -1), k.call(1, -1, -1), k.call(1, -1, 1), k.call(-1, -1, 1), Vector3.ZERO, col, glow, line)
	_quad(k.call(-1, -1, 1), k.call(1, -1, 1), k.call(1, 1, 1), k.call(-1, 1, 1), Vector3.ZERO, col, glow, line)
	_quad(k.call(-1, -1, -1), k.call(1, -1, -1), k.call(1, 1, -1), k.call(-1, 1, -1), Vector3.ZERO, col, glow, line)
	_quad(k.call(1, -1, -1), k.call(1, 1, -1), k.call(1, 1, 1), k.call(1, -1, 1), Vector3.ZERO, col, glow, line)
	_quad(k.call(-1, -1, -1), k.call(-1, 1, -1), k.call(-1, 1, 1), k.call(-1, -1, 1), Vector3.ZERO, col, glow, line)
	_boxy = false
	_at = keep

## A turned shape along z. `rings` holds (radius, z) pairs from back to front.
func lathe(rings: Array, col: Color, glow := false, sides := 8, at := Vector3.ZERO, turn := Vector3.ZERO, line := true) -> void:
	var keep := _at
	_at = keep * Transform3D(Basis.from_euler(turn), at)
	var z0: float = rings[0].y
	var z1: float = rings[-1].y
	var mid := Vector3(0, 0, (z0 + z1) * 0.5)
	var pts := func(i: int, s: int) -> Vector3:
		var r: Vector2 = rings[i]
		var a := TAU * s / sides + PI / sides
		return Vector3(cos(a) * r.x, sin(a) * r.x, r.y)
	var out := func(i: int, s: int) -> Vector3:
		var a := TAU * s / sides + PI / sides
		var z := -1.0 if i == 0 else (1.0 if i == rings.size() - 1 else 0.0)
		var w := 1.0 if (rings[i] as Vector2).x > 0.001 else 0.0
		return Vector3(cos(a) * w, sin(a) * w, z * (1.0 if w == 0.0 else 0.7))
	for s in sides:
		for i in rings.size() - 1:
			var a: Vector3 = pts.call(i, s); var b: Vector3 = pts.call(i, s + 1)
			var c: Vector3 = pts.call(i + 1, s + 1); var d: Vector3 = pts.call(i + 1, s)
			var axis := Vector3(0, 0, (a.z + c.z) * 0.5)
			if absf(a.z - c.z) < 0.0001:
				axis = mid
			_tri(a, b, c, axis, col, glow, out.call(i, s), out.call(i, s + 1), out.call(i + 1, s + 1), line)
			_tri(a, c, d, axis, col, glow, out.call(i, s), out.call(i + 1, s + 1), out.call(i + 1, s), line)
		var last := rings.size() - 1
		if (rings[0] as Vector2).x > 0.001:
			_tri(Vector3(0, 0, z0), pts.call(0, s), pts.call(0, s + 1), mid, col, glow, Vector3.FORWARD, out.call(0, s), out.call(0, s + 1), line)
		if (rings[last] as Vector2).x > 0.001:
			_tri(Vector3(0, 0, z1), pts.call(last, s), pts.call(last, s + 1), mid, col, glow, Vector3.BACK, out.call(last, s), out.call(last, s + 1), line)
	_at = keep

## A flat disc facing up.
func disc(r: float, h: float, y: float, col: Color, glow := false, sides := 12, line := true) -> void:
	lathe([Vector2(r, -h * 0.5), Vector2(r, h * 0.5)], col, glow, sides, Vector3(0, y, 0), Vector3(-PI / 2, 0, 0), line)

## A flat outline in xz, extruded `h` thick. Points must be convex or fan from the first point.
func slab(shape: Array, h: float, col: Color, glow := false, at := Vector3.ZERO, turn := Vector3.ZERO, line := true) -> void:
	var keep := _at
	_at = keep * Transform3D(Basis.from_euler(turn), at)
	var mid := Vector3.ZERO
	for p: Vector2 in shape:
		mid += Vector3(p.x, 0, p.y)
	mid /= shape.size()
	var n := shape.size()
	var up := Vector3.UP * h * 0.5
	var top := func(i: int) -> Vector3: return Vector3(shape[i % n].x, h * 0.5, shape[i % n].y)
	var out := func(p: Vector3) -> Vector3: return Vector3(p.x - mid.x, 0, p.z - mid.z).normalized() + Vector3.UP * signf(p.y) * 0.7
	for i in n:
		var a: Vector3 = top.call(i); var b: Vector3 = top.call(i + 1)
		var c := b - up * 2.0; var d := a - up * 2.0
		var m1 := mid + up; var m2 := mid - up
		_tri(m1, a, b, mid, col, glow, Vector3.UP, out.call(a), out.call(b), line)
		_tri(m2, d, c, mid, col, glow, Vector3.DOWN, out.call(d), out.call(c), line)
		_tri(a, b, c, mid, col, glow, out.call(a), out.call(b), out.call(c), line)
		_tri(a, c, d, mid, col, glow, out.call(a), out.call(c), out.call(d), line)
	_at = keep

func _build(id: String) -> void:
	match id:
		"needle":
			# A syringe: steel needle, glowing dose, plunger.
			lathe([Vector2(0.035, 0.25), Vector2(0.03, 0.6), Vector2(0.0, 0.78)], PALE, true, 5)
			lathe([Vector2(0.13, 0.18), Vector2(0.06, 0.3)], GREY)
			lathe([Vector2(0.13, -0.3), Vector2(0.13, 0.18)], ACCENT, true)
			for z in [-0.15, 0.0]:
				lathe([Vector2(0.138, z), Vector2(0.138, z + 0.035)], DARK, false, 8, Vector3.ZERO, Vector3.ZERO, false)
			lathe([Vector2(0.15, -0.36), Vector2(0.15, -0.3)], PALE)
			box(Vector3(0.48, 0.06, 0.06), Vector3(0, 0, -0.36), PALE)
			lathe([Vector2(0.04, -0.58), Vector2(0.04, -0.36)], GREY, false, 5)
			lathe([Vector2(0.13, -0.63), Vector2(0.13, -0.58)], DEEP)
		"rivet":
			lathe([Vector2(0.1, 0.2), Vector2(0.07, 0.36), Vector2(0.0, 0.48)], PALE, true, 6)
			lathe([Vector2(0.11, -0.25), Vector2(0.11, 0.2)], ACCENT, true, 6)
			for z in [-0.15, -0.03, 0.09]:
				lathe([Vector2(0.135, z), Vector2(0.135, z + 0.04)], DEEP, false, 6, Vector3.ZERO, Vector3.ZERO, false)
			lathe([Vector2(0.2, -0.36), Vector2(0.2, -0.27), Vector2(0.12, -0.23)], GREY, false, 6)
		"can":
			var up := Vector3(-PI / 2, 0, 0)
			lathe([Vector2(0.12, -0.22), Vector2(0.16, -0.17), Vector2(0.16, 0.15), Vector2(0.12, 0.21)], ACCENT, false, 10, Vector3.ZERO, up)
			lathe([Vector2(0.168, -0.07), Vector2(0.168, 0.05)], PALE, true, 10, Vector3.ZERO, up, false)
			lathe([Vector2(0.17, 0.07), Vector2(0.17, 0.1)], DEEP, false, 10, Vector3.ZERO, up, false)
			disc(0.125, 0.03, 0.215, STEEL, false, 10, false)
			disc(0.125, 0.03, -0.225, STEEL, false, 10, false)
			box(Vector3(0.06, 0.03, 0.1), Vector3(0, 0.235, 0.03), DARK, false, Vector3.ZERO, false)
		"card":
			slab([Vector2(-0.22, -0.3), Vector2(0.22, -0.3), Vector2(0.26, -0.26), Vector2(0.26, 0.26), Vector2(0.22, 0.3), Vector2(-0.22, 0.3), Vector2(-0.26, 0.26), Vector2(-0.26, -0.26)], 0.04, ACCENT, true)
			box(Vector3(0.42, 0.06, 0.5), Vector3.ZERO, PALE, false, Vector3.ZERO, false)
			slab([Vector2(0, 0.19), Vector2(0.13, 0), Vector2(0, -0.19), Vector2(-0.13, 0)], 0.08, ACCENT, true, Vector3.ZERO, Vector3.ZERO, false)
			for s in [-1.0, 1.0]:
				box(Vector3(0.07, 0.08, 0.07), Vector3(0.14 * s, 0, 0.18 * s), DEEP, false, Vector3.ZERO, false)
		"coin":
			disc(0.28, 0.09, 0.0, Color("c8861c"), false, 12)
			disc(0.22, 0.12, 0.0, GOLD, true, 12, false)
			box(Vector3(0.18, 0.15, 0.18), Vector3.ZERO, Color("fff0a0"), true, Vector3(0, PI / 4, 0), false)
		"chip":
			disc(0.28, 0.1, 0.0, ACCENT, false, 12)
			for i in 6:
				var a := i * TAU / 6
				box(Vector3(0.1, 0.12, 0.1), Vector3(sin(a), 0, cos(a)) * 0.23, PALE, false, Vector3(0, a, 0), false)
			disc(0.15, 0.13, 0.0, PALE, true, 10, false)
			disc(0.08, 0.15, 0.0, DEEP, false, 8, false)
		"star":
			for i in 4:
				slab([Vector2(-0.08, 0.06), Vector2(0.14, 0.08), Vector2(0.06, 0.46)], 0.05, STEEL, false, Vector3.ZERO, Vector3(0, i * PI / 2, 0))
				slab([Vector2(0.1, 0.1), Vector2(0.15, 0.09), Vector2(0.065, 0.45)], 0.07, ACCENT, true, Vector3.ZERO, Vector3(0, i * PI / 2, 0), false)
			disc(0.14, 0.1, 0.0, DARK, false, 8)
			disc(0.07, 0.13, 0.0, ACCENT, true, 8, false)
		"arrow":
			lathe([Vector2(0.045, -0.9), Vector2(0.045, 0.7)], Color("4a3a30"), false, 5)
			slab([Vector2(0, 1.25), Vector2(0.24, 0.62), Vector2(0, 0.74), Vector2(-0.24, 0.62)], 0.07, ACCENT, true)
			slab([Vector2(0, 1.15), Vector2(0.07, 0.78), Vector2(-0.07, 0.78)], 0.1, PALE, true, Vector3.ZERO, Vector3.ZERO, false)
			lathe([Vector2(0.07, 0.55), Vector2(0.07, 0.72)], GOLD, false, 6, Vector3.ZERO, Vector3.ZERO, false)
			for i in 3:
				slab([Vector2(0.03, -0.5), Vector2(0.2, -0.72), Vector2(0.2, -0.95), Vector2(0.03, -0.85)], 0.03, ACCENT if i != 1 else PALE, true, Vector3.ZERO, Vector3(0, 0, i * TAU / 3))
		"bit":
			# A data packet: a lit core in a dark cage.
			box(Vector3.ONE * 0.3, Vector3.ZERO, ACCENT, true)
			box(Vector3(0.14, 0.33, 0.14), Vector3.ZERO, PALE, true, Vector3(0, PI / 4, 0), false)
			box(Vector3(0.33, 0.1, 0.1), Vector3.ZERO, PALE, true, Vector3.ZERO, false)
			box(Vector3(0.1, 0.1, 0.33), Vector3.ZERO, PALE, true, Vector3.ZERO, false)
			for x in [-1.0, 1.0]:
				for z in [-1.0, 1.0]:
					box(Vector3(0.1, 0.36, 0.1), Vector3(x, 0, z) * 0.15, DARK, false, Vector3.ZERO, false)
			for i in 3:
				var a := i * TAU / 3
				box(Vector3.ONE * 0.09, Vector3(sin(a) * 0.34, (i - 1) * 0.1, cos(a) * 0.34), ACCENT, true, Vector3(0.6, a, 0))
		"missile":
			lathe([Vector2(0.1, -0.4), Vector2(0.13, -0.3), Vector2(0.13, 0.3)], STEEL)
			lathe([Vector2(0.13, 0.3), Vector2(0.09, 0.48), Vector2(0.0, 0.62)], ACCENT, true)
			lathe([Vector2(0.138, 0.08), Vector2(0.138, 0.18)], ACCENT, true, 8, Vector3.ZERO, Vector3.ZERO, false)
			lathe([Vector2(0.13, -0.48), Vector2(0.09, -0.38)], DARK)
			for i in 4:
				slab([Vector2(0.1, -0.1), Vector2(0.32, -0.32), Vector2(0.32, -0.46), Vector2(0.1, -0.38)], 0.04, DEEP, false, Vector3.ZERO, Vector3(0, 0, i * PI / 2 + PI / 4))
		"case":
			box(Vector3(0.9, 0.56, 0.64), Vector3.ZERO, Color("c8642a"))
			for x in [-0.28, 0.28]:
				box(Vector3(0.1, 0.6, 0.68), Vector3(x, 0, 0), DARK, false, Vector3.ZERO, false)
			box(Vector3(0.94, 0.06, 0.68), Vector3(0, 0.08, 0), DARK, false, Vector3.ZERO, false)
			box(Vector3(0.3, 0.08, 0.1), Vector3(0, 0.33, 0), GREY)
			box(Vector3(0.3, 0.1, 0.7), Vector3(0, -0.1, 0), ACCENT, true, Vector3.ZERO, false)
			for x in [-0.43, 0.43]:
				for z in [-0.3, 0.3]:
					box(Vector3(0.12, 0.6, 0.12), Vector3(x, 0, z), GREY, false, Vector3.ZERO, false)
		"capsule":
			lathe([Vector2(0.14, 0.0), Vector2(0.14, 0.14), Vector2(0.1, 0.24), Vector2(0.0, 0.28)], ACCENT, true)
			lathe([Vector2(0.0, -0.28), Vector2(0.1, -0.24), Vector2(0.14, -0.14), Vector2(0.14, 0.0)], PALE)
		"scalpel":
			# A giant surgical blade, about 4 m long.
			_line = 0.06
			slab([Vector2(-0.1, -2.2), Vector2(0.1, -2.2), Vector2(0.16, -1.9), Vector2(0.16, 0.2), Vector2(-0.16, 0.2), Vector2(-0.16, -1.9)], 0.16, DARK)
			for i in 5:
				box(Vector3(0.36, 0.2, 0.1), Vector3(0, 0, -1.7 + i * 0.32), GREY, false, Vector3.ZERO, false)
			box(Vector3(0.1, 0.22, 1.7), Vector3(0, 0, -1.0), ACCENT, true, Vector3.ZERO, false)
			box(Vector3(0.5, 0.24, 0.22), Vector3(0, 0, 0.25), STEEL)
			slab([Vector2(-0.16, 0.35), Vector2(0.3, 0.35), Vector2(0.62, 0.9), Vector2(0.6, 1.5), Vector2(0.3, 2.1), Vector2(-0.16, 2.6)], 0.08, STEEL)
			slab([Vector2(0.22, 0.5), Vector2(0.34, 0.45), Vector2(0.64, 0.92), Vector2(0.62, 1.5), Vector2(0.32, 2.12), Vector2(-0.14, 2.6), Vector2(0.36, 1.5), Vector2(0.38, 1.0)], 0.11, ACCENT, true, Vector3.ZERO, Vector3.ZERO, false)
			box(Vector3(0.08, 0.12, 0.8), Vector3(0.02, 0, 1.0), DARK, false, Vector3.ZERO, false)
		"saw":
			# A bone saw of radius 1.5 on a drive hub.
			_line = 0.05
			disc(1.2, 0.1, 0.0, STEEL, false, 20)
			for i in 16:
				slab([Vector2(-0.22, 1.1), Vector2(0.26, 1.1), Vector2(0.34, 1.6)], 0.08, ACCENT, true, Vector3.ZERO, Vector3(0, i * TAU / 16, 0))
			disc(0.95, 0.14, 0.0, GREY, false, 20, false)
			for i in 6:
				var a := i * TAU / 6
				box(Vector3(0.16, 0.17, 0.42), Vector3(sin(a), 0, cos(a)) * 0.68, DARK, false, Vector3(0, a + 0.5, 0), false)
			disc(0.4, 0.3, 0.05, PALE, false, 10)
			disc(0.24, 0.36, 0.08, ACCENT, true, 10, false)
			box(Vector3(0.3, 0.4, 0.1), Vector3(0, 0.1, 0), PALE, true, Vector3.ZERO, false)
			box(Vector3(0.1, 0.4, 0.3), Vector3(0, 0.1, 0), PALE, true, Vector3.ZERO, false)
		"paddle":
			# A defibrillator paddle, face down.
			_line = 0.05
			slab([Vector2(-0.6, -0.7), Vector2(0.6, -0.7), Vector2(0.8, -0.5), Vector2(0.8, 0.5), Vector2(0.6, 0.7), Vector2(-0.6, 0.7), Vector2(-0.8, 0.5), Vector2(-0.8, -0.5)], 0.14, STEEL)
			slab([Vector2(-0.5, -0.6), Vector2(0.5, -0.6), Vector2(0.68, -0.42), Vector2(0.68, 0.42), Vector2(0.5, 0.6), Vector2(-0.5, 0.6), Vector2(-0.68, 0.42), Vector2(-0.68, -0.42)], 0.3, PALE, false, Vector3(0, 0.2, 0))
			box(Vector3(1.42, 0.1, 0.9), Vector3(0, 0.18, 0), ACCENT, true, Vector3.ZERO, false)
			box(Vector3(0.34, 0.4, 0.5), Vector3(0, 0.55, 0), DARK)
			box(Vector3(0.36, 0.26, 1.0), Vector3(0, 0.85, 0), DARK)
			box(Vector3(0.2, 0.1, 0.24), Vector3(0, 1.0, 0.25), ACCENT, true, Vector3.ZERO, false)
			for s in [-1.0, 1.0]:
				box(Vector3(0.14, 0.06, 0.8), Vector3(0.45 * s, 0.36, 0), ACCENT, true, Vector3.ZERO, false)
				box(Vector3(0.4, 0.06, 0.1), Vector3(0, 0.36, 0.45 * s), DARK, false, Vector3.ZERO, false)
			box(Vector3(0.42, 0.3, 0.16), Vector3(0, 0.85, -0.4), DEEP)
		"grenade":
			lathe([Vector2(0.14, -0.25), Vector2(0.17, -0.2), Vector2(0.17, 0.08)], Color("6a7a48"))
			lathe([Vector2(0.17, 0.08), Vector2(0.12, 0.22), Vector2(0.0, 0.3)], GOLD)
			lathe([Vector2(0.18, -0.08), Vector2(0.18, 0.0)], ACCENT, true, 8, Vector3.ZERO, Vector3.ZERO, false)
		"harpoon":
			lathe([Vector2(0.04, -0.8), Vector2(0.04, 0.5)], STEEL, false, 6)
			lathe([Vector2(0.06, 0.45), Vector2(0.16, 0.5), Vector2(0.0, 0.95)], ACCENT, true, 6)
			for s in [-1.0, 1.0]:
				slab([Vector2(0.05 * s, 0.6), Vector2(0.3 * s, 0.3), Vector2(0.08 * s, 0.42)], 0.05, PALE)
			lathe([Vector2(0.08, -0.85), Vector2(0.08, -0.7)], GOLD, false, 6)
		"chakram":
			for i in 12:
				var a := i * TAU / 12
				var b := a + TAU / 12
				slab([Vector2(cos(a), sin(a)) * 0.3, Vector2(cos(a), sin(a)) * 0.44, Vector2(cos(b), sin(b)) * 0.44, Vector2(cos(b), sin(b)) * 0.3], 0.05, STEEL, false, Vector3.ZERO, Vector3.ZERO, false)
				slab([Vector2(cos(a), sin(a)) * 0.34, Vector2(cos(a), sin(a)) * 0.39, Vector2(cos(b), sin(b)) * 0.39, Vector2(cos(b), sin(b)) * 0.34], 0.07, ACCENT, true, Vector3.ZERO, Vector3.ZERO, false)
				if i % 2 == 0:
					slab([Vector2(cos(a), sin(a)) * 0.42, Vector2(cos(b), sin(b)) * 0.42, Vector2(cos(b + 0.4), sin(b + 0.4)) * 0.6], 0.04, PALE, true)
			box(Vector3(0.62, 0.07, 0.08), Vector3.ZERO, GOLD)
		"toast":
			slab([Vector2(-0.22, -0.25), Vector2(0.22, -0.25), Vector2(0.22, 0.08), Vector2(0.28, 0.18), Vector2(0.18, 0.3), Vector2(-0.18, 0.3), Vector2(-0.28, 0.18), Vector2(-0.22, 0.08)], 0.1, Color("7a4a20"))
			slab([Vector2(-0.17, -0.2), Vector2(0.17, -0.2), Vector2(0.17, 0.1), Vector2(0.21, 0.18), Vector2(0.14, 0.25), Vector2(-0.14, 0.25), Vector2(-0.21, 0.18), Vector2(-0.17, 0.1)], 0.12, Color("d8a050"), false, Vector3.ZERO, Vector3.ZERO, false)
			box(Vector3(0.12, 0.14, 0.1), Vector3(0.05, 0, 0.05), Color("3a2010"), false, Vector3(0, 0.5, 0), false)
			box(Vector3(0.08, 0.14, 0.08), Vector3(-0.08, 0, -0.1), ACCENT, true, Vector3(0, 0.3, 0), false)
		"snack_can":
			var up := Vector3(-PI / 2, 0, 0)
			lathe([Vector2(0.12, -0.22), Vector2(0.16, -0.17), Vector2(0.16, 0.15), Vector2(0.12, 0.21)], ACCENT, false, 10, Vector3.ZERO, up)
			lathe([Vector2(0.168, -0.1), Vector2(0.168, -0.06)], DEEP, false, 10, Vector3.ZERO, up, false)
			lathe([Vector2(0.168, 0.07), Vector2(0.168, 0.11)], DEEP, false, 10, Vector3.ZERO, up, false)
			for s in [-1.0, 1.0]:
				box(Vector3(0.1, 0.1, 0.04), Vector3(0, 0.005, 0.16 * s), PALE, true, Vector3(0, 0, PI / 4), false)
			disc(0.125, 0.03, 0.215, STEEL, false, 10, false)
			disc(0.125, 0.03, -0.225, STEEL, false, 10, false)
		"ice_pop":
			box(Vector3(0.3, 0.16, 0.34), Vector3(0, 0, 0.02), ACCENT, false)
			lathe([Vector2(0.15, 0.0), Vector2(0.12, 0.1), Vector2(0.0, 0.16)], ACCENT, false, 8, Vector3(0, 0, 0.18))
			for s in [-1.0, 1.0]:
				box(Vector3(0.04, 0.18, 0.26), Vector3(0.07 * s, 0, 0.02), DEEP, false, Vector3.ZERO, false)
			box(Vector3(0.08, 0.05, 0.2), Vector3(0, 0, -0.25), PALE)
		"crisps":
			box(Vector3(0.4, 0.16, 0.44), Vector3.ZERO, ACCENT, false)
			for s in [-1.0, 1.0]:
				box(Vector3(0.44, 0.05, 0.08), Vector3(0, 0, 0.25 * s), DEEP)
			disc(0.11, 0.19, 0.0, DEEP, false, 10, false)
			disc(0.05, 0.2, 0.0, PALE, true, 8, false)
		"bar":
			box(Vector3(0.24, 0.1, 0.56), Vector3.ZERO, DEEP)
			box(Vector3(0.26, 0.12, 0.34), Vector3(0, 0, -0.12), ACCENT, false)
			box(Vector3(0.27, 0.13, 0.04), Vector3(0, 0, -0.1), PALE, true, Vector3.ZERO, false)
			for i in 4:
				box(Vector3(0.09, 0.13, 0.08), Vector3(0.06 * (i % 2 * 2 - 1), 0, 0.11 + 0.11 * (i / 2)), ACCENT, false, Vector3.ZERO, false)
		"gum":
			lathe([Vector2(0.0, -0.2), Vector2(0.14, -0.14), Vector2(0.2, 0.0), Vector2(0.14, 0.14), Vector2(0.0, 0.2)], ACCENT, true, 10)
			box(Vector3(0.1, 0.1, 0.1), Vector3(0.06, 0.15, 0.05), PALE, true, Vector3.ZERO, false)
		"donut":
			for i in 10:
				var a := i * TAU / 10
				var b := a + TAU / 10
				slab([Vector2(cos(a), sin(a)) * 0.1, Vector2(cos(a), sin(a)) * 0.3, Vector2(cos(b), sin(b)) * 0.3, Vector2(cos(b), sin(b)) * 0.1], 0.14, DEEP, false, Vector3.ZERO, Vector3.ZERO, false)
				slab([Vector2(cos(a), sin(a)) * 0.12, Vector2(cos(a), sin(a)) * 0.27, Vector2(cos(b), sin(b)) * 0.27, Vector2(cos(b), sin(b)) * 0.12], 0.18, ACCENT, false, Vector3(0, 0.0, 0), Vector3.ZERO, false)
				if i % 2 == 0:
					box(Vector3(0.08, 0.03, 0.03), Vector3(cos(a), 0, sin(a)) * 0.2 + Vector3(0, 0.11, 0), PALE, true, Vector3(0, a * 2, 0), false)
		"drip":
			# A floating infusion canister.
			_line = 0.04
			var up := Vector3(-PI / 2, 0, 0)
			lathe([Vector2(0.3, -0.5), Vector2(0.3, 0.5)], ACCENT, true, 10, Vector3.ZERO, up)
			lathe([Vector2(0.36, 0.5), Vector2(0.36, 0.64), Vector2(0.2, 0.74)], PALE, false, 10, Vector3.ZERO, up)
			lathe([Vector2(0.08, -0.85), Vector2(0.36, -0.64), Vector2(0.36, -0.5)], PALE, false, 10, Vector3.ZERO, up)
			for i in 3:
				var a := i * TAU / 3
				box(Vector3(0.08, 1.0, 0.08), Vector3(sin(a), 0, cos(a)) * 0.32, DARK, false, Vector3.ZERO, false)
			box(Vector3(0.34, 0.1, 0.64), Vector3(0, 0.05, 0), PALE, true, Vector3.ZERO, false)
			box(Vector3(0.1, 0.34, 0.64), Vector3(0, 0.05, 0), PALE, true, Vector3.ZERO, false)
