extends RefCounted
## Dresses a humanoid skeleton in interchangeable parts. Each fitted part becomes one mesh
## bound rigidly to its bones, so the skeleton's own animation moves it.

const Parts := preload("res://scripts/render/robot/robot_parts.gd")
const Toon := preload("res://scripts/render/test_toon.gd")
const Glow := preload("res://scripts/render/test_player_glow.gd")

const OUTLINE := 0.007
## Halo size and strength per slot.
const HALOS: Dictionary = {"eyes": [0.05, 0.2], "chest": [0.08, 0.16]}
const HALO: Array = [0.05, 0.08]

## Built meshes, shared by every rig: key -> {mesh, ink, halo, skin}.
static var _built: Dictionary = {}

var _skeleton: Skeleton3D
## Mount ("head", "legs.L", ...) -> {id, body, extra}.
var _mounts: Dictionary = {}
var _tint := Vector3.ONE

func _init(skeleton: Skeleton3D, loadout: Dictionary = Parts.FRAME) -> void:
	_skeleton = skeleton
	for slot in Parts.SLOTS:
		fit(slot, str(loadout.get(slot, Parts.FRAME[slot])))

## Fits a part. `side` is "L" or "R" for one side of a pair. An empty id restores the frame part.
func fit(slot: String, id: String, side: String = "") -> bool:
	if id == "":
		id = str(Parts.FRAME.get(slot, ""))
	if not slot in Parts.SLOTS or (id != "" and not Parts.has(slot, id)):
		push_warning("No robot part %s/%s" % [slot, id])
		return false
	var sides: Array = [""]
	if slot in Parts.PAIRED:
		sides = [side] if side != "" else ["L", "R"]
	for s: String in sides:
		var mount: String = slot if s == "" else "%s.%s" % [slot, s]
		if _mounts.has(mount) and _mounts[mount].id == id:
			continue
		_strip(mount)
		_mounts[mount] = {"id": id, "meshes": []}
		if id != "":
			_wear(mount, slot, id, s)
	return true

func fitted(slot: String, side: String = "L") -> String:
	return _mounts.get("%s.%s" % [slot, side] if slot in Parts.PAIRED else slot, {}).get("id", "")

## The solid meshes now worn.
func bodies() -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for mount in _mounts.values():
		if not (mount.meshes as Array).is_empty():
			out.append(mount.meshes[0])
	return out

func set_tint(tint: Vector3) -> void:
	_tint = tint
	for body in bodies():
		for i in body.get_surface_override_material_count():
			(body.get_surface_override_material(i) as ShaderMaterial).set_shader_parameter("tint", tint)

func _strip(mount: String) -> void:
	for mesh: MeshInstance3D in _mounts.get(mount, {}).get("meshes", []):
		_skeleton.remove_child(mesh)
		mesh.queue_free()

func _wear(mount: String, slot: String, id: String, side: String) -> void:
	var key := "%s/%s/%s" % [slot, id, side]
	if not _built.has(key):
		_built[key] = _build(slot, id, side)
	var made: Dictionary = _built[key]
	var holder := Node3D.new()
	var body := MeshInstance3D.new()
	body.mesh = made.mesh
	holder.add_child(body)
	var tones: Dictionary = Parts.TONES.merged(Parts.info(slot, id).get("tones", {}), true)
	for paint in Toon.paint(holder, 1.0, OUTLINE, tones):
		paint.next_pass = null
		paint.set_shader_parameter("tint", _tint)
	Toon.mark(holder)
	holder.remove_child(body)
	holder.free()
	var worn: Array = _mounts[mount].meshes
	_attach(worn, body, made.skin, mount)
	_attach(worn, _layer(made.ink, _ink()), made.skin, mount + "_ink")
	if made.halo != null:
		var h: Array = HALOS.get(slot, HALO)
		_attach(worn, _layer(made.halo, _halo(h[0], h[1])), made.skin, mount + "_glow")

static var _shared: Dictionary = {}

func _ink() -> ShaderMaterial:
	if not _shared.has("ink"):
		var ink := ShaderMaterial.new()
		ink.shader = Toon.OUTLINE
		ink.set_shader_parameter("width", OUTLINE)
		_shared["ink"] = ink
	return _shared["ink"]

func _halo(size: float, strength: float) -> ShaderMaterial:
	var key := "%s %s" % [size, strength]
	if not _shared.has(key):
		_shared[key] = Glow._layers(size, strength)
	return _shared[key]

