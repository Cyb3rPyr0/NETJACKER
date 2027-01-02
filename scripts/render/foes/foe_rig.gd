extends "res://scripts/render/test_enemy_model.gd"
## Body of a themed enemy. Parts are posed by their names.

## Shell, frame, steel, black, paint, mark, trim, glow, core, spare, second shell, dim glow.
const THEMES: Dictionary = {
	"forge": {"tones": ["5c5c60", "2c2c30", "74747a", "141416", "4a4a50", "6a6458", "7a6a4a", "f06a10", "ffb040", "8a7440", "444448", "a02c08"], "wear": 1.0},
	"market": {"tones": ["8c90a0", "2a2838", "a0a4b4", "121018", "2a8a8a", "e0a030", "c8c0a0", "ff3aa8", "ffb0e0", "e0a030", "5a3a8a", "1a90b0"], "wear": 0.5},
	"vault": {"tones": ["5a6474", "262c38", "98a4b4", "10141c", "2e5a9a", "d06a20", "b0b8c8", "30c8ff", "b0f0ff", "d06a20", "3c4454", "1a5a90"], "wear": 0.3},
	"clinic": {"tones": ["d6dcde", "343a42", "8a949c", "1a1d22", "6aa8b8", "a2abb1", "8a949c", "35d6ff", "a8eeff", "b4bcc0", "b4bcc0", "1a7c9c"], "wear": 0.3},
	"undercity": {"tones": ["6a5a48", "2e2822", "8a8070", "16120e", "8a4a28", "a08040", "5a7a68", "f0b030", "ffe090", "a08040", "4e463c", "8a5a18"], "wear": 1.0},
	"transit": {"tones": ["b4bac0", "2c3238", "8890a0", "16191c", "2e5a9a", "c09028", "c8642a", "ff5030", "ffc0a0", "e0a020", "646c74", "2a80b0"], "wear": 0.3},
	"casino": {"tones": ["8a8098", "2a2234", "a098a8", "16121c", "b02038", "e8e0d0", "d0a040", "ff4ab8", "ffd070", "e8e0d0", "5a2e7a", "1f8a5a"], "wear": 0.2},
	"station": {"tones": ["aaa69a", "303236", "80848a", "18191b", "c8682a", "b48e30", "9a6a3e", "ff4030", "ffb0a0", "b48e30", "66686a", "2a70a0"], "wear": 0.7},
	"dojo": {"tones": ["8a8c94", "2c2e38", "b0b6bc", "1a1a1e", "b02e2a", "e0d8c8", "c09a3a", "ff5a40", "ffd0a0", "e0d8c8", "34467a", "2a90c0"], "wear": 0.3},
	"plant": {"tones": ["9aa3aa", "2c343c", "8e99a2", "14181c", "2f7c78", "c4a034", "c0c8d0", "35d6ff", "d8f8ff", "c4a034", "7d868c", "1a6f88"], "wear": 0.45},
}
const SWAPS: Dictionary = {
	"vault-firewall": {4: "b04a20", 7: "ff7020", 8: "ffd080", 11: "a03010"},
	"vault-coolant": {7: "90e8ff", 8: "f0ffff", 4: "5a90b0"},
	"vault-crawler": {4: "2a7a50", 7: "50f090", 8: "c0ffd8", 11: "1a8048"},
	"clinic-nurse": {4: "d08898"},
	"undercity-dredger": {7: "90d040", 8: "e0ff90", 11: "4a7018"},
	"undercity-worm": {7: "a0e040", 8: "e8ffa0", 11: "4a7018"},
	"undercity-leviathan": {7: "a0e040", 8: "e8ffa0", 11: "4a7018"},
	"undercity-spawn": {7: "a0e040", 8: "e8ffa0", 11: "4a7018"},
	"dojo-ronin": {5: "8a7448"},
	"dojo-koi": {4: "e86a20", 7: "40d0ff", 8: "c0f4ff"},
	"dojo-archer": {7: "40d0ff", 8: "c0f4ff"},
	"dojo-shinobi": {7: "ff5aa8", 8: "ffc0e0", 4: "7a2a6a"},
	"station-orb": {7: "b060ff", 8: "e0c0ff", 4: "6a4a9a"},
	"transit-runner": {7: "40d0ff", 8: "c0f4ff"},
	"market-courier": {4: "d04030", 7: "30e0ff", 8: "c0f8ff"},
}

