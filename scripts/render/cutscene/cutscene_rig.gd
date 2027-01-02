extends RefCounted
## Poses a robot skeleton by hand for the cutscene and lets single parts fly free of it.

const Rig := preload("res://scripts/render/robot/robot_rig.gd")
const Parts := preload("res://scripts/render/robot/robot_parts.gd")
const Toon := preload("res://scripts/render/test_toon.gd")
const MODEL: PackedScene = preload("res://assets/models/player-rig.scn")

static var _shaders: Dictionary = {}

var sk: Skeleton3D
var rig: Rig
## mount -> {skin, own, bones, binds, shader, shine, tones, halo}
var mounts: Dictionary = {}

## The toon shader with its own light turned down, its lamps switched and a hot glow added.
static func _dimmed(from: Shader) -> Shader:
	if not _shaders.has(from):
		var s := Shader.new()
		var code := from.code
		code = code.replace("uniform bool room_lit = true;", "uniform bool room_lit = true;\nuniform float dusk = 1.0;\nuniform float lamp_on = 1.0;\nuniform float gain = 1.0;\nuniform vec3 heat = vec3(0.0);")
		code = code.replace("ALBEDO = tone * dye;\n\tEMISSION = tone * dye * own;",
			"ALBEDO = tone * dye;\n\tEMISSION = tone * dye * own * dusk;\n\tif (many && shine[slot] < 0.0) {\n\t\tALBEDO = tone * 0.15 * (1.0 - lamp_on) + tone * lamp_on;\n\t\tEMISSION = tone * mix(0.06, own, lamp_on);\n\t} else {\n\t\tALBEDO *= gain;\n\t}\n\tEMISSION += heat * (0.4 + tone);")
		s.code = code
		_shaders[from] = s
	return _shaders[from]

func _init(skeleton: Skeleton3D, worn: Rig, loose := true) -> void:
	sk = skeleton
	rig = worn
	for id: String in rig._mounts:
		var m: Dictionary = rig._mounts[id]
		if (m.meshes as Array).is_empty():
			continue
		var body: MeshInstance3D = m.meshes[0]
		var paint := body.get_surface_override_material(0) as ShaderMaterial
		var e := {"skin": body.skin, "shader": paint.shader, "paint": paint, "meshes": m.meshes, "heat": 0.0}
		paint.shader = _dimmed(paint.shader)
		if loose:
			var own := Skin.new()
			var bones: Array[int] = []
			var binds: Array[Transform3D] = []
			for i in body.skin.get_bind_count():
				var n := body.skin.get_bind_name(i)
				own.add_named_bind(n, body.skin.get_bind_pose(i))
				bones.append(sk.find_bone(n))
				binds.append(body.skin.get_bind_pose(i))
			e.own = own
			e.bones = bones
			e.binds = binds
			e.mid = body.mesh.get_aabb().get_center()
			for mesh: MeshInstance3D in m.meshes:
				mesh.skin = own
				mesh.extra_cull_margin = 16.0
		mounts[id] = e

## Gives the skeleton back as it was.
func restore() -> void:
	for id: String in mounts:
		var e: Dictionary = mounts[id]
		(e.paint as ShaderMaterial).shader = e.shader
		for mesh: MeshInstance3D in e.meshes:
			mesh.skin = e.skin
			mesh.extra_cull_margin = 1.0
			mesh.visible = true
	sk.reset_bone_poses()
	mounts.clear()

func show(id: String, on: bool) -> void:
	if not mounts.has(id):
		return
	var ms: Array = mounts[id].meshes
	for i in ms.size():
		(ms[i] as MeshInstance3D).visible = on and (i < 2 or float(mounts[id].get("on", 1.0)) > 0.3)

func set_all(param: String, v: Variant) -> void:
	for e: Dictionary in mounts.values():
		(e.paint as ShaderMaterial).set_shader_parameter(param, v)

func set_one(id: String, param: String, v: Variant) -> void:
	if mounts.has(id):
		(mounts[id].paint as ShaderMaterial).set_shader_parameter(param, v)

## Switches one part's lamps.
func lamps(id: String, k: float) -> void:
	if not mounts.has(id):
		return
	var e: Dictionary = mounts[id]
	e.on = k
	(e.paint as ShaderMaterial).set_shader_parameter("lamp_on", k)
	if (e.meshes as Array).size() > 2:
		(e.meshes[2] as MeshInstance3D).visible = k > 0.3 and (e.meshes[0] as MeshInstance3D).visible

