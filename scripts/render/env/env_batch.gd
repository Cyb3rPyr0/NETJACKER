extends RefCounted
## Joins everything in a built room that never moves into a few large meshes, one per paint.
## Shadows come from a plainer copy. Anything that moves or changes later needs the meta "keep".

const ROOTS: Array[String] = ["EnvFloor", "EnvEdge", "EnvWalls", "EnvShell", "EnvInterior", "EnvOuter", "EnvLights", "EnvLounge"]
const KIT: Shader = preload("res://scripts/render/test_kit.gdshader")
const SHADERS: Array[Shader] = [
	preload("res://scripts/render/env/env_panel.gdshader"),
	preload("res://scripts/render/env/env_wall_panel.gdshader"),
	preload("res://scripts/render/env/env_theme_panel.gdshader"),
	preload("res://scripts/render/env/env_undercity.gdshader"),
	preload("res://scripts/render/env/env_tiles.gdshader"),
	preload("res://scripts/render/env/env_theme_floor.gdshader"),
	preload("res://scripts/render/env/env_lava.gdshader"),
	KIT,
]
const UNDERCITY: Shader = preload("res://scripts/render/env/env_undercity.gdshader")
const CHUNK := 20.0
## Pieces lower than this cast no shadow worth drawing.
const LOW := 0.35

## Source mesh -> {mesh, local, shade}.
static var _ready_meshes: Dictionary = {}
static var _paints: Dictionary = {}
static var _shade_paint: StandardMaterial3D

static func merge(parent: Node3D) -> void:
	var groups: Dictionary = {}
	var shades := PackedVector3Array()
	var gone: Array[Node] = []
	var shade_list: Array = []
	for child in parent.get_children():
		if str(child.name) in ROOTS:
			_gather(child, (child as Node3D).transform, groups, shade_list, gone)
	if groups.is_empty():
		return
	var out := parent.get_node_or_null("EnvBatch") as Node3D
	if out == null:
		out = Node3D.new()
		out.name = "EnvBatch"
		parent.add_child(out)
	for g: Group in groups.values():
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = g.v
		a[Mesh.ARRAY_NORMAL] = g.n
		a[Mesh.ARRAY_TEX_UV] = g.uv
		if g.kit:
			a[Mesh.ARRAY_TEX_UV2] = g.uv2
		a[Mesh.ARRAY_COLOR] = g.c
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		var drawn := MeshInstance3D.new()
		drawn.mesh = mesh
		drawn.material_override = g.paint
		drawn.layers = g.layers
		drawn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		out.add_child(drawn)
	for part: PackedVector3Array in shade_list:
		shades.append_array(part)
	if not shades.is_empty():
		out.add_child(_caster(_shade_mesh(shades)))
	for node in gone:
		if node is MeshInstance3D and node.get_child_count() > 0:
			(node as MeshInstance3D).mesh = null
		else:
			node.get_parent().remove_child(node)
			node.free()

static func _shade_mesh(v: PackedVector3Array) -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return mesh

static func _caster(mesh: Mesh) -> MeshInstance3D:
	if _shade_paint == null:
		_shade_paint = StandardMaterial3D.new()
		_shade_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_shade_paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	var drawn := MeshInstance3D.new()
	drawn.mesh = mesh
	drawn.material_override = _shade_paint
	drawn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	return drawn

static var _casters: Dictionary = {}

## Lets a lone model cast its shadow from a plainer copy.
static func cheap_shadow(model: Node3D) -> void:
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var one := node as MeshInstance3D
		if one.mesh == null:
			continue
		if not _casters.has(one.mesh):
			var v := PackedVector3Array()
			for s in one.mesh.get_surface_count():
				v.append_array(one.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX])
			var blocks := _blocks(v, one.mesh.get_aabb())
			_casters[one.mesh] = _shade_mesh(blocks) if not blocks.is_empty() else null
		if _casters[one.mesh] != null:
			one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			one.add_child(_caster(_casters[one.mesh]))

static func _gather(node: Node, at: Transform3D, groups: Dictionary, shades: Array, gone: Array[Node]) -> void:
	if node is CollisionObject3D or node.get_script() != null or node.has_meta("keep") or not node is Node3D:
		return
	var here := node as Node3D
	if not here.visible or not here.get_groups().is_empty():
		return
	if here is MultiMeshInstance3D and here.has_meta("places"):
		var many := here as MultiMeshInstance3D
		var paint := _paint(many.material_override)
		var src := _source(many.multimesh.mesh, paint)
		if not src.is_empty():
			for place: Transform3D in here.get_meta("places"):
				_add(src, many.multimesh.mesh, many, at * place, groups, shades)
			gone.append(here)
		return
	if here is MeshInstance3D:
		var one := here as MeshInstance3D
		if one.mesh != null and one.mesh.get_surface_count() > 0 and at.basis.determinant() > 0.0:
			var src := _source(one.mesh, _paint(_paint_of(one, 0)))
			if not src.is_empty() and _all_fit(one):
				_add(src, one.mesh, one, at, groups, shades)
				gone.append(here)
	for child in here.get_children():
		if child is Node3D:
			_gather(child, at * (child as Node3D).transform, groups, shades, gone)

