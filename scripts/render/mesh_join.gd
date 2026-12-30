extends RefCounted
## Joins a model's surfaces into one, so each part costs one draw. Results are remembered per mesh.
## COLOR.r carries a number per old surface. COLOR.g at zero marks faces with no ink line.

static var _made: Dictionary = {}

## `tag` gives [number 0..15 for COLOR.r, inked, fixed UV.x or -1] for each surface.
## `thin` drops detail smaller than that many metres.
static func join(mesh: Mesh, key: String, tag: Callable, thin: float = 0.0) -> Mesh:
	var id := [mesh, key]
	if _made.has(id):
		return _made[id]
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var col := PackedColorArray()
	var idx := PackedInt32Array()
	for s in mesh.get_surface_count():
		var a: Array = mesh.surface_get_arrays(s)
		var sv: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var count := sv.size()
		var si: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(count))
		if thin > 0.0 and si.size() > 300 and a[Mesh.ARRAY_INDEX] != null:
			si = _thinned(a, si, thin)
		var mat := mesh.surface_get_material(s)
		var t: Array = tag.call(mat.resource_name if mat != null else "", s)
		var base := v.size()
		v.append_array(sv)
		n.append_array(a[Mesh.ARRAY_NORMAL])
		var fixed: float = t[2]
		if fixed < 0.0 and a[Mesh.ARRAY_TEX_UV] != null:
			uv.append_array(a[Mesh.ARRAY_TEX_UV])
		else:
			var su := PackedVector2Array()
			su.resize(count)
			su.fill(Vector2(maxf(fixed, 0.0), 0.0))
			uv.append_array(su)
		if a[Mesh.ARRAY_TEX_UV2] != null:
			uv2.append_array(a[Mesh.ARRAY_TEX_UV2])
		else:
			uv2.resize(base + count)
		var sc := PackedColorArray()
		sc.resize(count)
		sc.fill(Color(float(t[0]) / 16.0, 1.0 if t[1] else 0.0, 1.0))
		col.append_array(sc)
		if base == 0:
			idx.append_array(si)
		else:
			var at := idx.size()
			idx.resize(at + si.size())
			for k in si.size():
				idx[at + k] = si[k] + base
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = v
	out[Mesh.ARRAY_NORMAL] = n
	out[Mesh.ARRAY_TEX_UV] = uv
	out[Mesh.ARRAY_TEX_UV2] = uv2
	out[Mesh.ARRAY_COLOR] = col
	out[Mesh.ARRAY_INDEX] = idx
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out)
	_made[id] = made
	return made

static func _thinned(a: Array, si: PackedInt32Array, thin: float) -> PackedInt32Array:
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a)
	im.generate_lods(25.0, 60.0, [])
	var best := si
	for l in im.get_surface_lod_count(0):
		if im.get_surface_lod_size(0, l) <= thin:
			best = im.get_surface_lod_indices(0, l)
	return best

## Kit and enemy models: glowing faces join the solid ones and get no ink line.
## Returns the name of the paint the whole mesh now takes.
static func kit(node: MeshInstance3D) -> String:
	var mesh := node.mesh
	var first: String = mesh.surface_get_material(0).resource_name
	if mesh.get_surface_count() < 2:
		return first
	for s in mesh.get_surface_count():
		if not mesh.surface_get_material(s).resource_name in ["kit", "kitglow"]:
			return ""
	node.mesh = join(mesh, "kit", func(name: String, _s: int) -> Array: return [0, name != "kitglow", -1.0])
	return "kit"

static var _held: Dictionary = {}

## Loads a model and keeps it, so its joined meshes are made only once.
static func scene(path: String) -> PackedScene:
	if not _held.has(path):
		_held[path] = load(path)
	return _held[path]
