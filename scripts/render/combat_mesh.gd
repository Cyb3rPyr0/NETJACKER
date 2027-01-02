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

## Thick cutting shard. Pointed tip, uneven body, real thickness on X and Z. Never a flat slab.
static func plate() -> ArrayMesh:
	var key := "platev6_%d" % int(cheap())
	if _meshes.has(key):
		return _meshes[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_chunk(st, Vector3(0.0, -0.04, 0.0), Vector3(0.16, 0.28, 0.18), 0.4)
	_chunk(st, Vector3(0.05, 0.18, 0.03), Vector3(0.11, 0.18, 0.13), 1.3)
	_chunk(st, Vector3(-0.06, -0.26, 0.04), Vector3(0.11, 0.14, 0.12), 2.2)
	_tongue(st, Vector3(0.0, 0.22, 0.0), Vector3(0.03, 0.78, 0.04), 0.12)
	_tongue(st, Vector3(-0.04, 0.10, -0.02), Vector3(-0.16, 0.42, 0.08), 0.07)
	if not cheap():
		_chunk(st, Vector3(0.10, 0.02, -0.08), Vector3(0.08, 0.12, 0.08), 3.1)
	var mesh := st.commit()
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

## Chunky uneven block. Length along Y, with real thickness on X and Z, so a shard keeps a top and a side.
static func chunk() -> ArrayMesh:
	var key := "chunkv2_%d" % int(cheap())
	if _meshes.has(key):
		return _meshes[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_slab_shard(st, Vector3(0.0, 0.0, 0.0), Vector3(0.28, 0.34, 0.26), 0.5)
	_slab_shard(st, Vector3(0.12, 0.18, 0.08), Vector3(0.16, 0.16, 0.15), 1.4)
	_slab_shard(st, Vector3(-0.10, -0.20, -0.06), Vector3(0.15, 0.14, 0.14), 2.2)
	var mesh := st.commit()
	_meshes[key] = mesh
	return mesh

## Irregular fire volume: overlapping blunt masses rising from a dark base. No disc, star, or cube pile.
static func blast() -> ArrayMesh:
	var key := "blastv13_%d" % int(cheap())
	if _meshes.has(key):
		return _meshes[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_lump(st, Vector3(0.02, -0.02, 0.0), Vector3(0.48, 0.26, 0.44), 0.4)
	_lump(st, Vector3(0.22, 0.16, 0.08), Vector3(0.30, 0.26, 0.28), 1.3)
	_lump(st, Vector3(-0.24, 0.18, 0.06), Vector3(0.28, 0.26, 0.26), 2.1)
	_lump(st, Vector3(0.04, 0.14, -0.22), Vector3(0.28, 0.24, 0.26), 0.8)
	_fire_hull(st, Vector3(-0.02, 0.42, 0.02), 0.34)
	_lump(st, Vector3(0.14, 0.52, -0.04), Vector3(0.24, 0.26, 0.22), 3.2)
	_lump(st, Vector3(-0.12, 0.62, 0.06), Vector3(0.22, 0.28, 0.20), 4.1)
	_lump(st, Vector3(0.04, 0.86, -0.02), Vector3(0.18, 0.26, 0.17), 5.0)
	_lump(st, Vector3(-0.06, 1.10, 0.04), Vector3(0.15, 0.22, 0.14), 5.7)
	if not cheap():
		_lump(st, Vector3(0.20, 0.34, 0.20), Vector3(0.16, 0.18, 0.15), 6.2)
		_lump(st, Vector3(-0.22, 0.42, 0.16), Vector3(0.15, 0.18, 0.14), 6.8)
		_lump(st, Vector3(0.10, 0.70, 0.12), Vector3(0.13, 0.16, 0.12), 7.3)
		_lump(st, Vector3(-0.06, 0.94, -0.10), Vector3(0.12, 0.16, 0.11), 7.9)
	var mesh := st.commit()
	_meshes[key] = mesh
	return mesh

## Compact hot core. A small blunt mass, never a star.
static func ember() -> ArrayMesh:
	var key := "emberv4_%d" % int(cheap())
	if _meshes.has(key):
		return _meshes[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_lump(st, Vector3(0.0, 0.02, 0.0), Vector3(0.28, 0.24, 0.26), 0.6)
	_lump(st, Vector3(0.12, 0.10, 0.06), Vector3(0.16, 0.14, 0.15), 1.5)
	_lump(st, Vector3(-0.10, 0.08, -0.08), Vector3(0.14, 0.15, 0.14), 2.3)
	var mesh := st.commit()
	_meshes[key] = mesh
	return mesh

## Short muzzle burst along +Z: overlapping fire lumps, a raised crown, and a short forward jet.
static func flash() -> ArrayMesh:
	var key := "flashv10_%d" % int(cheap())
	if _meshes.has(key):
		return _meshes[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_lump(st, Vector3(0.0, -0.02, 0.02), Vector3(0.28, 0.20, 0.20), 0.5)
	_lump(st, Vector3(0.08, 0.10, 0.22), Vector3(0.20, 0.18, 0.18), 1.2)
	_lump(st, Vector3(-0.06, 0.08, 0.40), Vector3(0.16, 0.16, 0.16), 1.8)
	_lump(st, Vector3(0.03, 0.05, 0.58), Vector3(0.12, 0.12, 0.13), 2.4)
	_lump(st, Vector3(0.00, 0.32, 0.06), Vector3(0.17, 0.20, 0.14), 0.9)
	_lump(st, Vector3(0.20, 0.12, 0.10), Vector3(0.14, 0.13, 0.13), 3.1)
	_lump(st, Vector3(-0.18, 0.09, 0.08), Vector3(0.13, 0.13, 0.12), 3.6)
	_lump(st, Vector3(0.04, -0.10, 0.16), Vector3(0.12, 0.09, 0.11), 4.0)
	if not cheap():
		_lump(st, Vector3(0.08, -0.08, 0.14), Vector3(0.10, 0.08, 0.10), 4.1)
		_lump(st, Vector3(0.10, 0.16, 0.34), Vector3(0.09, 0.10, 0.10), 4.6)
		_lump(st, Vector3(-0.10, 0.14, 0.30), Vector3(0.09, 0.10, 0.09), 5.0)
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

## Denser irregular lump. Small faces, so a blast reads as fire instead of a crystal.
static func _lump(st: SurfaceTool, centre: Vector3, radii: Vector3, seed: float) -> void:
	var pts: Array[Vector3] = []
	pts.append(centre + Vector3(0.0, radii.y, 0.0))
	pts.append(centre + Vector3(0.0, -radii.y * 0.72, 0.0))
	for ring in 2:
		var y := radii.y * (0.36 if ring == 0 else -0.18)
		var reach := 0.74 if ring == 0 else 0.96
		for i in 6:
			var a := float(i) * TAU / 6.0 + seed + float(ring) * 0.42
			var wobble := 0.80 + 0.24 * absf(sin(seed * 1.9 + float(i) * 2.3 + float(ring)))
			pts.append(centre + Vector3(cos(a) * radii.x * reach * wobble, y, sin(a) * radii.z * reach * wobble))
	for i in 6:
		var upper := 2 + i
		var upper_next := 2 + (i + 1) % 6
		var lower := 8 + i
		var lower_next := 8 + (i + 1) % 6
		_face(st, centre, pts[0], pts[upper], pts[upper_next])
		_face(st, centre, pts[upper], pts[lower], pts[lower_next])
		_face(st, centre, pts[upper], pts[lower_next], pts[upper_next])
		_face(st, centre, pts[1], pts[lower_next], pts[lower])

static func _face(st: SurfaceTool, centre: Vector3, a: Vector3, b: Vector3, c: Vector3) -> void:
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

## Curved blade in XZ. Open hollow, tall spine, thin cutting edge. Thickness shows from the gameplay camera.
static func blade(span: float) -> ArrayMesh:
	return _blade_mesh(span, 0.62, 1.0, "bladev9")

## Only the cutting rim, so the bright edge sits on the blade instead of covering it.
static func blade_edge(span: float) -> ArrayMesh:
	return _blade_mesh(span, 0.88, 1.02, "bladeedgev3")

static func _blade_mesh(span: float, inner: float, outer: float, tag: String) -> ArrayMesh:
	var sweep := clampf(span, 0.4, TAU)
	var key := "%s_%d_%d" % [tag, int(cheap()), int(round(sweep * 100.0))]
	if _meshes.has(key):
		return _meshes[key]
	var steps := 10 if cheap() else 18
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in steps:
		var a0 := -sweep * 0.5 + sweep * float(i) / float(steps)
		var a1 := -sweep * 0.5 + sweep * float(i + 1) / float(steps)
		var rise0 := 1.0 - absf(float(i) / float(steps) - 0.5) * 0.28
		var rise1 := 1.0 - absf(float(i + 1) / float(steps) - 0.5) * 0.28
		var p0 := _blade_ring(a0, inner, outer, 0.78 * rise0, 0.07)
		var p1 := _blade_ring(a1, inner, outer, 0.78 * rise1, 0.07)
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
	for end in [-sweep * 0.5, sweep * 0.5]:
		var cap := _blade_ring(end, inner, outer, 0.78, 0.08)
		var cap_n := Vector3(cos(end), 0.0, -sin(end)) * (-1.0 if end < 0.0 else 1.0)
		_tri(st, cap[0], cap_n, cap[1], cap_n, cap[3], cap_n)
		_tri(st, cap[0], cap_n, cap[3], cap_n, cap[2], cap_n)
	var mesh := st.commit()
	_meshes[key] = mesh
	return mesh

static func _blade_ring(a: float, inner: float, outer: float, tall: float, edge: float) -> Array[Vector3]:
	var radial := Vector3(sin(a), 0.0, cos(a))
	var mid := lerpf(inner, outer, 0.46)
	return [
		radial * inner + Vector3.UP * tall,
		radial * outer + Vector3.UP * edge,
		radial * inner - Vector3.UP * tall * 0.72,
		radial * outer - Vector3.UP * edge,
		radial * mid + Vector3.UP * tall * 0.42,
		radial * mid - Vector3.UP * tall * 0.28,
	]

## Faceted slug along Y. Blunt nose, raised keel, thick sides. Never a star or a cube stack.
static func bolt() -> ArrayMesh:
	var key := "boltv18_%d" % int(cheap())
	if _meshes.has(key):
		return _meshes[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_slug(st, -0.62, -0.06, 0.22, 0.20, 0.34, 0.30, 0.3)
	_slug(st, -0.06, 0.40, 0.34, 0.30, 0.24, 0.22, 1.1)
	_slug(st, 0.40, 0.74, 0.24, 0.22, 0.07, 0.06, 1.7)
	_lump(st, Vector3(0.0, 0.06, 0.30), Vector3(0.12, 0.26, 0.12), 2.4)
	_lump(st, Vector3(0.28, 0.02, 0.02), Vector3(0.12, 0.18, 0.12), 3.1)
	_lump(st, Vector3(-0.26, 0.06, -0.02), Vector3(0.12, 0.16, 0.12), 3.8)
	if not cheap():
		_lump(st, Vector3(0.06, 0.46, 0.10), Vector3(0.08, 0.08, 0.08), 4.4)
		_lump(st, Vector3(-0.04, -0.52, 0.04), Vector3(0.10, 0.08, 0.09), 5.0)
	var mesh := st.commit()
	_meshes[key] = mesh
	return mesh

## Uneven prism along Y. Used for bolts so the shot keeps a long axis from the gameplay camera.
## Mildly uneven beam block. Long on Z, thick on X and Y, so the segment keeps a side face.
static func _beam_block(st: SurfaceTool, centre: Vector3, half: Vector3, seed: float) -> void:
	var tilt := 0.03 * sin(seed)
	var pts: Array[Vector3] = [
		centre + Vector3(-half.x, -half.y, -half.z),
		centre + Vector3(half.x * 0.94, -half.y * 0.96, -half.z),
		centre + Vector3(half.x, half.y * 0.9, -half.z * 0.92 + tilt),
		centre + Vector3(-half.x * 0.9, half.y, -half.z),
		centre + Vector3(-half.x * 0.96, -half.y, half.z),
		centre + Vector3(half.x, -half.y * 0.92, half.z * 0.94),
		centre + Vector3(half.x * 0.88, half.y, half.z * 0.9),
		centre + Vector3(-half.x, half.y * 0.94, half.z + tilt),
	]
	var faces := [
		[0, 1, 2, 3], [5, 4, 7, 6], [4, 0, 3, 7], [1, 5, 6, 2], [3, 2, 6, 7], [4, 5, 1, 0],
	]
	for face in faces:
		var a: Vector3 = pts[face[0]]
		var b: Vector3 = pts[face[1]]
		var c: Vector3 = pts[face[2]]
		var d: Vector3 = pts[face[3]]
		var n := (b - a).cross(c - a).normalized()
		if n.dot((a + b + c + d) * 0.25 - centre) < 0.0:
			n = -n
		_tri(st, a, n, b, n, c, n)
		_tri(st, a, n, c, n, d, n)

## Hard plate with thickness on X and length on Y. The broad face is on Z.
static func _slab_shard(st: SurfaceTool, centre: Vector3, half: Vector3, seed: float) -> void:
	var tilt := 0.08 * sin(seed)
	var pts: Array[Vector3] = [
		centre + Vector3(-half.x, -half.y, -half.z),
		centre + Vector3(half.x, -half.y * 0.92, -half.z * 0.86),
		centre + Vector3(half.x * 0.9, half.y, -half.z * 0.7 + tilt),
		centre + Vector3(-half.x * 0.86, half.y * 0.94, -half.z),
		centre + Vector3(-half.x * 0.92, -half.y * 0.88, half.z),
		centre + Vector3(half.x * 0.94, -half.y, half.z * 0.9),
		centre + Vector3(half.x * 0.8, half.y * 0.96, half.z * 0.74),
		centre + Vector3(-half.x, half.y * 0.9, half.z * 0.82 + tilt),
	]
	var faces := [
		[0, 1, 2, 3], [5, 4, 7, 6], [4, 0, 3, 7], [1, 5, 6, 2], [3, 2, 6, 7], [4, 5, 1, 0],
	]
	for face in faces:
		var a: Vector3 = pts[face[0]]
		var b: Vector3 = pts[face[1]]
		var c: Vector3 = pts[face[2]]
		var d: Vector3 = pts[face[3]]
		var n := (b - a).cross(c - a).normalized()
		if n.dot((a + b + c + d) * 0.25 - centre) < 0.0:
			n = -n
		_tri(st, a, n, b, n, c, n)
		_tri(st, a, n, c, n, d, n)

static func _slug(st: SurfaceTool, y0: float, y1: float, rx0: float, rz0: float, rx1: float, rz1: float, seed: float) -> void:
	var sides := 6
	for i in sides:
		var a0 := float(i) / float(sides) * TAU + seed * 0.15
		var a1 := float(i + 1) / float(sides) * TAU + seed * 0.15
		var w0 := 0.88 + 0.16 * absf(sin(seed + float(i) * 1.7))
		var w1 := 0.88 + 0.16 * absf(sin(seed + float(i + 1) * 1.7))
		var p00 := Vector3(cos(a0) * rx0 * w0, y0, sin(a0) * rz0 * w0)
		var p10 := Vector3(cos(a1) * rx0 * w1, y0, sin(a1) * rz0 * w1)
		var p01 := Vector3(cos(a0) * rx1 * w0, y1, sin(a0) * rz1 * w0)
		var p11 := Vector3(cos(a1) * rx1 * w1, y1, sin(a1) * rz1 * w1)
		var n0 := Vector3(cos(a0), 0.0, sin(a0))
		var n1 := Vector3(cos(a1), 0.0, sin(a1))
		_tri(st, p00, n0, p10, n1, p11, n1)
		_tri(st, p00, n0, p11, n1, p01, n0)
	var back := Vector3(0.0, -1.0, 0.0)
	var front := Vector3(0.0, 1.0, 0.0)
	var c0 := Vector3(0.0, y0, 0.0)
	var c1 := Vector3(0.0, y1, 0.0)
	for i in sides:
		var a0 := float(i) / float(sides) * TAU + seed * 0.15
		var a1 := float(i + 1) / float(sides) * TAU + seed * 0.15
		var b0 := Vector3(cos(a0) * rx0, y0, sin(a0) * rz0)
		var b1 := Vector3(cos(a1) * rx0, y0, sin(a1) * rz0)
		var f0 := Vector3(cos(a0) * rx1, y1, sin(a0) * rz1)
		var f1 := Vector3(cos(a1) * rx1, y1, sin(a1) * rz1)
		_tri(st, c0, back, b1, back, b0, back)
		_tri(st, c1, front, f0, front, f1, front)

static func _fin(st: SurfaceTool, root: Vector3, tip: Vector3, back: Vector3, n: Vector3, thick: float = 0.08) -> void:
	var ridge := (root + tip + back) / 3.0 + n * thick
	_tri(st, root, n, tip, n, ridge, n)
	_tri(st, root, n, ridge, n, back, n)
	_tri(st, root, -n, ridge, -n, tip, -n)
	_tri(st, root, -n, back, -n, ridge, -n)

## Tapered energy beam along Z, length 1. Faceted body, bitten edge, and attached shards.
static func taper() -> ArrayMesh:
	var key := "taperv25_%d" % int(cheap())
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
		var step0 := 1.12 if s % 2 == 0 else 0.78
		var step1 := 1.12 if (s + 1) % 2 == 0 else 0.78
		var rad0 := lerpf(0.72, 0.16, pow(u0, 0.82)) * step0
		var rad1 := lerpf(0.72, 0.16, pow(u1, 0.82)) * step1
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
	_beam_cap(st, -0.5, lerpf(0.70, 0.16, 0.0), true)
	_beam_cap(st, 0.5, lerpf(0.70, 0.16, 1.0), false)
	_chunk(st, Vector3(0.62, 0.18, -0.16), Vector3(0.18, 0.14, 0.16), 1.2)
	_chunk(st, Vector3(-0.58, 0.14, 0.04), Vector3(0.17, 0.16, 0.14), 2.4)
	_chunk(st, Vector3(0.42, 0.28, 0.20), Vector3(0.15, 0.13, 0.14), 3.1)
	_tongue(st, Vector3(0.34, 0.10, -0.02), Vector3(0.78, 0.22, 0.06), 0.10)
	_tongue(st, Vector3(-0.30, 0.08, 0.12), Vector3(-0.72, 0.18, 0.18), 0.09)
	if not cheap():
		_chunk(st, Vector3(-0.36, -0.30, -0.04), Vector3(0.14, 0.12, 0.13), 4.0)
		_chunk(st, Vector3(0.26, 0.22, 0.34), Vector3(0.13, 0.12, 0.12), 4.8)
		_tongue(st, Vector3(0.18, -0.12, 0.28), Vector3(0.36, -0.34, 0.40), 0.08)
	var mesh := st.commit()
	_meshes[key] = mesh
	return mesh

static func _beam_nick(side: int, step: int) -> float:
	# Deep bites on the silhouette the gameplay camera can see, so the beam is not a solid stick.
	var edge := side % 8
	if edge == 2 and step % 2 == 0:
		return 0.28
	if edge == 6 and step % 2 == 1:
		return 0.32
	if edge == 0 and step % 3 == 1:
		return 0.52
	if edge == 4 and step % 3 == 2:
		return 0.54
	if edge == 1 and step % 2 == 1:
		return 0.70
	if edge == 5 and step % 3 == 0:
		return 0.74
	return 1.0

static func _beam_cap(st: SurfaceTool, z: float, rad: float, back: bool) -> void:
	var centre := Vector3(0.0, 0.0, z)
	var n := Vector3(0.0, 0.0, -1.0 if back else 1.0)
	for i in 8:
		var a0 := float(i) / 8.0 * TAU
		var a1 := float(i + 1) / 8.0 * TAU
		var p0 := Vector3(cos(a0), sin(a0), 0.0) * rad * _beam_nick(i, 0 if back else 10) + centre
		var p1 := Vector3(cos(a1), sin(a1), 0.0) * rad * _beam_nick(i + 1, 0 if back else 10) + centre
		if back:
			_tri(st, centre, n, p1, n, p0, n)
		else:
			_tri(st, centre, n, p0, n, p1, n)

## Smooth tapered wake along Z, length 1. Used behind a bolt, not as a beam.
static func wake() -> ArrayMesh:
	var key := "wakev1_%d" % int(cheap())
	if _meshes.has(key):
		return _meshes[key]
	var sides := 6
	var steps := 4 if cheap() else 6
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s in steps:
		var u0 := float(s) / float(steps)
		var u1 := float(s + 1) / float(steps)
		var z0 := -0.5 + u0
		var z1 := -0.5 + u1
		var rad0 := lerpf(0.46, 0.06, u0)
		var rad1 := lerpf(0.46, 0.06, u1)
		for i in sides:
			var a0 := float(i) / float(sides) * TAU
			var a1 := float(i + 1) / float(sides) * TAU
			var n0 := Vector3(cos(a0), sin(a0), 0.0)
			var n1 := Vector3(cos(a1), sin(a1), 0.0)
			var p00 := n0 * rad0 + Vector3(0.0, 0.0, z0)
			var p10 := n1 * rad0 + Vector3(0.0, 0.0, z0)
			var p01 := n0 * rad1 + Vector3(0.0, 0.0, z1)
			var p11 := n1 * rad1 + Vector3(0.0, 0.0, z1)
			_tri(st, p00, n0, p10, n1, p11, n1)
			_tri(st, p00, n0, p11, n1, p01, n0)
	var mesh := st.commit()
	_meshes[key] = mesh
	return mesh

static func _beam_rad(u: float) -> float:
	var taper := lerpf(0.62, 0.12, pow(u, 0.82))
	# Deep bites in the radius, so the beam edge is uneven from the gameplay camera.
	var breaks: Array[float] = [1.16, 0.42, 1.22, 0.38, 1.08, 0.46, 1.14, 0.40, 0.96, 0.36, 0.78]
	var slot := clampi(int(floor(u * float(breaks.size()))), 0, breaks.size() - 1)
	return taper * breaks[slot]

## Thin shock tube. Outer radius 1. A narrow wave, not the body of a blast.
static func shock() -> ArrayMesh:
	return _tube_mesh("shockv1", 0.90, 0.08, 14 if cheap() else 22, 5 if cheap() else 6)

## Thick faceted energy tube. Outer radius about 1. The hole stays open, and the wall has height.
static func band() -> ArrayMesh:
	return _tube_mesh("bandv10", 0.72, 0.28, 10 if cheap() else 16, 6 if cheap() else 8)

static func _tube_mesh(tag: String, major: float, thick: float, around: int, tube: int) -> ArrayMesh:
	var key := "%s_%d" % [tag, int(cheap())]
	if _meshes.has(key):
		return _meshes[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in around:
		var a0 := float(i) / float(around) * TAU
		var a1 := float(i + 1) / float(around) * TAU
		var wob0 := 1.0 + 0.08 * sin(float(i) * 1.7)
		var wob1 := 1.0 + 0.08 * sin(float(i + 1) * 1.7)
		for j in tube:
			var b0 := TAU * float(j) / float(tube)
			var b1 := TAU * float(j + 1) / float(tube)
			var p00 := _tube_point(a0, b0, major * wob0, thick)
			var p10 := _tube_point(a1, b0, major * wob1, thick)
			var p01 := _tube_point(a0, b1, major * wob0, thick)
			var p11 := _tube_point(a1, b1, major * wob1, thick)
			var n00 := _tube_normal(a0, b0)
			var n10 := _tube_normal(a1, b0)
			var n01 := _tube_normal(a0, b1)
			var n11 := _tube_normal(a1, b1)
			_tri(st, p00, n00, p10, n10, p11, n11)
			_tri(st, p00, n00, p11, n11, p01, n01)
	var mesh := st.commit()
	_meshes[key] = mesh
	return mesh

static func _tube_point(a: float, b: float, major: float, thick: float) -> Vector3:
	var radial := Vector3(sin(a), 0.0, cos(a))
	return radial * major + (radial * cos(b) + Vector3.UP * sin(b)) * thick

static func _tube_normal(a: float, b: float) -> Vector3:
	var radial := Vector3(sin(a), 0.0, cos(a))
	return (radial * cos(b) + Vector3.UP * sin(b)).normalized()

## Upright curved pulse wall. Outer radius 1, thick rim, tall faceted crown. Not a flat hoop.
static func pulse_wall(span: float) -> ArrayMesh:
	var sweep := clampf(span, 0.35, 1.6)
	var key := "pulsewallv9_%d_%d" % [int(cheap()), int(round(sweep * 100.0))]
	if _meshes.has(key):
		return _meshes[key]
	var steps := 5 if cheap() else 7
	var outer := 1.0
	var inner := 0.52
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in steps:
		var u0 := float(i) / float(steps)
		var u1 := float(i + 1) / float(steps)
		var a0 := -sweep * 0.5 + sweep * u0
		var a1 := -sweep * 0.5 + sweep * u1
		var tooth0 := 0.22 if i % 2 == 0 else -0.08
		var tooth1 := 0.22 if (i + 1) % 2 == 0 else -0.08
		var h0 := 1.38 + 0.28 * sin(u0 * PI) + tooth0
		var h1 := 1.38 + 0.28 * sin(u1 * PI) + tooth1
		var flare0 := 1.0 + 0.06 * sin(float(i) * 1.9)
		var flare1 := 1.0 + 0.06 * sin(float(i + 1) * 1.9)
		var r0 := Vector3(sin(a0), 0.0, cos(a0))
		var r1 := Vector3(sin(a1), 0.0, cos(a1))
		var ob0 := r0 * outer * flare0
		var ob1 := r1 * outer * flare1
		var ib0 := r0 * inner
		var ib1 := r1 * inner
		var ot0 := ob0 + Vector3.UP * h0
		var ot1 := ob1 + Vector3.UP * h1
		var it0 := ib0 + Vector3.UP * h0 * 0.78
		var it1 := ib1 + Vector3.UP * h1 * 0.78
		_tri(st, ob0, r0, ob1, r1, ot1, r1)
		_tri(st, ob0, r0, ot1, r1, ot0, r0)
		_tri(st, ib1, -r1, ib0, -r0, it0, -r0)
		_tri(st, ib1, -r1, it0, -r0, it1, -r1)
		_tri(st, it0, Vector3.UP, it1, Vector3.UP, ot1, Vector3.UP)
		_tri(st, it0, Vector3.UP, ot1, Vector3.UP, ot0, Vector3.UP)
		_tri(st, ib1, Vector3.DOWN, ib0, Vector3.DOWN, ob0, Vector3.DOWN)
		_tri(st, ib1, Vector3.DOWN, ob0, Vector3.DOWN, ob1, Vector3.DOWN)
	for end_u in [0.0, 1.0]:
		var a: float = -sweep * 0.5 + sweep * float(end_u)
		var tooth := 0.22 if int(round(float(end_u) * float(steps))) % 2 == 0 else -0.08
		var h := 1.38 + 0.28 * sin(float(end_u) * PI) + tooth
		var radial := Vector3(sin(a), 0.0, cos(a))
		var cap_n := Vector3(cos(a), 0.0, -sin(a)) * (-1.0 if float(end_u) < 0.5 else 1.0)
		var ob := radial * outer
		var ib := radial * inner
		var ot := ob + Vector3.UP * h
		var it := ib + Vector3.UP * h * 0.78
		_tri(st, ob, cap_n, ib, cap_n, it, cap_n)
		_tri(st, ob, cap_n, it, cap_n, ot, cap_n)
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
	paint.set_shader_parameter("heat", 0.0)
	return paint

## Hard fire paint. Height shifts the lump from dark ember to a hot crown.
static func flame(body: Color, core: Color) -> ShaderMaterial:
	var paint := solid(body, core)
	paint.set_shader_parameter("heat", 1.0)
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
