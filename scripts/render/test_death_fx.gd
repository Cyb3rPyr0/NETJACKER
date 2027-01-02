extends "res://scripts/render/test_break_fx.gd"
## An enemy's death: a short overload, a blast in its own glow colour, and its body thrown apart.
## A few parts stay on the floor as debris. Nothing here hurts or blocks anyone.

const Sfx := preload("res://scripts/render/test_sfx.gd")
const Toon := preload("res://scripts/render/test_toon.gd")
const BODY: Shader = preload("res://scripts/render/test_enemy.gdshader")
const OVERLOAD := 0.09
const KEEP := 4
const BOSS_KEEP := 7
## Wreckage keeps a faint ember glow so dark metal still reads on dark floors.
const COOLED := Color(0.5, 0.45, 0.42, 0.06)
const EMBER_GLOW := 0.7
## Where a hull tears apart, as shares of its half size.
const TEARS: Array[Vector3] = [Vector3(0.1, 0.9, 0.0), Vector3(-0.8, 0.0, 0.6), Vector3(0.8, 0.1, 0.5), Vector3(-0.6, -0.2, -0.8), Vector3(0.7, -0.3, -0.7), Vector3(0.0, -0.9, 0.1)]

static var _torn: Dictionary = {}
static var _sampled: Dictionary = {}
static var _scrap: Array[ArrayMesh] = []
static var _soot: GradientTexture2D

var _enemy: Node3D
var _rig: Node3D
var _glow := Color(1.0, 0.55, 0.16)
var _hot: Array[Color] = FIRE
var _warm: Array[Color] = EMBER
var _paints: Array[ShaderMaterial] = []
var _power := 1.0
var _boss := false
var _centre := Vector3(0.0, 0.7, 0.0)
var _burst := -1.0
var _wait := OVERLOAD
var _body: Node3D
var _body_scale := Vector3.ONE
var _body_at := Vector3.ZERO
var _looks: Dictionary = {}

static func is_boss_death(enemy: Node) -> bool:
	return enemy != null and enemy.is_in_group("boss")


static func blow(host: Node, enemy: Node3D) -> void:
	if host == null or not host.is_inside_tree() or not enemy.is_inside_tree():
		return
	var fx = load("res://scripts/render/test_death_fx.gd").new()
	fx.name = "EnemyDeath"
	host.add_child(fx)
	fx.global_position = Vector3(enemy.global_position.x, 0.0, enemy.global_position.z)
	if host.has_method("debris_holder"):
		fx._holder = host.call("debris_holder")
		fx.add_to_group("prop_break")
	fx._start(enemy)