const Lava := preload("res://scripts/render/env/env_lava.gd")
const LavaSpots := preload("res://scripts/render/foes/foe_lava_spots.gd")
const Graphics := preload("res://scripts/autoload/graphics.gd")
static var _lava: Dictionary = {}

var turn_rate := 10.0
## 0 to 1: how far unfolding parts are out.
var open := 1.0
var twirl := 0.0
var whirl := 1.0
var stride_size := 1.0
var floats := false
## 0 to 1: open recovery pose after a heavy attack.
var recover := 0.0
## 0 to 1: light wear on the body before phase 2.
var worn := 0.0
var _recover := 0.0
var _cracks: Array = []
var _open := 1.0
var _swing := 0.0
var _whirl := 0.0
var _size := 1.0
## Plant enemies: lit surfaces that flicker, and the short-circuit left in this spasm.
var _lamps: Array = []
var _spasm := 0.0

static func build(id: String) -> Node3D:
	var body = load("res://scripts/render/foes/foe_rig.gd").new()
	body._make(id)
	return body

static func glow_of(id: String) -> Color:
	if id == "plant-heap" or _plant_enemy(id):
		return preload("res://scripts/render/paint.gd").colour("body", "light")
	var swaps: Dictionary = SWAPS.get(id, {})
	return Color(swaps.get(7, THEMES[id.get_slice("-", 0)].tones[7]))

## Haywire frames, the head drone and the press.
static func _plant_enemy(id: String) -> bool:
	return id in ["plant-reject", "plant-blank", "plant-head", "plant-press"]

func _make(id: String) -> void:
	kind = id
	name = "Rig"
	var look: Dictionary = THEMES[id.get_slice("-", 0)]
	light = glow_of(id)
	var tones := PackedColorArray()
	for tone in look.tones:
		tones.append(Color(tone))
	var swaps: Dictionary = SWAPS.get(id, {})
	for slot in swaps:
		tones[slot] = Color(swaps[slot])
	if id == "plant-heap" or _plant_enemy(id):
		tones = _assembly_palette()
	for i in 2:
		var paint := ShaderMaterial.new()
		paint.shader = SHADER
		paint.set_shader_parameter("palette", tones)
		paint.set_shader_parameter("wear", look.wear)
		_paints.append(paint)
	var outline := ShaderMaterial.new()
	outline.shader = Toon.OUTLINE
	outline.set_shader_parameter("width", 0.014)
	_paints[0].next_pass = outline
	var model: Node3D
	if _plant_enemy(id):
		model = preload("res://scripts/render/foes/plant_parts.gd").build(id)
	else:
		model = preload("res://scripts/render/mesh_join.gd").scene("res://assets/models/enemies/%s.glb" % id).instantiate()
	add_child(model)
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		mesh.layers = Toon.DRAW_LAYER
		if not _plant_enemy(id) or _kit_mesh(mesh):
			var glow := preload("res://scripts/render/mesh_join.gd").kit(mesh) == "kitglow"
			for s in mesh.mesh.get_surface_count():
				mesh.set_surface_override_material(s, _paints[1 if glow else 0])
		_parts[String(mesh.name)] = mesh
		_rest[String(mesh.name)] = mesh.position
	if model is MeshInstance3D:
		_parts[String(model.name)] = model
	if id == "plant-heap":
		_wear_jack_faces()
	_time = randf() * 10.0
	_size = clampf((_parts["hull"] as MeshInstance3D).get_aabb().size.length() / 2.2, 0.6, 2.5)
	stride_size = 1.0 / sqrt(_size)
	if LavaSpots.SPOTS.has(id):
		_add_lava(id)
	if _plant_enemy(id):
		_collect_lamps(model)
	preload("res://scripts/render/env/screen_detail.gd").attach(self, "foe-casino-slots" if id == "casino-slots" else id)
	_make_cracks()
	phase(1)