func _layer(mesh: Mesh, paint: Material) -> MeshInstance3D:
	var layer := MeshInstance3D.new()
	layer.mesh = mesh
	layer.material_override = paint
	layer.layers = Toon.DRAW_LAYER
	layer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return layer

func _attach(worn: Array, mesh: MeshInstance3D, skin: Skin, label: String) -> void:
	mesh.name = label.replace(".", "_")
	mesh.skin = skin
	_skeleton.add_child(mesh)
	mesh.skeleton = NodePath("..")
	worn.append(mesh)

func _build(slot: String, id: String, side: String) -> Dictionary:
	var scene: Node = (load(Parts.path(slot, id)) as PackedScene).instantiate()
	var skin := Skin.new()
	var groups: Dictionary = {}
	var sources: Dictionary = {}
	for node in scene.find_children("*", "MeshInstance3D", true, false):
		var piece := node as MeshInstance3D
		var bone_name := str(piece.name)
		# Import turns the dot in "upper.L" into an underscore.
		if bone_name.ends_with("_L") or bone_name.ends_with("_R"):
			bone_name = bone_name.left(-2) + "." + bone_name.right(1)
		if side != "" and not bone_name.ends_with("." + side):
			continue
		var bone := _skeleton.find_bone(bone_name)
		if bone < 0:
			push_warning("Robot part %s/%s names no bone: %s" % [slot, id, bone_name])
			continue
		var bind := skin.get_bind_count()
		skin.add_named_bind(bone_name, _skeleton.get_bone_global_rest(bone).affine_inverse())
		for i in piece.mesh.get_surface_count():
			var source := piece.mesh.surface_get_material(i)
			var tone := source.resource_name
			sources[tone] = source
			if not groups.has(tone):
				groups[tone] = _empty()
			_add(groups[tone], piece.mesh.surface_get_arrays(i), piece.transform, bind)
	scene.free()
	var mesh := ArrayMesh.new()
	var ink := _empty()
	var halo := _empty()
	for tone in groups:
		var at := mesh.get_surface_count()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _arrays(groups[tone]))
		mesh.surface_set_material(at, sources[tone])
		_join(halo if tone in Toon.LIT else ink, groups[tone])
	return {"mesh": mesh, "skin": skin, "ink": _rounded(ink), "halo": _rounded(halo) if not (halo.v as Array).is_empty() else null}

func _empty() -> Dictionary:
	return {"v": [], "n": [], "b": [], "i": []}

func _add(g: Dictionary, arrays: Array, at: Transform3D, bind: int) -> void:
	var base: int = g.v.size()
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	for k in points.size():
		g.v.append(at * points[k])
		g.n.append((at.basis * normals[k]).normalized())
		g.b.append(bind)
	for k: int in arrays[Mesh.ARRAY_INDEX]:
		g.i.append(base + k)

func _join(g: Dictionary, o: Dictionary) -> void:
	var base: int = g.v.size()
	g.v.append_array(o.v)
	g.n.append_array(o.n)
	g.b.append_array(o.b)
	for k: int in o.i:
		g.i.append(base + k)

func _arrays(g: Dictionary) -> Array:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array(g.v)
	arrays[Mesh.ARRAY_NORMAL] = PackedVector3Array(g.n)
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array(g.i)
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	bones.resize(g.b.size() * 4)
	weights.resize(g.b.size() * 4)
	for k in g.b.size():
		bones[k * 4] = g.b[k]
		weights[k * 4] = 1.0
	arrays[Mesh.ARRAY_BONES] = bones
	arrays[Mesh.ARRAY_WEIGHTS] = weights
	return arrays

## Shared corner normals, so a grown shell stays closed over hard edges.
func _rounded(g: Dictionary) -> ArrayMesh:
	var sums: Dictionary = {}
	var keys: Array[Vector4i] = []
	for k in g.v.size():
		var p := Vector3i(((g.v[k] as Vector3) * 4000.0).round())
		var key := Vector4i(p.x, p.y, p.z, g.b[k])
		keys.append(key)
		sums[key] = (sums.get(key, Vector3.ZERO) as Vector3) + g.n[k]
	for k in keys.size():
		g.n[k] = (sums[keys[k]] as Vector3).normalized()
	var mesh := ArrayMesh.new()
	if not keys.is_empty():
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _arrays(g))
	return mesh