func _start(enemy: Node3D) -> void:
	_enemy = enemy
	_boss = is_boss_death(enemy)
	if enemy is CollisionObject3D:
		(enemy as CollisionObject3D).set_deferred("collision_layer", 0)
	var rig = enemy.get("_rig")
	if rig is Node3D and is_instance_valid(rig):
		_rig = rig
		_rig.set_process(false)
		_glow = _rig.light
		var hull: MeshInstance3D = _rig._parts.get("hull")
		if hull != null:
			_centre = hull.global_transform * hull.get_aabb().get_center() - global_position
		_power = clampf(_rig.global_basis.get_scale().x * (1.3 if _rig.kind == "laser" else 1.0), 1.0, 1.8)
		for paint: ShaderMaterial in _rig._paints:
			var copy := paint.duplicate() as ShaderMaterial
			copy.set_shader_parameter("ground", -10.0)
			copy.set_shader_parameter("pulse", 1.0)
			copy.set_shader_parameter("self_light", 1.0 if _rig.kind == "spider" else 0.8)
			copy.set_shader_parameter("heat", 0.6)
			_paints.append(copy)
			_looks[paint] = copy
		_body = _rig
	else:
		_body = enemy.get_node_or_null("Body") as Node3D
		var sprite := _body as Sprite3D
		var look := _sample(sprite.texture if sprite != null else null)
		_glow = look.glow
		var paint := ShaderMaterial.new()
		paint.shader = BODY
		paint.set_shader_parameter("palette", look.tones)
		paint.set_shader_parameter("wear", 1.0)
		paint.set_shader_parameter("heat", 0.6)
		var outline := ShaderMaterial.new()
		outline.shader = Toon.OUTLINE
		outline.set_shader_parameter("width", 0.012)
		paint.next_pass = outline
		_paints.append(paint)
		if sprite != null and sprite.texture != null:
			var wide: float = sprite.texture.get_width() * sprite.pixel_size * sprite.scale.x
			_power = clampf(wide / 1.5, 1.0, 1.3)
			_centre = Vector3(0.0, clampf(sprite.position.y, 0.5, 1.0), 0.0)
	if _boss:
		_power = 2.3
		_wait = 0.55
	if _body != null:
		_body_scale = _body.scale
		_body_at = _body.position
	_hot = [Color(1.0, 0.72, 0.28), Color(0.96, 0.42, 0.08), Color(0.62, 0.14, 0.04)]
	_warm = [Color(0.88, 0.32, 0.06), Color(0.48, 0.12, 0.04), Color(0.18, 0.05, 0.03)]
	if _boss:
		for i in 5:
			_later(i * 0.1, _pop.bind(i))
	else:
		_flash(_centre, 1.0 * _power, 7.0, OVERLOAD + 0.03, _glow)
	_later(_wait, _explode)

func _pop(i: int) -> void:
	var at := _centre + Vector3(randf_range(-1.2, 1.2), randf_range(-0.3, 1.0), randf_range(-0.4, 0.8))
	_flash(at, 1.7, 8.0, 0.12, _glow)
	_fire_puff(at, 1.15, Vector3.UP * 0.6, 0.4)
	Sfx.cue(get_parent(), "boss-pop", -7.0, 0.9 + i * 0.06, 0.05, 0.05)
	_jolt(0.08)