## Moves a part away from where its bones hold it. `t` works in skeleton space.
func shift(id: String, t: Transform3D) -> void:
	var e: Dictionary = mounts[id]
	var own: Skin = e.own
	for i in (e.bones as Array).size():
		var g := sk.get_bone_global_pose(e.bones[i])
		own.set_bind_pose(i, g.affine_inverse() * t * g * (e.binds[i] as Transform3D))

## Moves a part in its own rest space, so it stays with its bone.
func nudge(id: String, t: Transform3D) -> void:
	var e: Dictionary = mounts[id]
	for i in (e.bones as Array).size():
		(e.own as Skin).set_bind_pose(i, (e.binds[i] as Transform3D) * t)

func seat(id: String) -> void:
	var e: Dictionary = mounts[id]
	for i in (e.bones as Array).size():
		(e.own as Skin).set_bind_pose(i, e.binds[i])

## Where a rest-space point of a part is now, in skeleton space.
func carried(id: String, p: Vector3) -> Vector3:
	var e: Dictionary = mounts[id]
	return sk.get_bone_global_pose(e.bones[0]) * (e.binds[0] as Transform3D) * p

func centre(id: String) -> Vector3:
	return carried(id, mounts[id].mid)

# --- posing ---

func bone(n: String) -> int:
	return sk.find_bone(n)

func rest() -> void:
	sk.reset_bone_poses()

func where(n: String) -> Vector3:
	return sk.get_bone_global_pose(bone(n)).origin

func _set_basis(b: int, basis: Basis) -> void:
	var parent := sk.get_bone_global_pose(sk.get_bone_parent(b)).basis
	sk.set_bone_pose_rotation(b, (parent.inverse() * basis).get_rotation_quaternion())

## Turns a bone about skeleton axes.
func turn(n: String, euler: Vector3) -> void:
	var b := bone(n)
	_set_basis(b, Basis.from_euler(euler) * sk.get_bone_global_pose(b).basis)

## Points the limb from bone `n` toward child `next` along `dir`, keeping its twist.
func aim(n: String, next: String, dir: Vector3) -> void:
	var b := bone(n)
	var g := sk.get_bone_global_pose(b)
	var now := (sk.get_bone_global_pose(bone(next)).origin - g.origin).normalized()
	var to := dir.normalized()
	if now.dot(to) > 0.99999:
		return
	_set_basis(b, Basis(Quaternion(now, to)) * g.basis)

func arm(side: String, upper: Vector3, fore: Vector3) -> void:
	var o := 1.0 if side == "L" else -1.0
	aim("upper." + side, "fore." + side, Vector3(upper.x * o, upper.y, upper.z))
	aim("fore." + side, "hand." + side, Vector3(fore.x * o, fore.y, fore.z))

func leg(side: String, thigh: Vector3, shin: Vector3) -> void:
	var o := 1.0 if side == "L" else -1.0
	aim("thigh." + side, "shin." + side, Vector3(thigh.x * o, thigh.y, thigh.z))
	aim("shin." + side, "foot." + side, Vector3(shin.x * o, shin.y, shin.z))

## Keeps a foot flat whatever the leg does.
func flat_foot(side: String, yaw := 0.0) -> void:
	var b := bone("foot." + side)
	_set_basis(b, Basis(Vector3.UP, yaw) * sk.get_bone_global_rest(b).basis)

func fist(side: String, k: float) -> void:
	var o := 1.0 if side == "L" else -1.0
	for i in 4:
		_curl("f%da.%s" % [i, side], Vector3.BACK, -o * 70.0 * k)
		_curl("f%db.%s" % [i, side], Vector3.BACK, -o * 80.0 * k)
	_curl("tha." + side, Vector3.RIGHT, 35.0 * k)
	_curl("thb." + side, Vector3.BACK, -o * 25.0 * k)

## Folds the fingers far enough that the raised hand reads as a shut grip.
func grip(side: String, k: float) -> void:
	var o := 1.0 if side == "L" else -1.0
	for i in 4:
		_curl("f%da.%s" % [i, side], Vector3.BACK, -o * 95.0 * k)
		_curl("f%db.%s" % [i, side], Vector3.BACK, -o * 115.0 * k)
	_curl("tha." + side, Vector3.RIGHT, 50.0 * k)
	_curl("thb." + side, Vector3.BACK, -o * 40.0 * k)

