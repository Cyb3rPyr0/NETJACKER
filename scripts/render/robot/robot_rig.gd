extends RefCounted
## Dresses a humanoid skeleton in interchangeable parts. Each fitted part becomes one mesh
## bound rigidly to its bones, so the skeleton's own animation moves it.

const Parts := preload("res://scripts/render/robot/robot_parts.gd")
const Toon := preload("res://scripts/render/test_toon.gd")
const Glow := preload("res://scripts/render/test_player_glow.gd")
const Spider := preload("res://scripts/render/robot/spider_legs.gd")

const OUTLINE := 0.007
## Halo size and strength per slot.
const HALOS: Dictionary = {"eyes": [0.05, 0.2], "chest": [0.08, 0.16]}
const SHELLS := 5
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
	if id == Spider.ID:
		Spider.add_bones(_skeleton)
		side = ""
	if slot in Parts.PAIRED:
		sides = [side] if side != "" else ["L", "R"]
	for s: String in sides:
		var mount: String = slot if s == "" else "%s.%s" % [slot, s]
		if _mounts.has(mount) and _mounts[mount].id == id:
			continue
		_strip(mount)
		_mounts[mount] = {"id": id, "meshes": [], "slot": slot, "key": "%s/%s/%s" % [slot, id, s]}
		if id != "":
			_wear(mount, slot, id, s)
	# Spider legs leave nowhere for feet. They come back with other legs.
	var hidden := fitted("legs") == Spider.ID
	for s in ["L", "R"]:
		for mesh: MeshInstance3D in _mounts.get("feet." + s, {}).get("meshes", []):
			mesh.visible = not hidden
	# A cabinet body replaces the chassis too.
	for mesh: MeshInstance3D in _mounts.get("core", {}).get("meshes", []):
		mesh.visible = fitted("chest") != "vending_machine"
	return true

func fitted(slot: String, side: String = "L") -> String:
	return _mounts.get("%s.%s" % [slot, side] if slot in Parts.PAIRED else slot, {}).get("id", "")

## Hides every fitted part, for the assembly line. Reveal one slot at a time.
func bare() -> void:
	for mount: Dictionary in _mounts.values():
		for mesh: MeshInstance3D in mount.meshes:
			mesh.visible = false

## Shows one slot that `bare` hid. A pair shows both sides.
func reveal(slot: String) -> void:
	var sides: Array = ["L", "R"] if slot in Parts.PAIRED else [""]
	for side: String in sides:
		var mount: String = slot if side == "" else "%s.%s" % [slot, side]
		for mesh: MeshInstance3D in _mounts.get(mount, {}).get("meshes", []):
			mesh.visible = true
	if slot == "feet" or slot == "legs":
		var hidden := fitted("legs") == Spider.ID
		for s in ["L", "R"]:
			for mesh: MeshInstance3D in _mounts.get("feet." + s, {}).get("meshes", []):
				mesh.visible = not hidden
	if slot == "core" or slot == "chest":
		for mesh: MeshInstance3D in _mounts.get("core", {}).get("meshes", []):
			mesh.visible = fitted("chest") != "vending_machine"

## The solid meshes now worn.
func bodies() -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for mount in _mounts.values():
		if not (mount.meshes as Array).is_empty() and (mount.meshes[0] as MeshInstance3D).visible:
			out.append(mount.meshes[0])
	return out

func set_tint(tint: Vector3) -> void:
	_tint = tint
	for mount in _mounts.values():
		if (mount.meshes as Array).is_empty():
			continue
		var body: MeshInstance3D = mount.meshes[0]
		for i in body.get_surface_override_material_count():
			(body.get_surface_override_material(i) as ShaderMaterial).set_shader_parameter("tint", tint)

## Takes up the colours the player chose.
func repaint() -> void:
	for mount: Dictionary in _mounts.values():
		var worn: Array = mount.meshes
		if worn.is_empty():
			continue
		var tones: Dictionary = Parts.tones(mount.slot, mount.id)
		Toon.fill((worn[0] as MeshInstance3D).get_surface_override_material(0), _built[mount.key].keys, 1.0, tones)
		if worn.size() > 2:
			(worn[2] as MeshInstance3D).material_override = _halo(str(tones.cyan[0]))

func _strip(mount: String) -> void:
	for mesh: MeshInstance3D in _mounts.get(mount, {}).get("meshes", []):
		_skeleton.remove_child(mesh)
		mesh.queue_free()