func _jolt(size: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam != null and cam.has_method("jolt"):
		cam.call("jolt", size)

func _explode() -> void:
	_burst = _age
	var full: bool = Graphics.full_effects
	var p := _power
	var parts: Array[Dictionary] = []
	if is_instance_valid(_enemy):
		if _body != null:
			_body.scale = _body_scale
			_body.position = _body_at
		if _rig != null:
			parts = _tear_rig()
		_enemy.visible = false
	if parts.is_empty():
		parts = _make_scrap()
	Sfx.cue(get_parent(), "boss-die" if _boss else "foe-die", -1.0 if _boss else -5.0, 1.0 if _boss else 1.15 - (_power - 1.0) * 0.4, 0.08, 0.08)
	_jolt(0.3 if _boss else 0.07 * p)
	_flash(_centre, 1.15 * p, 9.0, 0.10, _glow)
	_light = OmniLight3D.new()
	_light.light_color = _glow
	_light.omni_range = 5.5 * p
	_light.position = _centre + Vector3.UP * 0.5
	add_child(_light)
	preload("res://scripts/render/env/env_lamp_map.gd").live(_light)
	_fire_puff(_centre + Vector3(0.0, 0.02, 0.0), 1.45 * p, Vector3.UP * 0.6, 0.62)
	_fire_puff(_centre + Vector3(0.36, 0.38, -0.12), 1.05 * p, Vector3(0.32, 0.95, -0.08), 0.52)
	_fire_puff(_centre + Vector3(-0.32, 0.48, 0.16), 0.98 * p, Vector3(-0.28, 0.88, 0.12), 0.48)
	_fire_puff(_centre + Vector3(0.04, 0.92, 0.02), 0.82 * p, Vector3.UP * 1.15, 0.42)
	_fire_puff(_centre + Vector3(-0.08, 0.16, -0.26), 0.86 * p, Vector3(-0.08, 0.58, -0.24), 0.4)
	_fire_puff(_centre + Vector3(0.14, 1.22, -0.04), 0.64 * p, Vector3(0.05, 1.28, -0.02), 0.34)
	_fire_puff(_centre + Vector3(-0.16, 1.05, 0.08), 0.58 * p, Vector3(-0.06, 1.15, 0.04), 0.3)
	for i in (4 if full else 2):
		var out := Vector3.FORWARD.rotated(Vector3.UP, float(i) * TAU / 4.0 + 0.5)
		var bit := Combat.drawn(Combat.ember(), Combat.flame(_hot[1], _hot[0]))
		bit.position = _centre + out * 0.28 + Vector3(0.0, 0.35, 0.0)
		bit.scale = Vector3(0.28, 0.34, 0.26) * p
		add_child(bit)
		_flashes.append({"node": bit, "born": _age, "life": 0.22})
	if _boss:
		for i in 4:
			_later(0.12 + i * 0.13, _pop.bind(i))
	_scorch()
	_scatter(parts)
	if _boss:
		preload("res://scripts/render/hit_feel.gd").boss_kill(get_parent(), global_position + _centre, Vector3.RIGHT, _enemy)
	# Sparks and small shrapnel burn out in the air.
	for i in (14 if full else 6):
		var out := Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
		var drop: Puff = _puff(_centre, randf_range(0.1, 0.2), out * randf_range(2.0, 5.5) * sqrt(p) + Vector3.UP * randf_range(2.0, 6.0), randf_range(0.4, 0.8), _hot)
		drop.fire = false
	for i in (6 if full else 2):
		var out := Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
		var bit := _scrap_piece(i, randf_range(0.25, 0.4) * sqrt(p))
		_fling(bit, _centre + out * 0.2, out * randf_range(3.0, 5.0) + Vector3.UP * randf_range(3.0, 6.0), false)

func _scatter(parts: Array[Dictionary]) -> void:
	# A mix of hull chunks and limbs survives.
	parts.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.rank < b.rank)
	var seen := 0
	for part in parts:
		if part.get("hull", false):
			seen += 1
			if seen > 2:
				part["rank"] += 3.0
	parts.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.rank < b.rank)
	var keep := BOSS_KEEP if _boss else KEEP
	var turn := randf() * TAU
	for i in parts.size():
		var part: Dictionary = parts[i]
		var stays := i < keep
		var out: Vector3 = (part.at - _centre) * Vector3(1, 0, 1)
		out = out.normalized() if out.length() > 0.08 else Vector3.FORWARD.rotated(Vector3.UP, turn + i * 2.4)
		out = out.rotated(Vector3.UP, randf_range(-0.4, 0.4))
		var reach := sqrt(_power)
		if stays:
			out = Vector3.FORWARD.rotated(Vector3.UP, turn + i * TAU / keep + randf_range(-0.35, 0.35))
		var speed := out * (randf_range(0.8, 1.6) if stays else randf_range(2.4, 4.0)) * reach + Vector3.UP * (randf_range(3.0, 4.2) if stays else randf_range(3.5, 6.0))
		_fling(part, part.at, speed, stays)

func _fling(part: Dictionary, at: Vector3, speed: Vector3, stays: bool) -> void:
	var node: Node3D = part.node
	var size: Vector3 = part.size
	var thin := minf(size.x, minf(size.y, size.z))
	node.set_meta("size", size)
	node.set_meta("stays", stays)
	node.set_meta("outer", part.get("outer", Vector3.ZERO))
	var piece := _throw(node, at, speed, Vector3(randf_range(-8, 8), randf_range(-6, 6), randf_range(-8, 8)), maxf(thin * 0.5, 0.04))
	piece.life = 2.5 if stays and _holder != null else randf_range(0.7, 1.1)