static func _paint_of(node: GeometryInstance3D, i: int) -> Material:
	if node.material_override != null:
		return node.material_override
	return (node as MeshInstance3D).get_active_material(i)

static func _paint(m: Material) -> ShaderMaterial:
	var paint := m as ShaderMaterial
	return paint if paint != null and paint.shader in SHADERS else null

static func _all_fit(node: MeshInstance3D) -> bool:
	for i in node.mesh.get_surface_count():
		if _paint(_paint_of(node, i)) == null:
			return false
	return true

class Group:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var c := PackedColorArray()
	var kit := false
	var paint: Material
	var layers := 1

static func _add(src: Dictionary, mesh: Mesh, node: GeometryInstance3D, at: Transform3D, groups: Dictionary, shades: Array) -> void:
	var box: AABB = at * (src.box as AABB)
	var mid := box.get_center()
	var cell := Vector2i(floori(mid.x / CHUNK), floori(mid.z / CHUNK))
	var turn := Transform3D(at.basis.inverse().transposed(), Vector3.ZERO)
	for i in (src.parts as Array).size():
		var paint := _paint(_paint_of(node, i))
		var key := [paint, cell, node.layers]
		var g: Group = groups.get(key)
		if g == null:
			g = Group.new()
			g.paint = _joined(paint)
			g.layers = node.layers
			g.kit = paint.shader == KIT
			groups[key] = g
		var part: Array = src.parts[i]
		g.v.append_array(at * (part[0] as PackedVector3Array))
		g.n.append_array(turn * (part[1] as PackedVector3Array))
		g.uv.append_array(part[2])
		if g.kit:
			g.uv2.append_array(part[3])
			g.c.append_array(part[4])
		else:
			g.c.append_array(part[3])
	if node.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and box.end.y > LOW:
		shades.append(at * (src.shade as PackedVector3Array))

static func _joined(paint: ShaderMaterial) -> ShaderMaterial:
	if paint.shader != KIT:
		return paint
	if not _paints.has(paint):
		var copy := paint.duplicate() as ShaderMaterial
		copy.set_shader_parameter("joined", true)
		_paints[paint] = copy
	return _paints[paint]

## A copy in one shared layout, so any two can be joined.
static func _source(mesh: Mesh, paint: ShaderMaterial) -> Dictionary:
	if paint == null or not mesh is ArrayMesh or mesh.get_surface_count() == 0:
		return {}
	if _ready_meshes.has(mesh):
		return _ready_meshes[mesh]
	var kit := paint.shader == KIT
	var parts: Array = []
	var every := PackedVector3Array()
	for s in mesh.get_surface_count():
		var a: Array = mesh.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL] if a[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
		var c: PackedColorArray = a[Mesh.ARRAY_COLOR] if a[Mesh.ARRAY_COLOR] != null else PackedColorArray()
		var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV] if a[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
		var uv2: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2] if a[Mesh.ARRAY_TEX_UV2] != null else PackedVector2Array()
		var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		var count := v.size()
		if paint.shader == UNDERCITY:
			for col in c:
				var slot := roundi(col.r * 255.0 / 16.0)
				# Culverts and bridges are drawn in their own space.
				if slot in [12, 13, 15] or (slot == 5 and col.b > 0.5):
					_ready_meshes[mesh] = {}
					return {}
		if n.is_empty():
			n.resize(count)
			n.fill(Vector3.UP)
		if kit:
			uv.resize(count)
			for k in count:
				uv[k] = Vector2(v[k].x + v[k].z, v[k].y)
			if uv2.is_empty():
				uv2.resize(count)
			if c.is_empty():
				c.resize(count)
				c.fill(Color.WHITE)
		else:
			if c.is_empty():
				c.resize(count)
				c.fill(Color.WHITE)
			if uv.is_empty():
				uv.resize(count)
		every.append_array(v)
		if idx.is_empty():
			parts.append([v, n, uv, uv2, c] if kit else [v, n, uv, c])
			continue
		var size := idx.size()
		var fv := PackedVector3Array()
		var fn := PackedVector3Array()
		var fu := PackedVector2Array()
		fv.resize(size)
		fn.resize(size)
		fu.resize(size)
		for k in size:
			var i := idx[k]
			fv[k] = v[i]
			fn[k] = n[i]
			fu[k] = uv[i]
		var fc := PackedColorArray()
		fc.resize(size)
		for k in size:
			fc[k] = c[idx[k]]
		if kit:
			var f2 := PackedVector2Array()
			f2.resize(size)
			for k in size:
				f2[k] = uv2[idx[k]]
			parts.append([fv, fn, fu, f2, fc])
		else:
			parts.append([fv, fn, fu, fc])
	var box := mesh.get_aabb()
	var shade := PackedVector3Array()
	if box.size.y > LOW:
		shade = _wall_slab(box) if _wall_slab_box(box) else _blocks(every, box)
	var src := {"parts": parts, "box": box, "shade": shade}
	if _ready_meshes.size() > 600:
		_ready_meshes.clear()
	_ready_meshes[mesh] = src
	return src