func _wear(mount: String, slot: String, id: String, side: String) -> void:
	var key := "%s/%s/%s" % [slot, id, side]
	if not _built.has(key):
		_built[key] = _build(slot, id, side)
	var made: Dictionary = _built[key]
	var body := MeshInstance3D.new()
	body.mesh = made.mesh
	body.layers = Toon.DRAW_LAYER
	var tones: Dictionary = Parts.tones(slot, id)
	var paint := Toon.many(made.keys, 1.0, 0.0, tones)
	paint.set_shader_parameter("tint", _tint)
	body.set_surface_override_material(0, paint)
	Toon.mark(body)
	var worn: Array = _mounts[mount].meshes
	_attach(worn, body, made.skin, mount)
	_attach(worn, _layer(made.ink, _ink()), made.skin, mount + "_ink")
	if made.halo != null:
		_attach(worn, _layer(made.halo, _halo(str(tones.cyan[0]))), made.skin, mount + "_glow")

static var _shared: Dictionary = {}

func _ink() -> ShaderMaterial:
	if not _shared.has("ink"):
		var ink := ShaderMaterial.new()
		ink.shader = Toon.OUTLINE
		ink.set_shader_parameter("width", OUTLINE)
		_shared["ink"] = ink
	return _shared["ink"]

func _halo(colour: String) -> ShaderMaterial:
	var key := "halo" + colour
	if not _shared.has(key):
		if _shared.size() > 40:
			_shared.clear()
		var paint := ShaderMaterial.new()
		paint.shader = Glow.SHADER
		paint.set_shader_parameter("baked", true)
		paint.set_shader_parameter("glow_color", Color(colour))
		_shared[key] = paint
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
	if label.begins_with("legs") and _mounts.get(label.get_slice("_", 0), {}).get("id", "") == Spider.ID:
		mesh.extra_cull_margin = 2.0
	_skeleton.add_child(mesh)
	mesh.skeleton = NodePath("..")
	worn.append(mesh)

func _build(slot: String, id: String, side: String) -> Dictionary:
	var scene: Node = (load(Parts.path(slot, id)) as PackedScene).instantiate()
	var skin := Skin.new()
	var groups: Dictionary = {}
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
			if not groups.has(tone):
				groups[tone] = _empty()
			_add(groups[tone], piece.mesh.surface_get_arrays(i), piece.transform, bind)
	scene.free()
	var mesh := ArrayMesh.new()
	var ink := _empty()
	var halo := _empty()
	var whole := _empty()
	var keys: Array[String] = []
	var picks := PackedVector2Array()
	for tone in groups:
		var g: Dictionary = groups[tone]
		var pick := PackedVector2Array()
		pick.resize(g.v.size())
		pick.fill(Vector2(mini(keys.size(), Toon.SLOTS - 1) + 0.25, 0.0))
		picks.append_array(pick)
		if keys.size() < Toon.SLOTS:
			keys.append(tone)
		_join(whole, g)
		_join(halo if tone in Toon.LIT else ink, g)
	var arrays := _arrays(whole)
	arrays[Mesh.ARRAY_TEX_UV] = picks
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return {"mesh": mesh, "keys": keys, "skin": skin, "ink": _rounded(ink), "halo": _shells(halo, HALOS.get(slot, HALO)) if not (halo.v as Array).is_empty() else null}

## Every shell of the halo in one mesh. UV holds each shell's growth and strength.
func _shells(g: Dictionary, look: Array) -> ArrayMesh:
	_round(g)
	var all := _empty()
	var uv := PackedVector2Array()
	for i in SHELLS:
		var share := (i + 0.75) / SHELLS
		var one := PackedVector2Array()
		one.resize(g.v.size())
		one.fill(Vector2(look[0] * share, look[1] * (1.15 - share) * Glow.LAYERS / SHELLS))
		uv.append_array(one)
		_join(all, g)
	var arrays := _arrays(all)
	arrays[Mesh.ARRAY_TEX_UV] = uv
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh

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
func _round(g: Dictionary) -> void:
	var sums: Dictionary = {}
	var keys: Array[Vector4i] = []
	for k in g.v.size():
		var p := Vector3i(((g.v[k] as Vector3) * 4000.0).round())
		var key := Vector4i(p.x, p.y, p.z, g.b[k])
		keys.append(key)
		sums[key] = (sums.get(key, Vector3.ZERO) as Vector3) + g.n[k]
	for k in keys.size():
		g.n[k] = (sums[keys[k]] as Vector3).normalized()

func _rounded(g: Dictionary) -> ArrayMesh:
	_round(g)
	var mesh := ArrayMesh.new()
	if not (g.v as Array).is_empty():
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _arrays(g))
	return mesh