func _holder_for(mesh: Mesh, paints: Array, basis: Basis) -> Dictionary:
	var box := mesh.get_aabb()
	var node := Node3D.new()
	var drawn := MeshInstance3D.new()
	drawn.mesh = mesh
	drawn.layers = Toon.DRAW_LAYER
	for i in paints.size():
		drawn.set_surface_override_material(i, paints[i])
	var k := basis.get_scale()
	drawn.scale = k
	drawn.position = -box.get_center() * k
	node.add_child(drawn)
	node.basis = basis.orthonormalized()
	return {"node": node, "size": box.size * k}

func _tear_rig() -> Array[Dictionary]:
	var parts: Array[Dictionary] = []
	for key in _rig._parts:
		var source: MeshInstance3D = _rig._parts[key]
		if not source.is_visible_in_tree():
			continue
		var paints: Array = []
		for i in source.mesh.get_surface_count():
			paints.append(_looks.get(source.get_surface_override_material(i), _paints[0]))
		var place := source.global_transform
		var meshes: Array = _tear(source.mesh) if key == "hull" else [source.mesh]
		for mesh: Mesh in meshes:
			var part := _holder_for(mesh, paints, place.basis)
			part["at"] = place * mesh.get_aabb().get_center() - global_position
			var size: Vector3 = part.size
			var longest := maxf(size.x, maxf(size.y, size.z))
			var bulk := (size.x + size.y + size.z - longest - minf(size.x, minf(size.y, size.z))) / _rig.global_basis.get_scale().x
			part["hull"] = key == "hull"
			if key == "hull":
				part["outer"] = mesh.get_aabb().get_center() - source.mesh.get_aabb().get_center()
			part["rank"] = randf() * 0.6 - bulk * 2.0 + (-2.0 if key == "hull" else 0.0) + (1.5 if longest > 1.3 * _rig.global_basis.get_scale().x else 0.0)
			parts.append(part)
	return parts

## Splits a hull into chunks once and remembers them. Each chunk is drawn from both sides.
static func _tear(mesh: Mesh) -> Array:
	if _torn.has(mesh):
		return _torn[mesh]
	var box := mesh.get_aabb()
	var mid := box.get_center()
	var half := box.size * 0.5
	var built: Array[ArrayMesh] = []
	for t in TEARS:
		built.append(ArrayMesh.new())
	for s in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(s)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
		var col: PackedColorArray = arrays[Mesh.ARRAY_COLOR] if arrays[Mesh.ARRAY_COLOR] != null else PackedColorArray()
		var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var lists: Array[PackedInt32Array] = []
		for t in TEARS:
			lists.append(PackedInt32Array())
		for i in range(0, index.size(), 3):
			var c := ((points[index[i]] + points[index[i + 1]] + points[index[i + 2]]) / 3.0 - mid) / half
			var best := 0
			var low := INF
			for t in TEARS.size():
				var d := c.distance_squared_to(TEARS[t])
				if d < low:
					low = d
					best = t
			lists[best].append_array([index[i], index[i + 1], index[i + 2]])
		for t in TEARS.size():
			var list := lists[t]
			var out := []
			out.resize(Mesh.ARRAY_MAX)
			if list.is_empty():
				# Every chunk keeps the same surfaces, so the paints line up.
				list = PackedInt32Array([index[0], index[0], index[0]])
				var none := PackedVector3Array([mid, mid, mid])
				out[Mesh.ARRAY_VERTEX] = none
				out[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.UP, Vector3.UP, Vector3.UP])
				out[Mesh.ARRAY_TEX_UV2] = PackedVector2Array([uv[0], uv[0], uv[0]])
				built[t].add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out)
				continue
			var remap := {}
			var v := PackedVector3Array()
			var n := PackedVector3Array()
			var u := PackedVector2Array()
			var c8 := PackedColorArray()
			var idx := PackedInt32Array()
			for i in list:
				if not remap.has(i):
					remap[i] = v.size()
					v.append(points[i])
					n.append(normals[i])
					u.append(uv[i])
					if not col.is_empty():
						c8.append(col[i])
				idx.append(remap[i])
			var count := v.size()
			v.append_array(v)
			var back := PackedVector3Array()
			var dark := PackedVector2Array()
			for i in count:
				back.append(-n[i])
				dark.append(Vector2(4.5, 0.0))
			n.append_array(back)
			u.append_array(dark)
			for i in range(0, idx.size(), 3):
				idx.append_array([idx[i] + count, idx[i + 2] + count, idx[i + 1] + count])
			out[Mesh.ARRAY_VERTEX] = v
			out[Mesh.ARRAY_NORMAL] = n
			out[Mesh.ARRAY_TEX_UV2] = u
			if not c8.is_empty():
				c8.append_array(c8)
				out[Mesh.ARRAY_COLOR] = c8
			out[Mesh.ARRAY_INDEX] = idx
			built[t].add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out)
	_torn[mesh] = built
	return built

