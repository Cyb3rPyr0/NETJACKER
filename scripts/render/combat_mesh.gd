extends RefCounted
## Cheap stylised meshes for combat effects. Full effects use a few more sides; reduced effects stay lighter.

const Graphics := preload("res://scripts/autoload/graphics.gd")
const SOLID: Shader = preload("res://scripts/render/combat_mesh.gdshader")
const GLOW: Shader = preload("res://scripts/render/combat_glow.gdshader")

static var _meshes: Dictionary = {}

static func cheap() -> bool:
	return not Graphics.full_effects

static func sphere() -> SphereMesh:
	var key := "sphere%d" % int(cheap())
	if _meshes.has(key):
		return _meshes[key]
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	mesh.radial_segments = 8 if cheap() else 12
	mesh.rings = 4 if cheap() else 7
	_meshes[key] = mesh
	return mesh

static func capsule() -> CapsuleMesh:
	var key := "capsule%d" % int(cheap())
	if _meshes.has(key):
		return _meshes[key]
	var mesh := CapsuleMesh.new()
	mesh.radius = 0.5
	mesh.height = 2.0
	mesh.radial_segments = 8 if cheap() else 14
	mesh.rings = 3 if cheap() else 5
	_meshes[key] = mesh
	return mesh

static func cone() -> CylinderMesh:
	var key := "cone%d" % int(cheap())
	if _meshes.has(key):
		return _meshes[key]
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.02
	mesh.bottom_radius = 0.5
	mesh.height = 1.0
	mesh.radial_segments = 6 if cheap() else 10
	mesh.rings = 1
	_meshes[key] = mesh
	return mesh

static func spark() -> BoxMesh:
	if _meshes.has("spark"):
		return _meshes["spark"]
	var mesh := BoxMesh.new()
	mesh.size = Vector3.ONE
	_meshes["spark"] = mesh
	return mesh

## Thin upright slab, 0.16 thick on X, 1 tall, 1 long on Z.
static func slab() -> BoxMesh:
	if _meshes.has("slab"):
		return _meshes["slab"]
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.16, 1.0, 1.0)
	_meshes["slab"] = mesh
	return mesh

static func torus() -> TorusMesh:
	var key := "torus%d" % int(cheap())
	if _meshes.has(key):
		return _meshes[key]
	var mesh := TorusMesh.new()
	mesh.inner_radius = 0.62 if not cheap() else 0.70
	mesh.outer_radius = 1.0
	mesh.rings = 10 if cheap() else 18
	mesh.ring_segments = 6 if cheap() else 8
	_meshes[key] = mesh
	return mesh

## Thin energy hoop. Outer radius 1, same layout as torus().
static func hoop() -> TorusMesh:
	var key := "hoop%d" % int(cheap())
	if _meshes.has(key):
		return _meshes[key]
	var mesh := TorusMesh.new()
	mesh.inner_radius = 0.84 if not cheap() else 0.80
	mesh.outer_radius = 1.0
	mesh.rings = 12 if cheap() else 22
	mesh.ring_segments = 5 if cheap() else 6
	_meshes[key] = mesh
	return mesh

## Faceted shard along Y, length 1, width about 0.34.
static func shard() -> ArrayMesh:
	var key := "shard%d" % int(cheap())
	if _meshes.has(key):
		return _meshes[key]
	var sides := 5 if cheap() else 6
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tip := Vector3(0.0, 0.5, 0.0)
	var butt := Vector3(0.0, -0.42, 0.0)
	for i in sides:
		var a0 := float(i) / float(sides) * TAU
		var a1 := float(i + 1) / float(sides) * TAU
		var r0 := Vector3(cos(a0), 0.0, sin(a0)) * 0.17
		var r1 := Vector3(cos(a1), 0.0, sin(a1)) * 0.17
		var n0 := (r0 + Vector3.UP * 0.08).normalized()
		var n1 := (r1 + Vector3.UP * 0.08).normalized()
		_tri(st, tip, n0, r0, n0, r1, n1)
		_tri(st, butt, -n0, r1, -n1, r0, -n0)
	var mesh := st.commit()
	_meshes[key] = mesh
	return mesh