## Assembly-bench body colours, mapped onto the enemy palette slots.
func _assembly_palette() -> PackedColorArray:
	var Paint = preload("res://scripts/render/paint.gd")
	var primary: Color = Paint.colour("body", "primary")
	var secondary: Color = Paint.colour("body", "secondary")
	var frame: Color = Paint.colour("body", "frame")
	var joints: Color = Paint.colour("body", "joints")
	var light: Color = Paint.colour("body", "light")
	var tones := PackedColorArray()
	tones.resize(12)
	tones[0] = primary
	tones[1] = frame
	tones[2] = joints
	tones[3] = frame.darkened(0.45)
	tones[4] = secondary
	tones[5] = joints
	tones[6] = frame
	tones[7] = light
	tones[8] = light.lightened(0.35)
	tones[9] = secondary
	tones[10] = primary.darkened(0.18)
	tones[11] = light.darkened(0.35)
	return tones

func _kit_mesh(mesh: MeshInstance3D) -> bool:
	if mesh.mesh == null or mesh.mesh.get_surface_count() == 0:
		return false
	var mat := mesh.mesh.surface_get_material(0)
	return mat != null and str(mat.resource_name) in ["kit", "kitglow"]

## Player-head eyes, kept so they can go dark with the body lamps.
func _collect_lamps(model: Node3D) -> void:
	_lamps.clear()
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if not str(mesh.name).begins_with("part_eyes"):
			continue
		for s in mesh.get_surface_override_material_count():
			var paint := mesh.get_surface_override_material(s) as ShaderMaterial
			if paint == null:
				continue
			var own = paint.get_shader_parameter("self_light")
			if own != null and float(own) > 0.9:
				_lamps.append(paint)

## Shambling gait, dragging side, lolling head, and a short spasm. Parts keep their normal look.
func _plant_motion(step: float, c: float, k: float) -> void:
	if kind == "plant-head":
		_plant_drift(c, k)
		return
	var drag := 1.0 if kind != "plant-blank" else -1.0
	var pace := maxf(_walk, 0.35)
	if _parts.has("hull"):
		var hull: Node3D = _parts["hull"]
		hull.rotation.x += 0.04 + 0.1 * absf(step) + 0.03 * sin(_time * 1.6)
		hull.rotation.z += drag * (0.03 + 0.12 * sin(_stride)) * pace
		hull.rotation.y += 0.07 * sin(_stride * 0.5) * _walk
		hull.position.y -= 0.02 * absf(sin(_stride)) * _walk
	if _parts.has("head0"):
		var head: Node3D = _parts["head0"]
		head.rotation.x += 0.05 + 0.16 * sin(_stride - 1.1) * pace
		head.rotation.z = 0.18 * sin(_time * 1.15 + drag)
		head.rotation.y += 0.14 * sin(_time * 0.75)
	for side_name in ["leg_l", "leg_r"]:
		if not _parts.has(side_name):
			continue
		var leg: Node3D = _parts[side_name]
		var mine := 1.0 if side_name == "leg_l" else -1.0
		if mine == drag:
			leg.rotation.x *= 0.22
			leg.position.y = float(_rest[side_name].y) + 0.012 * _walk
			leg.position.z -= 0.03 * _walk
		else:
			leg.rotation.x *= 1.25
	for side_name in ["arm_l", "arm_r"]:
		if not _parts.has(side_name):
			continue
		var arm: Node3D = _parts[side_name]
		var side := signf(float(_rest[side_name].x))
		arm.rotation.x += 0.12 + 0.2 * sin(_time * 1.45 + side) + 0.08 * sin(_stride + side) * _walk
		arm.rotation.z += side * (0.1 + 0.06 * c)
	_plant_spasm()