## Colours for the wreckage of an enemy that is still a sprite.
static func _sample(texture: Texture2D) -> Dictionary:
	if _sampled.has(texture):
		return _sampled[texture]
	var shell := Color("5c5c60")
	var frame := Color("2c2c30")
	var glow := Color(1.0, 0.5, 0.15)
	var image: Image = texture.get_image() if texture != null else null
	if image != null:
		image = image.duplicate()
		if image.is_compressed():
			image.decompress()
		image.resize(48, 48, Image.INTERPOLATE_BILINEAR)
		var body: Array[Color] = []
		var best := 0.0
		for x in 48:
			for y in 48:
				var c := image.get_pixel(x, y)
				if c.a < 0.8:
					continue
				c.a = 1.0
				var heat := c.s * c.v
				if heat > best:
					best = heat
					glow = c
				if c.s < 0.6 or c.v < 0.6:
					body.append(c)
		if body.size() > 10:
			body.sort_custom(func(a: Color, b: Color) -> bool: return a.v < b.v)
			shell = body[int(body.size() * 0.85)]
			frame = body[int(body.size() * 0.45)]
			shell = Color.from_hsv(shell.h, shell.s, clampf(shell.v, 0.36, 0.7))
			frame = Color.from_hsv(frame.h, frame.s, clampf(frame.v, 0.16, 0.3))
		glow = Color.from_hsv(glow.h, maxf(glow.s, 0.7), 1.0) if best > 0.3 else Color(1.0, 0.5, 0.15)
	var tones := PackedColorArray([shell, frame, shell.lightened(0.1), Color("141416"), shell.darkened(0.2), glow.darkened(0.3), shell, glow, glow.lightened(0.5), shell, shell.darkened(0.15), glow.darkened(0.4)])
	_sampled[texture] = {"tones": tones, "glow": glow}
	return _sampled[texture]

func _make_scrap() -> Array[Dictionary]:
	var parts: Array[Dictionary] = []
	var count := 14 if _boss else 8
	for i in count:
		var out := Vector3.FORWARD.rotated(Vector3.UP, i * TAU / count)
		var part := _scrap_piece(i, randf_range(1.15, 1.5) * (1.35 if _boss else _power))
		part["at"] = _centre + out * 0.3 * _power
		part["rank"] = randf()
		parts.append(part)
	return parts

func _scrap_piece(i: int, size: float) -> Dictionary:
	if _scrap.is_empty():
		_build_scrap()
	var basis := Basis.from_euler(Vector3(randf() * TAU, randf() * TAU, 0.0)).scaled(Vector3.ONE * size)
	return _holder_for(_scrap[i % _scrap.size()], [_paints[0]], basis)