## One irregular fire volume: a warped hard hull with flame tongues grown out of it.
static func blast() -> ArrayMesh:
	var key := "blastv4_%d" % int(cheap())
	if _meshes.has(key):
		return _meshes[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_fire_hull(st, Vector3(0.0, 0.08, 0.0), 0.36)
	# Tongues start inside the hull so the blast stays one mass, not loose shards.
	_tongue(st, Vector3(0.12, 0.1, 0.08), Vector3(0.58, 0.28, 0.22), 0.11)
	_tongue(st, Vector3(-0.1, 0.12, 0.06), Vector3(-0.5, 0.34, 0.18), 0.1)
	_tongue(st, Vector3(0.04, 0.16, -0.1), Vector3(0.1, 0.42, -0.52), 0.1)
	_tongue(st, Vector3(-0.06, 0.06, -0.08), Vector3(-0.28, 0.1, -0.55), 0.09)
	_tongue(st, Vector3(0.08, 0.04, 0.1), Vector3(0.34, 0.02, 0.54), 0.09)
	if not cheap():
		_tongue(st, Vector3(0.02, 0.2, 0.02), Vector3(-0.06, 0.62, 0.08), 0.08)
		_tongue(st, Vector3(-0.12, 0.08, 0.1), Vector3(-0.46, 0.16, 0.4), 0.08)
		_tongue(st, Vector3(0.14, 0.06, -0.08), Vector3(0.5, 0.12, -0.34), 0.07)
	var mesh := st.commit()
	_meshes[key] = mesh
	return mesh

## Short muzzle flash: a small hard core and long sharp spikes, readable from above.
static func flash() -> ArrayMesh:
	var key := "flashv2_%d" % int(cheap())
	if _meshes.has(key):
		return _meshes[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_chunk(st, Vector3(0.0, 0.0, 0.0), Vector3(0.16, 0.12, 0.16), 0.4)
	_tongue(st, Vector3(0.0, 0.0, 0.06), Vector3(0.0, 0.02, 0.92), 0.09)
	_tongue(st, Vector3(0.04, 0.02, 0.02), Vector3(0.62, 0.1, 0.28), 0.07)
	_tongue(st, Vector3(-0.04, 0.02, 0.02), Vector3(-0.58, 0.08, 0.26), 0.07)
	_tongue(st, Vector3(0.0, 0.04, 0.0), Vector3(0.04, 0.7, 0.06), 0.06)
	_tongue(st, Vector3(0.02, -0.02, 0.0), Vector3(0.22, -0.08, -0.48), 0.05)
	_tongue(st, Vector3(-0.02, -0.02, 0.0), Vector3(-0.26, -0.06, -0.42), 0.05)
	if not cheap():
		_tongue(st, Vector3(0.03, 0.03, 0.0), Vector3(0.4, 0.38, -0.12), 0.045)
		_tongue(st, Vector3(-0.03, 0.03, 0.0), Vector3(-0.36, 0.34, -0.1), 0.045)
	var mesh := st.commit()
	_meshes[key] = mesh
	return mesh

## Warped faceted hull. Hard faces, uneven outline, never a sphere.
static func _fire_hull(st: SurfaceTool, centre: Vector3, radius: float) -> void:
	var raw: Array[Vector3] = [
		Vector3(0.0, 1.0, 0.0), Vector3(0.0, -0.82, 0.0),
		Vector3(0.94, 0.28, 0.22), Vector3(-0.86, 0.22, 0.3),
		Vector3(0.2, 0.24, 0.96), Vector3(-0.18, 0.18, -0.9),
		Vector3(0.72, -0.18, -0.62), Vector3(-0.7, -0.12, -0.58),
		Vector3(0.66, -0.22, 0.58), Vector3(-0.62, -0.16, 0.64),
		Vector3(0.18, 0.7, -0.42), Vector3(-0.34, 0.66, 0.28),
	]
	var pts: Array[Vector3] = []
	for i in raw.size():
		var wobble := 0.82 + 0.28 * absf(sin(float(i) * 1.9 + 0.4))
		pts.append(centre + raw[i].normalized() * radius * wobble)
	var faces := [
		[0, 2, 4], [0, 4, 3], [0, 3, 5], [0, 5, 2],
		[0, 2, 10], [0, 10, 5], [0, 3, 11], [0, 11, 4],
		[1, 4, 2], [1, 3, 4], [1, 5, 3], [1, 2, 5],
		[1, 8, 4], [1, 2, 6], [1, 6, 7], [1, 7, 3],
		[1, 9, 8], [1, 4, 8], [1, 3, 9], [1, 7, 5],
		[2, 8, 6], [3, 7, 9], [4, 11, 8], [5, 10, 6],
	]
	for face in faces:
		var a: Vector3 = pts[face[0]]
		var b: Vector3 = pts[face[1]]
		var c: Vector3 = pts[face[2]]
		var n := ((a + b + c) / 3.0 - centre).normalized()
		_tri(st, a, n, b, n, c, n)

## Uneven hard chunk. Faceted, never a sphere.
static func _chunk(st: SurfaceTool, centre: Vector3, radii: Vector3, seed: float) -> void:
	var pts: Array[Vector3] = [
		centre + Vector3(0.0, radii.y, 0.0),
		centre + Vector3(0.0, -radii.y * 0.78, 0.0),
		centre + Vector3(radii.x, radii.y * 0.08, radii.z * 0.12),
		centre + Vector3(-radii.x * 0.9, -radii.y * 0.04, radii.z * 0.18),
		centre + Vector3(radii.x * 0.16, radii.y * 0.06, radii.z),
		centre + Vector3(-radii.x * 0.1, radii.y * 0.1, -radii.z * 0.92),
		centre + Vector3(radii.x * 0.62, -radii.y * 0.2, -radii.z * 0.55),
		centre + Vector3(-radii.x * 0.58, radii.y * 0.22, -radii.z * 0.4),
	]
	for i in pts.size():
		var wobble := 1.0 + 0.12 * sin(seed * 2.3 + float(i) * 1.7)
		pts[i] = centre + (pts[i] - centre) * wobble
	var faces := [
		[0, 2, 4], [0, 4, 3], [0, 3, 7], [0, 7, 5], [0, 5, 6], [0, 6, 2],
		[1, 4, 2], [1, 3, 4], [1, 7, 3], [1, 5, 7], [1, 6, 5], [1, 2, 6],
	]
	for face in faces:
		var a: Vector3 = pts[face[0]]
		var b: Vector3 = pts[face[1]]
		var c: Vector3 = pts[face[2]]
		var n := ((a + b + c) / 3.0 - centre).normalized()
		_tri(st, a, n, b, n, c, n)

## A hard spike from root to tip.
static func _tongue(st: SurfaceTool, root: Vector3, tip: Vector3, width: float) -> void:
	var axis := (tip - root).normalized()
	var side := axis.cross(Vector3.UP)
	if side.length() < 0.1:
		side = axis.cross(Vector3.RIGHT)
	side = side.normalized() * width
	var lift := axis.cross(side).normalized() * width * 0.72
	var mid := root.lerp(tip, 0.38)
	var corners: Array[Vector3] = [mid + side, mid + lift, mid - side, mid - lift]
	var base := root - axis * width * 0.4
	for i in 4:
		var a: Vector3 = corners[i]
		var b: Vector3 = corners[(i + 1) % 4]
		var n := (a + b + tip - root * 3.0).normalized()
		_tri(st, tip, n, a, n, b, n)
		var bn := (a + b + base - root * 3.0).normalized()
		_tri(st, base, bn, b, bn, a, bn)

## Curved blade in XZ. Thick spine, open crescent, thin bright edge.
static func blade(span: float) -> ArrayMesh:
	var sweep := clampf(span, 0.4, TAU)
	var key := "bladev6_%d_%d" % [int(cheap()), int(round(sweep * 100.0))]
	if _meshes.has(key):
		return _meshes[key]
	var steps := 10 if cheap() else 18
	var inner := 0.70
	var outer := 0.98
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in steps:
		var a0 := -sweep * 0.5 + sweep * float(i) / float(steps)
		var a1 := -sweep * 0.5 + sweep * float(i + 1) / float(steps)
		var rise0 := 1.0 - absf(float(i) / float(steps) - 0.5) * 0.22
		var rise1 := 1.0 - absf(float(i + 1) / float(steps) - 0.5) * 0.22
		var p0 := _blade_ring(a0, inner, outer, 0.16 * rise0, 0.045)
		var p1 := _blade_ring(a1, inner, outer, 0.16 * rise1, 0.045)
		_tri(st, p0[0], Vector3.UP, p1[0], Vector3.UP, p1[4], Vector3.UP)
		_tri(st, p0[0], Vector3.UP, p1[4], Vector3.UP, p0[4], Vector3.UP)
		_tri(st, p0[4], Vector3.UP, p1[4], Vector3.UP, p1[1], Vector3.UP)
		_tri(st, p0[4], Vector3.UP, p1[1], Vector3.UP, p0[1], Vector3.UP)
		_tri(st, p0[2], Vector3.DOWN, p0[5], Vector3.DOWN, p1[5], Vector3.DOWN)
		_tri(st, p0[2], Vector3.DOWN, p1[5], Vector3.DOWN, p1[2], Vector3.DOWN)
		_tri(st, p0[5], Vector3.DOWN, p0[3], Vector3.DOWN, p1[3], Vector3.DOWN)
		_tri(st, p0[5], Vector3.DOWN, p1[3], Vector3.DOWN, p1[5], Vector3.DOWN)
		var out_n := Vector3(sin(a0), 0.0, cos(a0))
		_tri(st, p0[1], out_n, p1[1], out_n, p1[3], out_n)
		_tri(st, p0[1], out_n, p1[3], out_n, p0[3], out_n)
		var in_n := -out_n
		_tri(st, p0[2], in_n, p1[2], in_n, p1[0], in_n)
		_tri(st, p0[2], in_n, p1[0], in_n, p0[0], in_n)
	# Cap the two ends so the blade reads solid.
	for end in [-sweep * 0.5, sweep * 0.5]:
		var cap := _blade_ring(end, inner, outer, 0.14, 0.045)
		var cap_n := Vector3(cos(end), 0.0, -sin(end)) * (-1.0 if end < 0.0 else 1.0)
		_tri(st, cap[0], cap_n, cap[1], cap_n, cap[3], cap_n)
		_tri(st, cap[0], cap_n, cap[3], cap_n, cap[2], cap_n)
	var mesh := st.commit()
	_meshes[key] = mesh
	return mesh

static func _blade_ring(a: float, inner: float, outer: float, tall: float, edge: float) -> Array[Vector3]:
	var radial := Vector3(sin(a), 0.0, cos(a))
	var mid := lerpf(inner, outer, 0.5)
	return [
		radial * inner + Vector3.UP * tall,
		radial * outer + Vector3.UP * edge,
		radial * inner - Vector3.UP * tall,
		radial * outer - Vector3.UP * edge,
		radial * mid + Vector3.UP * tall * 0.7,
		radial * mid - Vector3.UP * tall * 0.7,
	]

## Shaped bolt along Y, length 2, with a needle nose, diamond body and swept fins.
static func bolt() -> ArrayMesh:
	var key := "boltv4_%d" % int(cheap())
	if _meshes.has(key):
		return _meshes[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nose := Vector3(0.0, 1.0, 0.0)
	var pts_s: Array[Vector3] = []
	var pts_w: Array[Vector3] = []
	var pts_t: Array[Vector3] = []
	for i in 4:
		var a := float(i) * PI * 0.5 + PI * 0.25
		var dir := Vector3(cos(a), 0.0, sin(a))
		pts_s.append(dir * 0.28 + Vector3(0.0, 0.38, 0.0))
		pts_w.append(dir * 0.36 + Vector3(0.0, -0.05, 0.0))
		pts_t.append(dir * 0.16 + Vector3(0.0, -0.7, 0.0))
	var butt := Vector3(0.0, -1.0, 0.0)
	for i in 4:
		var j := (i + 1) % 4
		var n := (pts_s[i] + pts_s[j]).normalized()
		_tri(st, nose, n, pts_s[i], n, pts_s[j], n)
		_tri(st, pts_s[i], n, pts_w[i], n, pts_w[j], n)
		_tri(st, pts_s[i], n, pts_w[j], n, pts_s[j], n)
		_tri(st, pts_w[i], n, pts_t[i], n, pts_t[j], n)
		_tri(st, pts_w[i], n, pts_t[j], n, pts_w[j], n)
		_tri(st, butt, -n, pts_t[j], -n, pts_t[i], -n)
	# Side fins and a top keel so the silhouette reads from the gameplay camera.
	_fin(st, Vector3(0.18, 0.12, 0.0), Vector3(1.05, -0.18, 0.0), Vector3(0.16, -0.82, 0.0), Vector3(0.0, 0.0, 1.0))
	_fin(st, Vector3(-0.18, 0.12, 0.0), Vector3(-1.05, -0.18, 0.0), Vector3(-0.16, -0.82, 0.0), Vector3(0.0, 0.0, 1.0))
	_fin(st, Vector3(0.0, 0.16, 0.14), Vector3(0.0, -0.1, 0.78), Vector3(0.0, -0.78, 0.12), Vector3(1.0, 0.0, 0.0))
	_fin(st, Vector3(0.0, 0.1, -0.12), Vector3(0.0, -0.28, -0.7), Vector3(0.0, -0.74, -0.1), Vector3(1.0, 0.0, 0.0))
	var mesh := st.commit()
	_meshes[key] = mesh
	return mesh

static func _fin(st: SurfaceTool, root: Vector3, tip: Vector3, back: Vector3, n: Vector3) -> void:
	var ridge := (root + tip + back) / 3.0 + n * 0.08
	_tri(st, root, n, tip, n, ridge, n)
	_tri(st, root, n, ridge, n, back, n)
	_tri(st, root, -n, ridge, -n, tip, -n)
	_tri(st, root, -n, back, -n, ridge, -n)

## Tapered energy beam along Z, length 1. Wide at the source, narrow at the tip, with a broken edge.
static func taper() -> ArrayMesh:
	var key := "taperv6_%d" % int(cheap())
	if _meshes.has(key):
		return _meshes[key]
	var sides := 8
	var steps := 6 if cheap() else 10
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s in steps:
		var u0 := float(s) / float(steps)
		var u1 := float(s + 1) / float(steps)
		var z0 := -0.5 + u0
		var z1 := -0.5 + u1
		var rad0 := lerpf(0.52, 0.1, pow(u0, 0.85))
		var rad1 := lerpf(0.52, 0.1, pow(u1, 0.85))
		for i in sides:
			var a0 := float(i) / float(sides) * TAU
			var a1 := float(i + 1) / float(sides) * TAU
			var nick0 := _beam_nick(i, s)
			var nick1 := _beam_nick(i + 1, s)
			var nick2 := _beam_nick(i, s + 1)
			var nick3 := _beam_nick(i + 1, s + 1)
			var n0 := Vector3(cos(a0), sin(a0), 0.0)
			var n1 := Vector3(cos(a1), sin(a1), 0.0)
			var p00 := n0 * rad0 * nick0 + Vector3(0.0, 0.0, z0)
			var p10 := n1 * rad0 * nick1 + Vector3(0.0, 0.0, z0)
			var p01 := n0 * rad1 * nick2 + Vector3(0.0, 0.0, z1)
			var p11 := n1 * rad1 * nick3 + Vector3(0.0, 0.0, z1)
			_tri_uv(st, p00, n0, Vector2(float(i) / float(sides), u0), p10, n1, Vector2(float(i + 1) / float(sides), u0), p11, n1, Vector2(float(i + 1) / float(sides), u1))
			_tri_uv(st, p00, n0, Vector2(float(i) / float(sides), u0), p11, n1, Vector2(float(i + 1) / float(sides), u1), p01, n0, Vector2(float(i) / float(sides), u1))
	var mesh := st.commit()
	_meshes[key] = mesh
	return mesh

static func _beam_nick(side: int, step: int) -> float:
	# Bites on the silhouette edges the gameplay camera can see.
	var edge := side % 8
	if edge == 2 and step % 2 == 0:
		return 0.34
	if edge == 6 and step % 2 == 1:
		return 0.4
	if edge == 0 and step % 3 == 1:
		return 0.62
	if edge == 4 and step % 3 == 2:
		return 0.68
	return 1.0

## Thick faceted energy ring. Outer radius 1, tall walls, hard box section. Not a flat hoop.
static func band() -> ArrayMesh:
	var key := "bandv4_%d" % int(cheap())
	if _meshes.has(key):
		return _meshes[key]
	var around := 16 if cheap() else 28
	var outer := 1.0
	var inner := 0.62
	var tall := 0.34
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in around:
		var a0 := float(i) / float(around) * TAU
		var a1 := float(i + 1) / float(around) * TAU
		var lip0 := 1.0 + 0.045 * sin(float(i) * 1.7)
		var lip1 := 1.0 + 0.045 * sin(float(i + 1) * 1.7)
		var r0 := Vector3(sin(a0), 0.0, cos(a0))
		var r1 := Vector3(sin(a1), 0.0, cos(a1))
		var ot0 := r0 * outer * lip0 + Vector3.UP * tall
		var ot1 := r1 * outer * lip1 + Vector3.UP * tall
		var ob0 := r0 * outer * lip0 - Vector3.UP * tall * 0.72
		var ob1 := r1 * outer * lip1 - Vector3.UP * tall * 0.72
		var it0 := r0 * inner + Vector3.UP * tall * 0.82
		var it1 := r1 * inner + Vector3.UP * tall * 0.82
		var ib0 := r0 * inner - Vector3.UP * tall * 0.55
		var ib1 := r1 * inner - Vector3.UP * tall * 0.55
		_tri(st, it0, Vector3.UP, it1, Vector3.UP, ot1, Vector3.UP)
		_tri(st, it0, Vector3.UP, ot1, Vector3.UP, ot0, Vector3.UP)
		_tri(st, ib0, Vector3.DOWN, ob0, Vector3.DOWN, ob1, Vector3.DOWN)
		_tri(st, ib0, Vector3.DOWN, ob1, Vector3.DOWN, ib1, Vector3.DOWN)
		_tri(st, ob0, r0, ob1, r1, ot1, r1)
		_tri(st, ob0, r0, ot1, r1, ot0, r0)
		_tri(st, ib1, -r1, ib0, -r0, it0, -r0)
		_tri(st, ib1, -r1, it0, -r0, it1, -r1)
	var mesh := st.commit()
	_meshes[key] = mesh
	return mesh

## Partial tube lying in XZ, centred on +Z. `span` is the full sweep in radians.
static func arc(span: float) -> ArrayMesh:
	var sweep := clampf(span, 0.4, TAU)
	var key := "arcv2_%d_%d" % [int(cheap()), int(round(sweep * 100.0))]
	if _meshes.has(key):
		return _meshes[key]
	var around := 6 if cheap() else 12
	var tube := 5 if cheap() else 7
	var major := 0.80
	var thick := 0.13
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in around:
		var a0 := -sweep * 0.5 + sweep * float(i) / float(around)
		var a1 := -sweep * 0.5 + sweep * float(i + 1) / float(around)
		for j in tube:
			var b0 := TAU * float(j) / float(tube)
			var b1 := TAU * float(j + 1) / float(tube)
			var p00 := _arc_point(a0, b0, major, thick)
			var p10 := _arc_point(a1, b0, major, thick)
			var p01 := _arc_point(a0, b1, major, thick)
			var p11 := _arc_point(a1, b1, major, thick)
			var n00 := _arc_normal(a0, b0)
			var n10 := _arc_normal(a1, b0)
			var n01 := _arc_normal(a0, b1)
			var n11 := _arc_normal(a1, b1)
			_tri(st, p00, n00, p10, n10, p11, n11)
			_tri(st, p00, n00, p11, n11, p01, n01)
	for end in [-sweep * 0.5, sweep * 0.5]:
		var radial := Vector3(sin(end), 0.0, cos(end))
		var cap_n := Vector3(cos(end), 0.0, -sin(end)) * (-1.0 if end < 0.0 else 1.0)
		var centre := radial * major
		for j in tube:
			var b0 := TAU * float(j) / float(tube)
			var b1 := TAU * float(j + 1) / float(tube)
			var p0 := _arc_point(end, b0, major, thick)
			var p1 := _arc_point(end, b1, major, thick)
			_tri(st, centre, cap_n, p0, cap_n, p1, cap_n)
	var mesh := st.commit()
	_meshes[key] = mesh
	return mesh

static func _arc_point(a: float, b: float, major: float, thick: float) -> Vector3:
	var radial := Vector3(sin(a), 0.0, cos(a))
	return radial * major + (radial * cos(b) + Vector3.UP * sin(b)) * thick

static func _arc_normal(a: float, b: float) -> Vector3:
	var radial := Vector3(sin(a), 0.0, cos(a))
	return (radial * cos(b) + Vector3.UP * sin(b)).normalized()

## Godot front faces are clockwise, so the geometric normal points inward.
static func _tri(st: SurfaceTool, a: Vector3, na: Vector3, b: Vector3, nb: Vector3, c: Vector3, nc: Vector3) -> void:
	var geom := (b - a).cross(c - a)
	var outward := na + nb + nc
	if geom.dot(outward) > 0.0:
		var swap_p := b
		b = c
		c = swap_p
		var swap_n := nb
		nb = nc
		nc = swap_n
	st.set_normal(na)
	st.set_uv(Vector2.ZERO)
	st.add_vertex(a)
	st.set_normal(nb)
	st.set_uv(Vector2.ZERO)
	st.add_vertex(b)
	st.set_normal(nc)
	st.set_uv(Vector2.ZERO)
	st.add_vertex(c)

static func _tri_uv(st: SurfaceTool, a: Vector3, na: Vector3, ua: Vector2, b: Vector3, nb: Vector3, ub: Vector2, c: Vector3, nc: Vector3, uc: Vector2) -> void:
	var geom := (b - a).cross(c - a)
	var outward := na + nb + nc
	if geom.dot(outward) > 0.0:
		var swap_p := b
		b = c
		c = swap_p
		var swap_n := nb
		nb = nc
		nc = swap_n
		var swap_u := ub
		ub = uc
		uc = swap_u
	st.set_normal(na)
	st.set_uv(ua)
	st.add_vertex(a)
	st.set_normal(nb)
	st.set_uv(ub)
	st.add_vertex(b)
	st.set_normal(nc)
	st.set_uv(uc)
	st.add_vertex(c)

## Upright ring wall of radius 1 and height 1. Gaps cut openings the way the old flat tube did.
static func ring_wall(gaps: float = 0.0) -> ArrayMesh:
	var cuts := maxf(gaps, 0.0)
	var key := "wall%d_%d" % [int(cheap()), int(round(cuts * 10.0))]
	if _meshes.has(key):
		return _meshes[key]
	var steps := 16 if cheap() else 28
	var outer := 1.0
	var inner := 0.78 if not cheap() else 0.84
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in steps:
		var u0 := float(i) / float(steps)
		var u1 := float(i + 1) / float(steps)
		if cuts > 0.0 and fposmod(u0 * cuts, 1.0) < 0.35:
			continue
		var a0 := u0 * TAU
		var a1 := u1 * TAU
		var r0 := Vector3(sin(a0), 0.0, cos(a0))
		var r1 := Vector3(sin(a1), 0.0, cos(a1))
		var ob0 := r0 * outer
		var ob1 := r1 * outer
		var ib0 := r0 * inner
		var ib1 := r1 * inner
		var ot0 := ob0 + Vector3.UP
		var ot1 := ob1 + Vector3.UP
		var it0 := ib0 + Vector3.UP
		var it1 := ib1 + Vector3.UP
		_tri(st, ob0, r0, ob1, r1, ot1, r1)
		_tri(st, ob0, r0, ot1, r1, ot0, r0)
		_tri(st, ib1, -r1, ib0, -r0, it0, -r0)
		_tri(st, ib1, -r1, it0, -r0, it1, -r1)
		_tri(st, it0, Vector3.UP, it1, Vector3.UP, ot1, Vector3.UP)
		_tri(st, it0, Vector3.UP, ot1, Vector3.UP, ot0, Vector3.UP)
		_tri(st, ib1, Vector3.DOWN, ib0, Vector3.DOWN, ob0, Vector3.DOWN)
		_tri(st, ib1, Vector3.DOWN, ob0, Vector3.DOWN, ob1, Vector3.DOWN)
	var mesh := st.commit()
	_meshes[key] = mesh
	return mesh

## Unit rod along local Z, radius 0.5, length 1, centred.
static func rod() -> ArrayMesh:
	var key := "rod%d" % int(cheap())
	if _meshes.has(key):
		return _meshes[key]
	var sides := 6 if cheap() else 10
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in sides:
		var a0 := float(i) / float(sides) * TAU
		var a1 := float(i + 1) / float(sides) * TAU
		var n0 := Vector3(cos(a0), sin(a0), 0.0)
		var n1 := Vector3(cos(a1), sin(a1), 0.0)
		var p00 := n0 * 0.5 + Vector3(0, 0, -0.5)
		var p10 := n1 * 0.5 + Vector3(0, 0, -0.5)
		var p01 := n0 * 0.5 + Vector3(0, 0, 0.5)
		var p11 := n1 * 0.5 + Vector3(0, 0, 0.5)
		# Clockwise from outside, which is Godot's front face.
		for pair in [[p00, n0, Vector2(float(i) / sides, 0.0)], [p11, n1, Vector2(float(i + 1) / sides, 1.0)], [p10, n1, Vector2(float(i + 1) / sides, 0.0)], [p00, n0, Vector2(float(i) / sides, 0.0)], [p01, n0, Vector2(float(i) / sides, 1.0)], [p11, n1, Vector2(float(i + 1) / sides, 1.0)]]:
			st.set_normal(pair[1])
			st.set_uv(pair[2])
			st.add_vertex(pair[0])
	# Caps, wound so they face out and the tube reads solid from the fixed camera.
	var back := Vector3(0, 0, -1)
	var front := Vector3(0, 0, 1)
	for i in sides:
		var a0 := float(i) / float(sides) * TAU
		var a1 := float(i + 1) / float(sides) * TAU
		var n0 := Vector3(cos(a0), sin(a0), 0.0)
		var n1 := Vector3(cos(a1), sin(a1), 0.0)
		var back_cap: Array[Vector3] = [Vector3(0, 0, -0.5), n0 * 0.5 + Vector3(0, 0, -0.5), n1 * 0.5 + Vector3(0, 0, -0.5)]
		var front_cap: Array[Vector3] = [Vector3(0, 0, 0.5), n1 * 0.5 + Vector3(0, 0, 0.5), n0 * 0.5 + Vector3(0, 0, 0.5)]
		for point in back_cap:
			st.set_normal(back)
			st.set_uv(Vector2(0.5, 0.5))
			st.add_vertex(point)
		for point in front_cap:
			st.set_normal(front)
			st.set_uv(Vector2(0.5, 0.5))
			st.add_vertex(point)
	var mesh := st.commit()
	_meshes[key] = mesh
	return mesh

static func solid(body: Color, core: Color = Color(0.95, 1.0, 1.0), gaps := 0.0) -> ShaderMaterial:
	var paint := ShaderMaterial.new()
	paint.shader = SOLID
	paint.set_shader_parameter("body_color", body)
	paint.set_shader_parameter("core_color", core)
	paint.set_shader_parameter("cut", gaps)
	paint.set_shader_parameter("cut_axis", 1.0)
	return paint

## Broken outer shell. Gaps show the core underneath.
static func husk(body: Color, core: Color = Color(0.95, 1.0, 1.0)) -> ShaderMaterial:
	return solid(body, core, 1.0)

static func shell(body: Color, core: Color = Color(0.95, 1.0, 1.0)) -> ShaderMaterial:
	var paint := ShaderMaterial.new()
	paint.shader = GLOW
	paint.set_shader_parameter("body_color", body)
	paint.set_shader_parameter("core_color", core)
	return paint

static func drawn(mesh: Mesh, paint: Material, layer: int = 2) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = paint
	node.layers = layer
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.extra_cull_margin = 2.0
	return node

## Puts a bright core, a broken shell and a few shards on a drawn solid.
static func dress(host: MeshInstance3D, body: Color, core: Color, shards := 3) -> void:
	if host == null:
		return
	var heart := drawn(sphere(), solid(core, Color.WHITE))
	heart.name = "Core"
	heart.scale = Vector3.ONE * 0.46
	host.add_child(heart)
	if cheap():
		return
	var shell := drawn(host.mesh if host.mesh != null else sphere(), husk(body, core))
	shell.name = "Husk"
	shell.scale = Vector3.ONE * 1.18
	host.add_child(shell)
	for i in shards:
		var bit := drawn(shard(), solid(body, core))
		bit.name = "Shard%d" % i
		var yaw := float(i) * TAU / float(maxi(shards, 1)) + 0.4
		bit.rotation = Vector3(0.55, yaw, 0.25)
		bit.position = Vector3(sin(yaw), 0.12, cos(yaw)) * 0.42
		bit.scale = Vector3(0.7, 0.95, 0.7)
		host.add_child(bit)

## Turns a Y-up mesh so its length follows `direction`.
static func along(direction: Vector3) -> Basis:
	var ahead := direction.normalized()
	if ahead.length() < 0.001:
		ahead = Vector3.FORWARD
	var up := Vector3.UP if absf(ahead.dot(Vector3.UP)) < 0.96 else Vector3.RIGHT
	return Basis.looking_at(ahead, up, true) * Basis(Vector3.RIGHT, PI * 0.5)