## The head drone lolls and drifts. A spasm knocks the float off beat.
func _plant_drift(c: float, k: float) -> void:
	if not _parts.has("hull"):
		return
	var hull: Node3D = _parts["hull"]
	hull.position.y += 0.05 * sin(_time * 2.4) - 0.02 * c
	hull.rotation.y += 0.28 * sin(_time * 1.25)
	hull.rotation.z += 0.16 * sin(_time * 1.7)
	hull.rotation.x += 0.08 * sin(_time * 1.05) + 0.12 * k
	_plant_spasm()

func _plant_spasm() -> void:
	if _spasm <= 0.0:
		return
	var jerk := sin(_time * 70.0) * 0.14
	if _parts.has("hull"):
		(_parts["hull"] as Node3D).rotation.z += jerk
	if _parts.has("head0"):
		(_parts["head0"] as Node3D).rotation.y += jerk * 1.5
	elif _parts.has("hull"):
		(_parts["hull"] as Node3D).rotation.y += jerk * 1.2
		(_parts["hull"] as Node3D).rotation.x += jerk * 0.4

## Lights drop out in a broken rhythm, and stay out through a spasm.
func _flicker(delta: float) -> void:
	_spasm = maxf(_spasm - delta, 0.0)
	if _spasm <= 0.0 and randf() < delta * 0.55:
		_spasm = randf_range(0.12, 0.28)
	var beat := fmod(_time * 9.0 + float(kind.hash() % 7), 1.0)
	var on := _spasm <= 0.0 and beat > 0.22 and beat < 0.86
	# Glow slots go dark, not just dim. The cyan paint alone would still read as lit.
	_shade("glow_power", 1.0 if on else 0.0)
	for paint: ShaderMaterial in _lamps:
		paint.set_shader_parameter("self_light", 1.6 if on else 0.0)
		paint.set_shader_parameter("tint", Color.WHITE if on else Color(0.04, 0.05, 0.06))

## Shoulder pads wear a larger player head, sunk in and facing sideways.
func _wear_jack_faces() -> void:
	# Offsets are neck-local. The head mesh is authored on the player rig, so parts are recentred before turning.
	var spots := {
		"head5": {"at": Vector3(-0.62, 0.18, 0.04), "yaw": -PI * 0.5},
		"head6": {"at": Vector3(0.62, 0.18, 0.04), "yaw": PI * 0.5},
	}
	for mount: String in spots:
		var neck: Node3D = _parts[mount]
		var face := Node3D.new()
		face.name = "jack_" + mount
		face.position = spots[mount].at
		face.rotation.y = spots[mount].yaw
		neck.add_child(face)
		_wear_part(face, "head", "frame", "jackhead_" + mount, 2.2)
		_wear_part(face, "eyes", "frame", "jackeyes_" + mount, 2.2)

## Builds one player part with the default frame colours and the player's toon paint.
func _wear_part(into: Node3D, slot: String, id: String, label: String, fit := 1.0) -> void:
	var Parts = preload("res://scripts/render/robot/robot_parts.gd")
	var scene: Node = (load(Parts.path(slot, id)) as PackedScene).instantiate()
	var groups := {}
	var order: Array[String] = []
	for node in scene.find_children("*", "MeshInstance3D", true, false):
		var piece := node as MeshInstance3D
		for s in piece.mesh.get_surface_count():
			var tone := piece.mesh.surface_get_material(s).resource_name
			if not groups.has(tone):
				groups[tone] = [[], [], []]
				order.append(tone)
			var g: Array = groups[tone]
			var arrays: Array = piece.mesh.surface_get_arrays(s)
			var base: int = g[0].size()
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
			for k in points.size():
				g[0].append((piece.transform * points[k] - Vector3(0.0, 1.497, 0.028)) * fit)
				g[1].append((piece.transform.basis * normals[k]).normalized())
			for k in arrays[Mesh.ARRAY_INDEX]:
				g[2].append(base + int(k))
	scene.free()
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var index := PackedInt32Array()
	var picks := PackedVector2Array()
	for i in order.size():
		var g: Array = groups[order[i]]
		var base := verts.size()
		verts.append_array(g[0])
		norms.append_array(g[1])
		for k in g[0].size():
			picks.append(Vector2(float(i) + 0.25, 0.0))
		for k in g[2]:
			index.append(base + int(k))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_TEX_UV] = picks
	arrays[Mesh.ARRAY_INDEX] = index
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var drawn := MeshInstance3D.new()
	drawn.name = label
	drawn.mesh = mesh
	drawn.layers = Toon.DRAW_LAYER
	var paint := Toon.many(order, 1.0, 0.007, Parts.tones(slot, id))
	drawn.set_surface_override_material(0, paint)
	into.add_child(drawn)