## Plates, a strut, a joint and a core, for enemies without a model to tear apart.
static func _build_scrap() -> void:
	var shapes := [
		[[Vector3.ZERO, Vector3(0.5, 0.08, 0.36), 0], [Vector3(0, 0.05, 0), Vector3(0.3, 0.03, 0.2), 10], [Vector3(0.22, 0, 0), Vector3(0.08, 0.11, 0.38), 1]],
		[[Vector3.ZERO, Vector3(0.6, 0.09, 0.09), 1], [Vector3(0.28, 0, 0), Vector3(0.14, 0.15, 0.15), 0], [Vector3(-0.28, 0, 0), Vector3(0.12, 0.13, 0.13), 2]],
		[[Vector3.ZERO, Vector3(0.32, 0.2, 0.28), 1], [Vector3(0, 0.12, 0), Vector3(0.36, 0.06, 0.32), 0], [Vector3(0.17, 0, 0), Vector3(0.04, 0.08, 0.16), 7]],
		[[Vector3.ZERO, Vector3(0.4, 0.07, 0.4), 4], [Vector3(0.05, 0.05, 0.05), Vector3(0.16, 0.04, 0.16), 11], [Vector3(-0.12, 0.05, -0.1), Vector3(0.08, 0.05, 0.2), 2]],
		[[Vector3.ZERO, Vector3(0.44, 0.14, 0.16), 0], [Vector3(0.3, 0, 0), Vector3(0.2, 0.07, 0.07), 1], [Vector3(-0.1, 0.08, 0), Vector3(0.14, 0.03, 0.08), 7]],
	]
	for shape in shapes:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for b in shape:
			var box := BoxMesh.new()
			box.size = b[1]
			var a := box.get_mesh_arrays()
			for i in a[Mesh.ARRAY_INDEX]:
				st.set_uv2(Vector2(b[2] + 0.5, 0.0))
				st.set_normal(a[Mesh.ARRAY_NORMAL][i])
				st.add_vertex(a[Mesh.ARRAY_VERTEX][i] + b[0])
		_scrap.append(st.commit())

func _scorch() -> void:
	if _holder == null or not get_parent().call("debris_fits", global_position):
		return
	if _soot == null:
		var fade := Gradient.new()
		fade.offsets = PackedFloat32Array([0.0, 0.35, 0.7, 1.0])
		fade.colors = PackedColorArray([Color(0, 0, 0, 0.65), Color(0.02, 0.02, 0.02, 0.5), Color(0.03, 0.03, 0.03, 0.25), Color(0, 0, 0, 0)])
		_soot = GradientTexture2D.new()
		_soot.gradient = fade
		_soot.fill = GradientTexture2D.FILL_RADIAL
		_soot.fill_from = Vector2(0.5, 0.5)
		_soot.fill_to = Vector2(1.0, 0.5)
		_soot.width = 128
		_soot.height = 128
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.albedo_texture = _soot
	paint.render_priority = -2
	var plane := PlaneMesh.new()
	plane.size = Vector2(2.4, 2.1) * _power
	var mark := MeshInstance3D.new()
	mark.mesh = plane
	mark.material_override = paint
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_holder.add_child(mark)
	mark.global_position = global_position + Vector3.UP * 0.03
	mark.rotation.y = randf() * TAU

func _process(delta: float) -> void:
	if _burst < 0.0 and is_instance_valid(_enemy) and _body != null:
		var t := clampf(_age / _wait, 0.0, 1.0)
		_body.scale = _body_scale * (1.0 + 0.14 * t)
		_body.position = _body_at + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * 0.05 * _power
		if _rig != null:
			_rig._shade("flash", Color(_hot[0], 0.4 + 0.5 * t))
			_rig._shade("glow_power", 1.0)
			_rig._shade("heat", 1.0)
	if _burst >= 0.0:
		# Wreckage cools from white hot to scorched.
		var t := clampf((_age - _burst) / 1.2, 0.0, 1.0)
		_cool(t)
	super._process(delta)
	if is_queued_for_deletion():
		_cool(1.0)
	if _light != null:
		var fade: float = pow(maxf(1.0 - (_age - _burst) / 0.6, 0.0), 2.0)
		var flick: float = 0.7 + 0.3 * sin(_age * 52.0) * sin(_age * 29.0)
		_light.light_energy = 8.0 * fade * flick

