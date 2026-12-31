extends RefCounted
## A vertical roulette face: red and black pockets, one green zero, brass rim and hub.

const SLOTS := {"white": 0, "black": 4, "red": 6, "green": 7, "brass": 22}
## European wheel, green zero first, then the pockets clockwise.
const ORDER: Array[int] = [0, 32, 15, 19, 4, 21, 2, 25, 17, 34, 6, 27, 13, 36, 11, 30, 8, 23, 10, 5, 24, 16, 33, 1, 20, 14, 31, 9, 22, 18, 29, 7, 28, 12, 35, 3, 26]
const REDS: Array[int] = [1, 3, 5, 7, 9, 12, 14, 16, 18, 19, 21, 23, 25, 27, 30, 32, 34, 36]
const COUNT := 37
const OUTER := 0.84
const INNER := 0.46
const HUB := 0.16


static func mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var step := TAU / float(COUNT)
	_ring(st, OUTER, OUTER + 0.05, -0.02, 0.08, SLOTS.brass, 48)
	_ring(st, INNER - 0.04, INNER, 0.0, 0.05, SLOTS.brass, 40)
	_disc(st, HUB, 0.06, SLOTS.brass, 20)
	_disc(st, 0.07, 0.09, SLOTS.black, 16)
	for i in COUNT:
		var mid := float(i) * step
		var slot: int = SLOTS.green if ORDER[i] == 0 else (SLOTS.red if ORDER[i] in REDS else SLOTS.black)
		_wedge(st, mid - step * 0.5, mid + step * 0.5, INNER, OUTER, 0.04, slot)
		_fret(st, mid + step * 0.5, INNER, OUTER)
	return st.commit()


static func _tone(st: SurfaceTool, slot: int) -> void:
	st.set_uv2(Vector2(float(slot), 0.15))


static func _at(radius: float, ang: float, z: float) -> Vector3:
	return Vector3(sin(ang) * radius, cos(ang) * radius, z)


static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, n: Vector3, slot: int) -> void:
	_tone(st, slot)
	st.set_normal(n)
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)


static func _wedge(st: SurfaceTool, a0: float, a1: float, inner: float, outer: float, z: float, slot: int) -> void:
	var i0 := _at(inner, a0, z)
	var i1 := _at(inner, a1, z)
	var o0 := _at(outer, a0, z)
	var o1 := _at(outer, a1, z)
	_tri(st, i0, o0, o1, Vector3.BACK, slot)
	_tri(st, i0, o1, i1, Vector3.BACK, slot)


static func _fret(st: SurfaceTool, ang: float, inner: float, outer: float) -> void:
	var side := Vector3(cos(ang), -sin(ang), 0.0) * 0.008
	var a := _at(inner, ang, 0.055)
	var b := _at(outer, ang, 0.055)
	_tri(st, a - side, b - side, b + side, Vector3.BACK, SLOTS.brass)
	_tri(st, a - side, b + side, a + side, Vector3.BACK, SLOTS.brass)


static func _ring(st: SurfaceTool, inner: float, outer: float, z0: float, z1: float, slot: int, steps: int) -> void:
	for i in steps:
		var a0 := TAU * float(i) / float(steps)
		var a1 := TAU * float(i + 1) / float(steps)
		_wedge(st, a0, a1, inner, outer, z1, slot)
		var n := Vector3(sin((a0 + a1) * 0.5), cos((a0 + a1) * 0.5), 0.0)
		_tri(st, _at(outer, a0, z0), _at(outer, a1, z0), _at(outer, a1, z1), n, slot)
		_tri(st, _at(outer, a0, z0), _at(outer, a1, z1), _at(outer, a0, z1), n, slot)


static func _disc(st: SurfaceTool, radius: float, z: float, slot: int, steps: int) -> void:
	for i in steps:
		var a0 := TAU * float(i) / float(steps)
		var a1 := TAU * float(i + 1) / float(steps)
		_tri(st, Vector3(0, 0, z), _at(radius, a0, z), _at(radius, a1, z), Vector3.BACK, slot)