## Flowing lava, bubbles and embers riding on the parts that hold it.
func _add_lava(id: String) -> void:
	if not _lava.has(id):
		var made := {}
		var fills := {}
		for s: Array in LavaSpots.SPOTS[id]:
			if not fills.has(s[0]):
				fills[s[0]] = Lava.new(fills.size() + 3)
			var fill = fills[s[0]]
			match s[1]:
				"pool": fill.pool(s[2], s[3], s[4], s[5], s[6])
				"trough": fill.trough(s[2], s[3], Vector2(1, 0), s[4], s[5], s[6])
				"fall": fill.fall(s[2], s[3], s[4], s[5])
		var look := {"speed": 0.35, "scale": 1.5 if _size > 2.0 else 3.2, "glow": 0.9, "crust": 0.62}
		for key in fills:
			var root: Node3D = fills[key].finish(id, look)
			made[key] = []
			for drawn: MeshInstance3D in root.get_children():
				made[key].append([drawn.mesh, drawn.material_override, drawn.custom_aabb, drawn.is_in_group(Graphics.EFFECTS_GROUP)])
			root.free()
		_lava[id] = made
	for key in _lava[id]:
		for s: Array in _lava[id][key]:
			var drawn := MeshInstance3D.new()
			drawn.mesh = s[0]
			drawn.material_override = s[1]
			drawn.layers = Toon.DRAW_LAYER
			drawn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if s[3]:
				drawn.custom_aabb = s[2]
				Graphics.follow(drawn, Graphics.EFFECTS_GROUP)
			_parts[key].add_child(drawn)

## Phase two strips some parts away and brings others out.
func phase(n: int) -> void:
	for part: String in _parts:
		if part.begins_with("shed"):
			_parts[part].visible = n == 1
		elif part.begins_with("p2"):
			_parts[part].visible = n == 2
	if n == 2:
		wear_look(0.0)

func wear_look(amount: float) -> void:
	worn = clampf(amount, 0.0, 1.0)
	var base: float = float(THEMES[kind.get_slice("-", 0)].wear)
	_shade("wear", maxf(base, lerpf(base, minf(base + 0.55, 1.0), worn)))
	for crack: MeshInstance3D in _cracks:
		crack.visible = worn > 0.12
		var mat := crack.material_override as StandardMaterial3D
		if mat != null:
			mat.emission_energy_multiplier = 0.35 + worn * 1.6

