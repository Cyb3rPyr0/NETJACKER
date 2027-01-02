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