func _cool(t: float) -> void:
	var tint := Color(_glow, 0.6).lerp(COOLED, smoothstep(0.0, 0.5, t))
	for paint in _paints:
		paint.set_shader_parameter("flash", tint)
		paint.set_shader_parameter("glow_power", lerpf(1.0, EMBER_GLOW, t))
		paint.set_shader_parameter("heat", 0.6 * (1.0 - t))

func _tone(puff: Puff, from: Array[Color], to: Array[Color], share: float) -> void:
	super._tone(puff, _hot if from == FIRE else _warm if from == EMBER else from, _hot if to == FIRE else _warm if to == EMBER else to, share)

## Highest a crate or low prop may catch a falling piece. Taller posts and beams are not the floor.
const LAND_MAX := 1.2

func _floor_y(at: Vector3) -> float:
	return landing_height(self, at)

## Floor under a piece, or a low prop top. Column tops and other high faces are ignored.
static func landing_height(host: Node3D, at: Vector3) -> float:
	if host == null or not host.is_inside_tree():
		return 0.0
	var space := host.get_world_3d().direct_space_state
	if space == null:
		return host.global_position.y
	var skip: Array[RID] = []
	for group in ["enemy", "player"]:
		for node in host.get_tree().get_nodes_in_group(group):
			if node is CollisionObject3D:
				skip.append((node as CollisionObject3D).get_rid())
	var from := Vector3(at.x, maxf(at.y, 0.0) + 6.0, at.z)
	var to := Vector3(at.x, -2.0, at.z)
	var floor_y := host.global_position.y
	var found_floor := false
	var tops: Array[float] = []
	# Walk past walls, posts and beams so the piece settles on the floor or a low prop.
	for _i in 16:
		var query := PhysicsRayQueryParameters3D.create(from, to, 1)
		query.exclude = skip
		var hit := space.intersect_ray(query)
		if hit.is_empty():
			break
		skip.append(hit.rid)
		var normal: Vector3 = hit.normal
		if normal.y < 0.45:
			continue
		var y: float = (hit.position as Vector3).y
		var collider = hit.collider
		if collider is Node and (collider as Node).name == "Floor":
			floor_y = y
			found_floor = true
			continue
		tops.append(y)
	if not found_floor and not tops.is_empty():
		floor_y = tops[0]
		for y in tops:
			floor_y = minf(floor_y, y)
	var land := floor_y
	for y in tops:
		if y <= floor_y + LAND_MAX and y > land:
			land = y
	return land

func _lowest(node: Node3D) -> float:
	var low := INF
	var meshes: Array = node.find_children("*", "GeometryInstance3D", true, false)
	if node is GeometryInstance3D:
		meshes.append(node)
	for item in meshes:
		var drawn := item as GeometryInstance3D
		if drawn == null or drawn.mesh == null:
			continue
		var xf := drawn.global_transform
		var counted := false
		for surface in drawn.mesh.get_surface_count():
			var arrays: Array = drawn.mesh.surface_get_arrays(surface)
			if arrays.is_empty() or arrays[Mesh.ARRAY_VERTEX] == null:
				continue
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			for point in points:
				low = minf(low, (xf * point).y)
				counted = true
		if not counted:
			var box: AABB = xf * drawn.mesh.get_aabb()
			low = minf(low, box.position.y)
	if low == INF:
		return node.global_position.y
	return low