func _curl(n: String, axis: Vector3, deg: float) -> void:
	var b := bone(n)
	var parent := sk.get_bone_global_rest(sk.get_bone_parent(b)).basis
	var r := sk.get_bone_global_rest(b).basis
	sk.set_bone_pose_rotation(b, (parent.inverse() * Basis(axis, deg_to_rad(deg)) * r).get_rotation_quaternion())

func drop(by: Vector3) -> void:
	var b := bone("hips")
	sk.set_bone_pose_position(b, sk.get_bone_rest(b).origin + by)

func grab_pose() -> Array:
	var out := []
	for i in sk.get_bone_count():
		out.append([sk.get_bone_pose_rotation(i), sk.get_bone_pose_position(i)])
	return out

func blend(a: Array, b: Array, k: float) -> void:
	for i in a.size():
		sk.set_bone_pose_rotation(i, (a[i][0] as Quaternion).slerp(b[i][0], k))
		sk.set_bone_pose_position(i, (a[i][1] as Vector3).lerp(b[i][1], k))

## A powered-off frame with some parts missing. Returns its root; the helper is in meta "rig".
static func wreck(parent: Node, missing: Array, pose: String, seed_value: int) -> Node3D:
	var root := Node3D.new()
	parent.add_child(root)
	var model: Node3D = MODEL.instantiate()
	model.scale = Vector3.ONE * 1.15
	root.add_child(model)
	var anim := model.find_child("AnimationPlayer", true, false)
	if anim != null:
		anim.get_parent().remove_child(anim)
		anim.free()
	var s := model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var r := Rig.new(s)
	var me = load("res://scripts/render/cutscene/cutscene_rig.gd").new(s, r, false)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var j := func(a: float) -> float: return rng.randf_range(-a, a)
	var leg_v := func(v: Vector3) -> Vector3:
		return v + Vector3(j.call(0.09), j.call(0.06), j.call(0.11))
	for id: String in me.mounts:
		var slot := id.get_slice(".", 0)
		var side := id.get_slice(".", 1) if id.contains(".") else ""
		var gone := id in missing or slot in missing
		if slot == "hands" and ("arms" in missing or "arms." + side in missing): gone = true
		if slot == "feet" and ("legs" in missing or "legs." + side in missing): gone = true
		if slot == "eyes" and "head" in missing: gone = true
		me.lamps(id, 0.0)
		me.show(id, not gone)
		# Dead frames wear factory grey, whatever the player painted.
		var keys: Array[String] = Rig._built[r._mounts[id].key].keys
		Toon.fill(me.mounts[id].paint, keys, 0.8, Parts.TONES)
		(me.mounts[id].meshes[0] as MeshInstance3D).extra_cull_margin = 2.0
	me.rest()
	match pose:
		"sit":
			me.drop(Vector3(0, -0.62, 0))
			me.turn("spine", Vector3(-0.12, j.call(0.2), j.call(0.1)))
			me.turn("chest", Vector3(0.3, j.call(0.2), j.call(0.15)))
			me.turn("head", Vector3(0.55, j.call(0.5), j.call(0.35)))
			me.leg("L", leg_v.call(Vector3(0.25, 0.55, 1)), leg_v.call(Vector3(0.1, -1, 0.5)))
			me.leg("R", leg_v.call(Vector3(0.3, 0.05, 1)), leg_v.call(Vector3(0.2, -0.05, 1)))
			me.arm("L", Vector3(0.35, -1, 0.3), Vector3(0.1, -0.3, 1))
			me.arm("R", Vector3(0.5, -1, 0.0), Vector3(0.4, -0.6, 0.7))
		"lie":
			me.turn("head", Vector3(0.1, j.call(0.9), j.call(0.3)))
			me.turn("chest", Vector3(0, j.call(0.3), j.call(0.1)))
			me.leg("L", Vector3(0.3, -1, 0.05), Vector3(0.15, -1, 0))
			me.leg("R", Vector3(0.45, -1, 0.5), Vector3(-0.1, -1, -0.5))
			me.arm("L", Vector3(1, -0.3 + j.call(0.5), 0), Vector3(0.8, 0.4 + j.call(0.6), 0))
			me.arm("R", Vector3(0.5, -1, 0.05), Vector3(-0.3, -1, 0.4))
			model.rotation.x = -PI / 2
			model.position = Vector3(0, 0.17, 0.9)
		"prone":
			me.turn("head", Vector3(0, 1.1, 0))
			me.leg("L", Vector3(0.2, -1, 0), Vector3(0.1, -1, 0))
			me.leg("R", Vector3(0.6, -1, -0.05), Vector3(-0.2, -1, 0))
			me.arm("L", Vector3(0.8, 0.6, 0), Vector3(0.1, 1, 0))
			me.arm("R", Vector3(0.4, -1, 0), Vector3(0.2, -1, 0))
			model.rotation.x = PI / 2
			model.position = Vector3(0, 0.17, -0.9)
		"hang":
			me.turn("chest", Vector3(0.15, 0, j.call(0.08)))
			me.turn("head", Vector3(0.7, j.call(0.4), j.call(0.3)))
			me.leg("L", Vector3(0.05, -1, 0.1), Vector3(0, -1, -0.1))
			me.leg("R", Vector3(0.08, -1, 0.0), Vector3(0.02, -1, -0.2))
			me.arm("L", Vector3(0.15, -1, 0.15), Vector3(0.05, -1, 0.3))
			me.arm("R", Vector3(0.15, -1, 0.1), Vector3(0.05, -1, 0.25))
		"slump":
			me.drop(Vector3(0, -0.4, 0))
			me.turn("spine", Vector3(0.5, 0, 0.1))
			me.turn("chest", Vector3(0.4, 0.2, 0))
			me.turn("head", Vector3(0.5, 0.3, 0.2))
			me.leg("L", Vector3(0.2, -1, 0.5), Vector3(0, -0.1, -1))
			me.leg("R", Vector3(0.25, -1, 0.3), Vector3(0, -0.1, -1))
			me.arm("L", Vector3(0.2, -1, 0.5), Vector3(0.1, -0.5, 1))
			me.arm("R", Vector3(0.3, -1, 0.4), Vector3(0.2, -0.4, 1))
		"seated":
			# Floor sit: hips on the floor, both legs flat and stretched forward.
			me.drop(Vector3(0, -0.88, 0.02))
			me.turn("spine", Vector3(-0.36, j.call(0.04), j.call(0.03)))
			me.turn("chest", Vector3(-0.1, j.call(0.05), j.call(0.03)))
			me.turn("head", Vector3(0.08, j.call(0.1), j.call(0.06)))
			me.leg("L", leg_v.call(Vector3(0.7, 0.08, 0.88)), leg_v.call(Vector3(0.38, 0.06, 0.96)))
			me.leg("R", leg_v.call(Vector3(0.74, 0.08, 0.84)), leg_v.call(Vector3(0.3, 0.06, 0.96)))
			me.arm("L", Vector3(0.42, -0.55, 0.28), Vector3(0.16, -0.15, 0.9))
			me.arm("R", Vector3(0.44, -0.58, 0.24), Vector3(0.14, -0.12, 0.88))
			me.flat_foot("L")
			me.flat_foot("R")
		"seated-fold":
			# Floor sit with the knees eased out. Feet stay in front of the hips.
			me.drop(Vector3(0, -0.88, 0.02))
			me.turn("spine", Vector3(-0.22, j.call(0.04), j.call(0.03)))
			me.turn("chest", Vector3(-0.04, j.call(0.05), j.call(0.03)))
			me.turn("head", Vector3(0.1, j.call(0.1), j.call(0.06)))
			me.leg("L", leg_v.call(Vector3(0.82, 0.1, 0.74)), leg_v.call(Vector3(0.28, 0.05, 1.0)))
			me.leg("R", leg_v.call(Vector3(0.88, 0.08, 0.7)), leg_v.call(Vector3(0.22, 0.05, 1.0)))
			me.arm("L", Vector3(0.36, -0.5, 0.34), Vector3(0.12, -0.12, 0.92))
			me.arm("R", Vector3(0.34, -0.52, 0.3), Vector3(0.1, -0.1, 0.9))
			me.flat_foot("L")
			me.flat_foot("R")
		"seated-wide":
			# Floor sit with the legs opened wide and still reaching forward.
			me.drop(Vector3(0, -0.88, 0.02))
			me.turn("spine", Vector3(-0.24, j.call(0.04), -0.03))
			me.turn("chest", Vector3(-0.06, j.call(0.04), j.call(0.03)))
			me.turn("head", Vector3(0.08, -0.12, j.call(0.05)))
			me.leg("L", leg_v.call(Vector3(0.95, 0.08, 0.7)), leg_v.call(Vector3(0.55, 0.06, 0.9)))
			me.leg("R", leg_v.call(Vector3(1.0, 0.08, 0.66)), leg_v.call(Vector3(0.42, 0.06, 0.92)))
			me.arm("L", Vector3(0.7, -0.35, 0.15), Vector3(0.28, -0.2, 0.6))
			me.arm("R", Vector3(0.66, -0.38, 0.12), Vector3(0.22, -0.18, 0.55))
			me.flat_foot("L")
			me.flat_foot("R")
		"slumped":
			# Floor sit, shoulders dropped and head down. Legs stay flat and forward.
			me.drop(Vector3(0, -0.88, 0.02))
			me.turn("spine", Vector3(0.46, j.call(0.04), 0.08))
			me.turn("chest", Vector3(0.28, 0.06, j.call(0.04)))
			me.turn("head", Vector3(0.5, j.call(0.1), 0.08))
			me.leg("L", leg_v.call(Vector3(0.68, 0.08, 0.9)), leg_v.call(Vector3(0.34, 0.06, 0.96)))
			me.leg("R", leg_v.call(Vector3(0.72, 0.08, 0.86)), leg_v.call(Vector3(0.28, 0.06, 0.96)))
			me.arm("L", Vector3(0.28, -0.45, 0.42), Vector3(0.1, -0.12, 0.85))
			me.arm("R", Vector3(0.3, -0.48, 0.38), Vector3(0.08, -0.1, 0.8))
			me.flat_foot("L")
			me.flat_foot("R")
		"slumped-fold":
			# Bowed forward over legs that still lie flat in front of the hips.
			me.drop(Vector3(0, -0.88, 0.0))
			me.turn("spine", Vector3(0.52, j.call(0.04), 0.06))
			me.turn("chest", Vector3(0.32, 0.06, j.call(0.04)))
			me.turn("head", Vector3(0.54, j.call(0.08), 0.06))
			me.leg("L", leg_v.call(Vector3(0.78, 0.1, 0.76)), leg_v.call(Vector3(0.26, 0.05, 1.0)))
			me.leg("R", leg_v.call(Vector3(0.84, 0.08, 0.72)), leg_v.call(Vector3(0.2, 0.05, 1.0)))
			me.arm("L", Vector3(0.22, -0.4, 0.5), Vector3(0.08, -0.1, 0.8))
			me.arm("R", Vector3(0.24, -0.42, 0.46), Vector3(0.06, -0.08, 0.76))
			me.flat_foot("L")
			me.flat_foot("R")
		"slumped-side":
			# Floor sit, weight on one hip, head tipped, both legs still forward.
			me.drop(Vector3(0, -0.88, 0.02))
			me.turn("spine", Vector3(0.26, 0.06, 0.38))
			me.turn("chest", Vector3(0.14, 0.08, 0.22))
			me.turn("head", Vector3(0.32, 0.1, 0.26))
			me.leg("L", leg_v.call(Vector3(0.58, 0.08, 0.92)), leg_v.call(Vector3(0.28, 0.06, 0.98)))
			me.leg("R", leg_v.call(Vector3(0.9, 0.08, 0.7)), leg_v.call(Vector3(0.42, 0.06, 0.92)))
			me.arm("L", Vector3(0.4, -0.42, 0.26), Vector3(0.14, -0.12, 0.7))
			me.arm("R", Vector3(0.22, -0.5, 0.28), Vector3(0.08, -0.12, 0.66))
			me.flat_foot("L")
			me.flat_foot("R")
	root.set_meta("rig", me)
	return root