func _make_cracks() -> void:
	if not _parts.has("hull"):
		return
	var hull: MeshInstance3D = _parts["hull"]
	var hull_box := hull.get_aabb()
	var dark := StandardMaterial3D.new()
	dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dark.albedo_color = Color(0.04, 0.04, 0.05)
	dark.emission_enabled = true
	dark.emission = light
	dark.emission_energy_multiplier = 0.2
	var spots := [
		[Vector3(-0.22, 0.18, 0.38), Vector3(0.0, 0.0, 0.55)],
		[Vector3(0.28, 0.08, 0.32), Vector3(0.4, 0.0, -0.3)],
		[Vector3(-0.08, -0.16, 0.4), Vector3(0.2, 0.0, 0.9)],
	]
	for i in spots.size():
		var crack := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(hull_box.size.x * 0.62, maxf(hull_box.size.y * 0.055, 0.07), maxf(hull_box.size.z * 0.06, 0.05))
		crack.mesh = mesh
		crack.material_override = dark
		crack.layers = Toon.DRAW_LAYER
		crack.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		crack.position = hull_box.get_center() + Vector3(spots[i][0].x * hull_box.size.x, spots[i][0].y * hull_box.size.y, spots[i][0].z * hull_box.size.z)
		crack.rotation = spots[i][1]
		crack.visible = false
		hull.add_child(crack)
		_cracks.append(crack)

func part(what: String) -> Node3D:
	return _parts.get(what)