func _move_piece(piece: Piece, delta: float) -> void:
	var age: float = _age - piece.born
	var stays: bool = piece.node.get_meta("stays", false)
	if age >= piece.life and (not stays or _lowest(piece.node) <= _floor_y(piece.node.global_position) + 0.04):
		if _holder == null or not stays:
			_pieces.erase(piece)
			piece.node.queue_free()
		else:
			_keep(piece)
		return
	piece.speed.y -= GRAVITY * delta
	var before: Vector3 = piece.node.position
	piece.node.position += piece.speed * delta
	if _holder != null and get_parent().has_method("debris_inside") and not get_parent().call("debris_inside", global_position + piece.node.position) and get_parent().call("debris_inside", global_position + before):
		piece.node.position = Vector3(before.x, piece.node.position.y, before.z)
		piece.speed = Vector3(-piece.speed.x * 0.4, piece.speed.y, -piece.speed.z * 0.4)
	var turn: float = piece.spin.length()
	if turn > 0.01:
		piece.node.global_rotate(piece.spin / turn, turn * delta)
	var floor_y := _floor_y(piece.node.global_position)
	var low := _lowest(piece.node)
	if low < floor_y - 0.001 or (low < floor_y + 0.03 and piece.speed.y <= 0.0):
		_seat(piece)
		piece.speed = Vector3(piece.speed.x * 0.55, -piece.speed.y * 0.28, piece.speed.z * 0.55)
		piece.spin *= 0.45
		if piece.speed.y < 0.55:
			piece.speed = Vector3(piece.speed.x * 0.4, 0.0, piece.speed.z * 0.4)
			_settle(piece)
			# Flattening changes the lowest point, so seat again on the floor.
			_seat(piece)
			if stays and _holder != null and piece.speed.length() < 0.35:
				_keep(piece)
				return
	elif piece.speed.y == 0.0:
		_seat(piece)
	if not stays:
		var left: float = piece.life - age
		piece.node.scale = Vector3.ONE * maxf(minf(left / SHRINK_TIME, 1.0), 0.01)

func _size_of(piece: Piece) -> Vector3:
	return piece.node.get_meta("size")

## Turns a part so its thinnest side faces up.
func _flat(piece: Piece) -> Basis:
	var basis := piece.node.basis.orthonormalized()
	var size := _size_of(piece)
	var axis := 0 if size.x < size.y and size.x < size.z else (2 if size.z < size.y else 1)
	var up: Vector3 = basis[axis]
	var want := Vector3.UP if up.y >= 0.0 else Vector3.DOWN
	var outer: Vector3 = piece.node.get_meta("outer", Vector3.ZERO)
	if absf(outer[axis]) > 0.05:
		# Hull chunks land shell side up.
		want = Vector3.UP * signf(outer[axis])
	if up.dot(want) > 0.9999:
		return basis
	return Basis(Quaternion(up, want)) * basis

func _seat(piece: Piece) -> void:
	var floor_y := _floor_y(piece.node.global_position)
	# Sit the lowest vertex on the floor. A hair of lift stops z-fighting, not a hover.
	piece.node.global_position.y += floor_y - _lowest(piece.node) + 0.004

func _settle(piece: Piece) -> void:
	piece.spin = Vector3.ZERO
	piece.node.basis = _flat(piece)

func _keep(piece: Piece) -> void:
	_pieces.erase(piece)
	var at := global_position + piece.node.position
	if piece.node.get_meta("stays", false) and not get_parent().call("debris_fits", at):
		at = global_position.lerp(at, 0.3)
	if not piece.node.get_meta("stays", false) or not get_parent().call("debris_fits", at):
		piece.node.queue_free()
		return
	var basis := Basis(Vector3.RIGHT, randf_range(-0.06, 0.06)) * _flat(piece)
	remove_child(piece.node)
	_holder.add_child(piece.node)
	piece.node.global_transform = Transform3D(basis, at)
	piece.node.global_position.y += _floor_y(piece.node.global_position) - _lowest(piece.node) + 0.004
	for part in piece.node.get_children():
		(part as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func finish() -> void:
	_cool(1.0)
	if _burst < 0.0 and _holder != null:
		_waiting.clear()
		_explode()
	_waiting.clear()
	super.finish()