## Wall panels are thin slabs. A column grid on them throws jagged and rectangular shadows on the wall face.
## Door panels carry a deep backing, so their bounds are thicker than the wall itself.
static func _wall_slab_box(box: AABB) -> bool:
	if box.size.y < 2.0:
		return false
	if _door_wall_box(box):
		return true
	var thin := minf(box.size.x, box.size.z)
	var wide := maxf(box.size.x, box.size.z)
	if thin > 0.45:
		return false
	return wide > 0.7 or (box.size.x < 0.45 and box.size.z < 0.45)

static func _door_wall_box(box: AABB) -> bool:
	return box.size.x > 0.7 and box.size.z > 0.45 and box.position.z < -0.2

## One box kept inside the shell, behind the room face, so the wall does not shadow itself.
## Raised trim sticks past that face. A caster that follows the trim throws vertical and horizontal bands.
static func _wall_slab(box: AABB) -> PackedVector3Array:
	var a := box.position
	var b := box.end
	if _door_wall_box(box):
		a.z = -0.08
		b.z = 0.08
	# Shell face sits about 0.08 out. Stay behind it so neighbouring panels do not stripe the face.
	if _door_wall_box(box) or box.size.z <= box.size.x:
		b.z = minf(b.z, a.z + 0.10)
	else:
		b.x = minf(b.x, a.x + 0.10)
	var q: Array[Vector3] = [Vector3(a.x, a.y, a.z), Vector3(b.x, a.y, a.z), Vector3(b.x, a.y, b.z), Vector3(a.x, a.y, b.z),
		Vector3(a.x, b.y, a.z), Vector3(b.x, b.y, a.z), Vector3(b.x, b.y, b.z), Vector3(a.x, b.y, b.z)]
	var out := PackedVector3Array()
	for f in [[4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7], [0, 3, 2, 1]]:
		out.append_array([q[f[0]], q[f[1]], q[f[2]], q[f[0]], q[f[2]], q[f[3]]])
	return out

## A rough stand-in for casting shadows: a grid of columns, each as tall as the model there.
static func _blocks(v: PackedVector3Array, box: AABB) -> PackedVector3Array:
	var out := PackedVector3Array()
	var nx := clampi(ceili(box.size.x / 0.45), 1, 8)
	var nz := clampi(ceili(box.size.z / 0.45), 1, 8)
	if minf(box.size.x, box.size.z) < 0.7:
		# Walls and other slabs: a few spans along their length.
		nx = mini(nx, 4)
		nz = mini(nz, 4)
	var lo: Array[Vector3] = []
	var hi: Array[Vector3] = []
	lo.resize(nx * nz)
	hi.resize(nx * nz)
	lo.fill(Vector3.INF)
	hi.fill(-Vector3.INF)
	var sx := nx / maxf(box.size.x, 0.001)
	var sz := nz / maxf(box.size.z, 0.001)
	for i in range(0, v.size(), 1 if v.size() < 6000 else 2):
		var p := v[i]
		var k := mini(int((p.x - box.position.x) * sx), nx - 1) + mini(int((p.z - box.position.z) * sz), nz - 1) * nx
		lo[k] = lo[k].min(p)
		hi[k] = hi[k].max(p)
	for k in nx * nz:
		var a := lo[k]
		var b := hi[k]
		if a.x > b.x or b.y - a.y < 0.1:
			continue
		# Long faces leave gaps between columns, so each column fills its cell inside the model.
		var cx := k % nx
		var cz := k / nx
		if cx > 0 and lo[k - 1].x <= hi[k - 1].x:
			a.x = box.position.x + cx / sx
		if cx < nx - 1 and lo[k + 1].x <= hi[k + 1].x:
			b.x = box.position.x + (cx + 1) / sx
		if cz > 0 and lo[k - nx].x <= hi[k - nx].x:
			a.z = box.position.z + cz / sz
		if cz < nz - 1 and lo[k + nx].x <= hi[k + nx].x:
			b.z = box.position.z + (cz + 1) / sz
		var inset := (b - a) * Vector3(0.06, 0.03, 0.06) + Vector3(0.02, 0.02, 0.02)
		inset = inset.min((b - a) * 0.25)
		a += Vector3(inset.x, 0.0, inset.z)
		b -= inset
		var q: Array[Vector3] = [Vector3(a.x, a.y, a.z), Vector3(b.x, a.y, a.z), Vector3(b.x, a.y, b.z), Vector3(a.x, a.y, b.z),
			Vector3(a.x, b.y, a.z), Vector3(b.x, b.y, a.z), Vector3(b.x, b.y, b.z), Vector3(a.x, b.y, b.z)]
		for f in [[4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]]:
			out.append_array([q[f[0]], q[f[1]], q[f[2]], q[f[0]], q[f[2]], q[f[3]]])
	return out