# --- still copies for the factory ---

## "key/layer" -> [{bone, bind, mesh}], each part cut up by bone.
static var _pieces: Dictionary = {}
static var _still_keys: Array[String] = []
static var _still_paint: ShaderMaterial

## The one paint every still frame shares.
static func still_paint() -> ShaderMaterial:
	if _still_paint == null:
		_still_keys.assign(Parts.TONES.keys())
		_still_paint = Toon.many(_still_keys, 1.15, 0.0, Parts.TONES)
		_still_paint.shader = _dimmed(Toon.TOON)
		_still_paint.set_shader_parameter("lamp_on", 0.0)
	return _still_paint

static func _cut_up(key: String, layer: int) -> Array:
	var id := "%s/%d" % [key, layer]
	if _pieces.has(id):
		return _pieces[id]
	still_paint()
	var made: Dictionary = Rig._built[key]
	var src: ArrayMesh = made.mesh if layer == 0 else made.ink
	var out := []
	_pieces[id] = out
	if src.get_surface_count() == 0:
		return out
	var a := src.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var b: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var uv := PackedVector2Array()
	if layer == 0:
		uv = a[Mesh.ARRAY_TEX_UV]
		var keys: Array[String] = made.keys
		for k in uv.size():
			uv[k].x = maxi(_still_keys.find(keys[int(uv[k].x)]), 0) + 0.25
	var skin: Skin = made.skin
	# Parts are joined by colour, so one bone's vertices are split across the mesh.
	# Take every vertex for that bone, not only the first run.
	for bind in skin.get_bind_count():
		var remap := PackedInt32Array()
		remap.resize(v.size())
		remap.fill(-1)
		var pv := PackedVector3Array()
		var pn := PackedVector3Array()
		var puv := PackedVector2Array()
		for k in v.size():
			if b.size() < (k + 1) * 4 or b[k * 4] != bind:
				continue
			remap[k] = pv.size()
			pv.append(v[k])
			pn.append(n[k])
			if layer == 0:
				puv.append(uv[k])
		if pv.is_empty():
			continue
		var ii := PackedInt32Array()
		var step := 3 if idx.size() >= 3 else 1
		for t in range(0, idx.size() - 2, step):
			var a0: int = remap[idx[t]]
			var a1: int = remap[idx[t + 1]]
			var a2: int = remap[idx[t + 2]]
			if a0 < 0 or a1 < 0 or a2 < 0:
				continue
			ii.append(a0)
			ii.append(a1)
			ii.append(a2)
		if ii.is_empty():
			continue
		var c := []
		c.resize(Mesh.ARRAY_MAX)
		c[Mesh.ARRAY_VERTEX] = pv
		c[Mesh.ARRAY_NORMAL] = pn
		c[Mesh.ARRAY_INDEX] = ii
		if layer == 0:
			c[Mesh.ARRAY_TEX_UV] = puv
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, c)
		out.append({"bone": str(skin.get_bind_name(bind)), "bind": skin.get_bind_pose(bind), "mesh": m})
	return out