func _process(delta: float) -> void:
	var owner_foe := get_parent()
	if owner_foe != null and owner_foe.get("hitch") != null and float(owner_foe.get("hitch")) > 0.0:
		if flashing():
			_shade("flash", Color(1, 1, 1, 1))
		return
	_time += delta
	if _dead >= 0.0:
		return
	if not _turned:
		snap()
	rotation.y = lerp_angle(rotation.y, atan2(face.x, face.y), minf(1.0, turn_rate * delta))
	_walk = move_toward(_walk, 1.0 if speed > 0.1 else 0.0, delta * 6.0)
	_stride += delta * (minf(speed, 8.0) * 4.0 + 2.0) * stride_size * _walk
	_kick = move_toward(_kick, 0.0, delta * 3.0)
	_swing = move_toward(_swing, _kick, delta * 14.0)
	_crouch = move_toward(_crouch, charge, delta * 8.0)
	_open = move_toward(_open, open, delta * 2.5)
	_recover = move_toward(_recover, recover, delta * 8.0)
	_whirl += delta * whirl * (1.0 + _crouch * 3.0)
	if worn > 0.15 and randf() < worn * 0.18:
		var host_node: Node = owner_foe.get("host") if owner_foe != null else null
		if host_node != null:
			var at: Vector3 = global_position + Vector3(randf_range(-0.4, 0.4), randf_range(1.2, 2.6), randf_range(-0.4, 0.4)) * _size
			preload("res://scripts/render/foes/foe_fx.gd").mote(host_node, at, Vector3.UP * 1.4, light, 0.45, 0.22)
	_flash = 1.0 if flashing() else 0.0
	if flashing():
		_shade("flash", Color(1, 1, 1, 1))
	elif tint.a > 0.0:
		_shade("flash", tint)
	else:
		_shade("flash", Color(light, 0.12 * _crouch))
	_shade("heat", maxf(_crouch, _kick))
	var step := sin(_stride) * _walk
	var c := _crouch
	var k := _swing
	for p: String in _parts:
		var node: Node3D = _parts[p]
		var rest: Vector3 = _rest[p]
		var side := signf(rest.x) if absf(rest.x) > 0.001 else 1.0
		if p == "hull":
			var bob := absf(step) * 0.04 * _size + (sin(_time * 2.5) * 0.06 if floats else sin(_time * 2.0) * 0.01) * _size
			_pose(p, Vector3(sin(_time * 70.0) * 0.012 * c, bob - 0.06 * c * _size + 0.04 * _recover * _size, -0.08 * _kick * _size - 0.16 * _recover * _size), Vector3(0.08 * _walk - 0.08 * c + 0.1 * _kick - 0.38 * _recover, twirl, step * 0.03))
		elif p.begins_with("leg") or p.begins_with("shedleg"):
			var tail := p.trim_prefix("shed").trim_prefix("leg")
			if tail.begins_with("_"):
				var s := step * (1.0 if tail == "_l" else -1.0)
				_pose(p, Vector3(0, maxf(s, 0.0) * 0.06 * _size, -0.08 * _recover * _size), Vector3(-s * 0.45 + 0.25 * _recover, 0, side * 0.28 * _recover))
			else:
				var i := int(tail)
				var s := sin(_stride * 1.6 + (i % 2) * PI + (i / 2) * PI * 0.8) * _walk
				_pose(p, Vector3(side * 0.06 * _recover * _size, maxf(s, 0.0) * 0.08 * _size, 0), Vector3(0, s * 0.3, maxf(cos(_stride * 1.6 + (i % 2) * PI), 0.0) * 0.15 * side * _walk + side * 0.35 * _recover))
		elif p.begins_with("pod"):
			var bob := sin(_time * 4.0 + side) * 0.03
			_pose(p, Vector3(side * 0.04 * c + side * 0.22 * _recover, bob + 0.06 * _recover, 0.06 * k - 0.08 * _recover), Vector3(0.12 * c + 0.2 * k - 0.45 * _recover, 0.0, side * 0.08 * sin(_time * 3.0) + side * 0.55 * _recover))
		elif p.begins_with("arm"):
			var lag := 1.0 if side < 0 else 0.75
			_pose(p, Vector3(side * 0.18 * _recover * _size, 0.08 * _recover * _size, 0.1 * k * _size - 0.06 * _recover * _size), Vector3(-1.0 * c * lag + 0.35 * k + step * 0.15 * side + sin(_time * 2.0 + side) * 0.04 + 0.85 * _recover, -side * 0.3 * k - side * 0.7 * _recover, side * 0.15 * c + side * 0.7 * _recover))
		elif p == "gun":
			var sink := (1.0 - _open) * 0.55 if kind == "vault-turret" else 0.0
			_pose(p, Vector3(0, -sink, -0.12 * _kick * _size), Vector3(-0.08 * _kick, 0, 0))
		elif p.begins_with("hatch"):
			_pose(p, Vector3(0, -0.5, 0), Vector3(0, 0, -side * 1.9 * _open))
		elif p.begins_with("open"):
			_pose(p, Vector3.ZERO, Vector3(0, -side * 1.2 * (1.0 - _open), 0))
		elif p == "spinz":
			node.rotation.z = _whirl * 3.0
		elif p.begins_with("spinx"):
			node.rotation.x = _whirl * 1.5 + _stride
		elif p.begins_with("spin"):
			node.rotation.y = _whirl * (-2.2 if p == "spin2" else 1.6)
		elif p.begins_with("reel"):
			node.rotation.x = lerp_angle(node.rotation.x, _time * (14.0 + int(p.right(1)) * 3.0) if c > 0.05 else snappedf(node.rotation.x, PI / 3.0), 0.5)
		elif p == "wheel":
			node.rotation.x += delta * speed * 2.8
		elif p == "tail":
			node.rotation.y = sin(_time * 7.0) * 0.35
		elif p.begins_with("fin"):
			node.rotation.z = sin(_time * 6.0) * 0.35 * side
		elif p.begins_with("jaw"):
			var out := Vector2(rest.x, rest.y).normalized()
			var gape := 0.1 + sin(_time * 4.0) * 0.08 + 0.5 * maxf(c, _kick) + 0.55 * _recover
			node.basis = Basis(Vector3(-out.y, out.x, 0), gape)
		elif p == "lift":
			_pose(p, Vector3(0, 0.4 * c + absf(step) * 0.03, 0), Vector3.ZERO)
		elif p == "tip":
			node.rotation.x = -0.5 * maxf(c, _kick)
		elif p == "crane":
			node.rotation.y = sin(_time * 0.8) * 0.4 + c * 0.5
		elif p in ["head5", "head6"]:
			pass
		elif p.begins_with("head") or p.begins_with("p2head"):
			var i := int(p.trim_prefix("p2").trim_prefix("head"))
			node.rotation.y = sin(_time * 1.5 + i * 0.7) * 0.28
			node.rotation.x = sin(_time * 2.1 + i) * 0.1 + 0.15 * k
	if _plant_enemy(kind):
		_plant_motion(step, c, k)
		_flicker(delta)