## Adds a posed wreck to two surfaces, body and ink, and frees it.
static func freeze(root: Node3D, body: SurfaceTool, ink: SurfaceTool) -> void:
	var me = root.get_meta("rig")
	var place: Transform3D = root.transform * (root.get_child(0) as Node3D).transform
	for id: String in me.mounts:
		if not (me.mounts[id].meshes[0] as MeshInstance3D).visible:
			continue
		var key: String = me.rig._mounts[id].key
		# Hands are too small to need an outline.
		for layer in (1 if key.begins_with("hands") else 2):
			var st := body if layer == 0 else ink
			for p: Dictionary in _cut_up(key, layer):
				st.append_from(p.mesh, 0, place * me.sk.get_bone_global_pose(me.sk.find_bone(p.bone)) * (p.bind as Transform3D))
	root.get_parent().remove_child(root)
	root.free()

## Adds one loose part, centred on `place`.
static func loose_part(key: String, place: Transform3D, body: SurfaceTool, ink: SurfaceTool) -> void:
	if not Rig._built.has(key):
		return
	var mid: Vector3 = (Rig._built[key].mesh as ArrayMesh).get_aabb().get_center()
	var t := place * Transform3D(Basis(), -mid)
	for layer in 2:
		for p: Dictionary in _cut_up(key, layer):
			(body if layer == 0 else ink).append_from(p.mesh, 0, t)

static func still_mesh(body: SurfaceTool, ink: SurfaceTool) -> ArrayMesh:
	var m := body.commit()
	m.surface_set_material(0, still_paint())
	ink.commit(m)
	var line := ShaderMaterial.new()
	line.shader = Toon.OUTLINE
	line.set_shader_parameter("width", Rig.OUTLINE * 1.3)
	m.surface_set_material(1, line)
	return m
