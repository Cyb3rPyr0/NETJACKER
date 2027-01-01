class_name EnvLights
extends RefCounted
## One baked light in front of every long lamp in the walls and the floor, and the mood of each floor.

const LampMap := preload("res://scripts/render/env/env_lamp_map.gd")
const WALL := {"energy": 2.0, "reach": 5.6}
const DOOR := {"energy": 1.5, "reach": 4.2}
const FLOOR := {"energy": 1.1, "reach": 3.4}
## Lamp paint and the light it throws, for each kind of room.
const COLOURS: Dictionary = {
	"fight": [Color("fba21c"), Color(1.0, 0.62, 0.3)],
	"lounge": [Color("ffc890"), Color(1.0, 0.8, 0.62)],
	"shop": [Color("ffd45a"), Color(1.0, 0.84, 0.5)],
	"item": [Color("35d6ff"), Color(0.4, 0.82, 1.0)],
	"boss": [Color("ff3a2a"), Color(1.0, 0.36, 0.26)],
	"challenge": [Color("ff7a1a"), Color(1.0, 0.55, 0.25)],
	"cache": [Color("4dff88"), Color(0.72, 1.0, 0.8)],
	"malware": [Color("39ff8a"), Color(0.25, 0.95, 0.45)],
	"factory": [Color("35d6ff"), Color(0.6, 0.85, 1.0)],
	"undercity": [Color("c4a15a"), Color(0.86, 0.7, 0.4)],
	"clinic": [Color("35d6ff"), Color(0.78, 0.92, 1.0)],
	"vault": [Color("35d6ff"), Color(0.3, 0.62, 1.0)],
}
## The mood of each floor. `baked` tints the light painted into walls, floors and props, and `edge` is how
## far it falls off toward the walls. `lamps` scales every lamp. Each light is [colour, energy].
const MOODS: Dictionary = {
	# The robot factory of the tutorial: cool work light, dimmer, as if the line is tired.
	"factory": {"baked": Vector3(0.66, 0.68, 0.74), "edge": 0.36, "ambient": [Color(0.22, 0.26, 0.33), 0.50],
		"key": [Color(0.92, 0.95, 1.0), 0.38], "shade": 0.9, "fill": [Color(0.75, 0.88, 1.0), 0.90], "lamps": 0.86, "bloom": 0.36},
	# The hideout: dusky violet with warm lamps and neon.
	"lounge": {"baked": Vector3(0.94, 0.92, 1.04), "edge": 0.18, "ambient": [Color(0.28, 0.26, 0.38), 0.7],
		"key": [Color(0.96, 0.93, 1.0), 0.55], "shade": 1.0, "fill": [Color(1.0, 0.82, 0.7), 1.9], "lamps": 0.8, "bloom": 0.45},
	# Dim, sooty steel lit by hot sodium lamps and molten metal.
	"forge": {"baked": Vector3(0.66, 0.66, 0.7), "edge": 0.32, "ambient": [Color(0.24, 0.24, 0.28), 0.6],
		"key": [Color(0.95, 0.84, 0.74), 0.5], "shade": 1.0, "fill": [Color(1.0, 0.66, 0.4), 1.5], "lamps": 1.35, "bloom": 0.45},
	# Bright, even, cool white.
	"clinic": {"baked": Vector3(1.16, 1.24, 1.28), "edge": 0.08, "ambient": [Color(0.46, 0.5, 0.54), 0.9],
		"key": [Color(0.94, 0.98, 1.0), 0.62], "shade": 0.6, "fill": [Color(0.9, 0.97, 1.0), 1.2], "lamps": 0.8, "bloom": 0.3},
	# Cold and dim, lit mostly by the machines.
	"vault": {"baked": Vector3(0.84, 0.9, 0.94), "edge": 0.35, "ambient": [Color(0.22, 0.26, 0.34), 0.7],
		"key": [Color(0.88, 0.93, 1.0), 0.45], "shade": 1.0, "fill": [Color(0.7, 0.85, 1.0), 1.0], "lamps": 1.15, "bloom": 0.5},
	# Murky green gloom between pools of torchlight.
	"undercity": {"baked": Vector3(0.86, 0.94, 0.84), "edge": 0.3, "ambient": [Color(0.15, 0.16, 0.11), 0.45],
		"key": [Color(0.85, 0.88, 0.78), 0.1], "shade": 1.0, "fill": [Color(0.7, 0.75, 0.6), 0.15], "lamps": 1.0, "bloom": 0.45},
}
## Special rooms shift their floor's mood: a tint and a lift.
const SHIFTS: Dictionary = {
	"shop": [Vector3(1.06, 1.0, 0.92), 1.2],
	"item": [Vector3(0.94, 1.02, 1.08), 1.15],
	"boss": [Vector3(1.1, 0.9, 0.88), 1.05],
	"challenge": [Vector3(1.08, 0.95, 0.92), 1.08],
	"cache": [Vector3(0.95, 1.05, 0.97), 1.1],
	"malware": [Vector3(0.82, 1.08, 0.88), 0.92],
}
const LAVA_GLOW := {"energy": 0.9, "reach": 3.6}
const RACK_GLOW := {"energy": 1.0, "reach": 3.8}
## Burn barrels out on the Undercity floor.
const CAMP_GLOW := {"energy": 4.5, "reach": 10.0}
## Most extra glows from lava or machines in one room.
const MOST_GLOWS := 6
## The `room_light` last given to the shaders, so a cutscene can put it back.
static var shown := Vector4(1, 1, 1, 0)
## Assembly spaces dip their lamps now and then. Other floors stay at 1.
static var faltering := false
## Scales lights added after the room is built, so extras match the dimmer line.
static var lamp_gain := 1.0
## Key and ambient as built, before a flicker dip.
static var key_rest := 0.5
static var amb_rest := 0.7
static var flicker := 1.0
## Seconds the current assembly room has been lit. Flicker follows this, not the wall clock.
static var clock := 0.0
## Shifts the dip schedule so each assembly room does not share the same timing.
static var room_seed := 0.0

## A room off the hideout with light of its own.
static func own_home(biome: String) -> bool:
	return biome != "hub" and EnvPanels.Later.HOMES.has(biome)

static func colours(theme: String) -> Array:
	return EnvPanels.Later.LOOKS[theme].LAMP if EnvPanels.Later.has(theme) else COLOURS[theme]

## `lamps` holds {at, kind} for every lit piece, and `theme` when it does not match the room.
static func build(parent: Node3D, lamps: Array[Dictionary], theme: String, biome: String = "forge", outline: PackedVector2Array = PackedVector2Array()) -> void:
	var root := Node3D.new()
	root.name = "EnvLights"
	parent.add_child(root)
	var mood: Dictionary = MOODS.get(theme if theme in ["lounge", "factory"] else biome, MOODS.lounge)
	var tint: Color = colours(theme)[1]
	if theme != "lounge" and EnvPanels.Later.has(biome):
		mood = EnvPanels.Later.LOOKS[biome].MOOD
	elif own_home(biome):
		mood = EnvPanels.Later.HOMES[biome].MOOD
		tint = EnvPanels.Later.HOMES[biome].LAMP[1]
	faltering = theme == "factory" or biome in ["plant", "armoury", "archive"]
	lamp_gain = mood.lamps / 1.1 if faltering else 1.0
	flicker = 1.0
	clock = 0.0
	room_seed = 0.0
	if faltering:
		room_seed = 3.17 + float(absi(hash("%s:%s" % [theme, biome])) % 53) * 0.41
	var all: Array[Dictionary] = lamps.duplicate()
	if theme != "lounge":
		# First, so lower light settings keep them.
		if biome == "undercity":
			all = _glows(biome)
			all.append_array(lamps)
		else:
			all.append_array(_glows(biome))
	var map := LampMap.new()
	map.name = "LampMap"
	for lamp in all:
		var kind: Dictionary = lamp.kind
		var colour: Color = colours(lamp.theme)[1] if lamp.get("theme", "") != "" else tint
		var energy: float = kind.energy * mood.lamps
		var reach: float = kind.reach
		if lamp.has("colour"):
			colour = lamp.colour
		elif theme == "undercity" and lamp.at.y > 1.4:
			colour = Color(1.0, 0.58, 0.24)
			energy = 4.2
			reach = 8.5
			_sconce(root, lamp.at)
		map.add(lamp.at, colour, energy, reach)
	root.add_child(map)
	var baked: Vector3 = mood.baked
	var lift := 1.0
	var key_energy: float = mood.key[1]
	var ambient: float = mood.ambient[1]
	var fill: float = mood.fill[1]
	if SHIFTS.has(theme):
		baked *= SHIFTS[theme][0]
		# The Clinic is bright already.
		lift = 1.0 if biome == "clinic" else SHIFTS[theme][1]
		if biome == "undercity":
			# These rooms have no torches, so more of their light is general.
			key_energy = 0.36
			ambient = 0.6
			fill = 1.2
			lift *= 0.85
	baked *= lift
	var box := Rect2(-Vector2.ONE * 10.0, Vector2.ONE * 20.0)
	if not outline.is_empty():
		box = Rect2(outline[0], Vector2.ZERO)
		for p in outline:
			box = box.expand(p)
	shown = Vector4(baked.x, baked.y, baked.z, mood.edge)
	RenderingServer.global_shader_parameter_set("room_light", shown)
	RenderingServer.global_shader_parameter_set("room_box", Vector4(box.get_center().x, box.get_center().y, box.size.x * 0.5, box.size.y * 0.5))
	var world := root.get_viewport().get_world_3d()
	if world != null and world.environment != null:
		world.environment.ambient_light_energy = ambient
		world.environment.ambient_light_color = mood.ambient[0]
		world.environment.glow_intensity = mood.bloom
	var key := parent.get_node_or_null("KeyLight") as DirectionalLight3D
	if key != null:
		key.light_color = mood.key[0]
		key.light_energy = key_energy
		key.shadow_opacity = mood.shade
		key_rest = key_energy
	amb_rest = ambient
	var glow := parent.get_node_or_null("FillLight") as OmniLight3D
	if glow != null:
		glow.light_energy = fill
		glow.light_color = Color(1.0, 0.72, 0.42) if biome == "undercity" and SHIFTS.has(theme) else mood.fill[0]
		glow.visible = false
		map.add(glow.position, glow.light_color, glow.light_energy, glow.omni_range, false)

## Adds a fixed light to the room's baked lamps.
static func extra(parent: Node, at: Vector3, colour: Color, energy: float, reach: float) -> void:
	var map := parent.get_node_or_null("EnvLights/LampMap")
	if map != null:
		map.add(at, colour, energy * lamp_gain, reach, false)

## A tired lamp easing down and back. Slow, rare, never a strobe.
static func falter(t: float) -> float:
	if not faltering:
		flicker = 1.0
		return 1.0
	var window := 18.0
	var slot := floorf(t / window)
	var u := t - slot * window
	var salt := slot + room_seed
	var roll := fposmod(sin(salt * 17.13 + 2.4) * 43758.5453, 1.0)
	var dip := 0.0
	# Most stretches stay steady. A dip eases down and back over several seconds.
	if roll >= 0.42:
		var start := 5.0 + fposmod(sin(salt * 9.7) * 23421.631, 1.0) * 7.0
		var dur := 4.0
		if u >= start and u < start + dur:
			var k := (u - start) / dur
			var ease := sin(k * PI)
			dip = ease * ease * (0.08 + 0.025 * roll)
	flicker = clampf(1.0 - dip, 0.89, 1.0)
	return flicker

static func bake(parent: Node) -> void:
	var map := parent.get_node_or_null("EnvLights/LampMap")
	if map != null:
		var live: RefCounted = preload("res://scripts/autoload/graphics.gd").live
		map.bake(live.values.lights if live != null else 2)

## Light spilling from the lava under the Forge floor and from the vault's machines.
static func _glows(biome: String) -> Array[Dictionary]:
	if EnvPanels.Later.has(biome):
		return EnvPanels.Later.glows(biome, MOST_GLOWS)
	var glows: Array[Dictionary] = []
	var spots: Array[Vector2] = []
	var from: Array[Vector2] = []
	var height := 0.8
	var kind := LAVA_GLOW
	var colour := Color(1.0, 0.42, 0.12)
	if biome == "forge":
		from = EnvFloor.tube_cells
	elif biome == "vault":
		height = 1.3
		kind = RACK_GLOW
		colour = Color(0.35, 0.8, 1.0)
		for fit in EnvBiome.fittings:
			if fit.kind in ["row", "server", "console", "cooler"]:
				from.append((fit.at as Vector2) + Vector2(sin(fit.turn), cos(fit.turn)) * 1.1)
	elif biome == "undercity":
		for fit in EnvBiome.fittings:
			if fit.kind == "firebarrel":
				glows.append({"at": Vector3(fit.at.x, 2.4, fit.at.y), "kind": CAMP_GLOW, "colour": Color(1.0, 0.56, 0.22)})
		return glows
	var gap := 6.0 if biome == "forge" else 3.0
	var stride := maxi(1, from.size() / (MOST_GLOWS * 2))
	for i in range(stride / 2, from.size(), stride):
		var at: Vector2 = from[i]
		if spots.size() >= MOST_GLOWS:
			break
		if spots.any(func(o: Vector2) -> bool: return o.distance_to(at) < gap):
			continue
		spots.append(at)
		glows.append({"at": Vector3(at.x, height, at.y), "kind": kind, "colour": colour})
	return glows

const FLAME: Shader = preload("res://scripts/render/env/env_flame.gdshader")
static var _flame_mesh: ArrayMesh

## Two crossed cards, wide at the bottom and pointed at the top.
static func _flame_cards() -> ArrayMesh:
	if _flame_mesh != null:
		return _flame_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for turn in [0.0, PI * 0.5]:
		var basis := Basis(Vector3.UP, turn)
		var rows: Array = [[-0.05, 0.16], [0.18, 0.20], [0.42, 0.12], [0.62, 0.02]]
		for i in rows.size() - 1:
			var y0: float = rows[i][0]
			var y1: float = rows[i + 1][0]
			var w0: float = rows[i][1]
			var w1: float = rows[i + 1][1]
			var v0 := (y0 + 0.05) / 0.67
			var v1 := (y1 + 0.05) / 0.67
			var a: Vector3 = basis * Vector3(-w0, y0, 0.0)
			var b: Vector3 = basis * Vector3(w0, y0, 0.0)
			var c: Vector3 = basis * Vector3(w1, y1, 0.0)
			var d: Vector3 = basis * Vector3(-w1, y1, 0.0)
			for point in [[a, Vector2(0, v0)], [b, Vector2(1, v0)], [c, Vector2(1, v1)], [a, Vector2(0, v0)], [c, Vector2(1, v1)], [d, Vector2(0, v1)]]:
				st.set_uv(point[1])
				st.set_normal(Vector3.UP)
				st.add_vertex(point[0])
	_flame_mesh = st.commit()
	return _flame_mesh

static func _sconce(root: Node3D, at: Vector3) -> void:
	var packed: PackedScene = preload("res://scripts/render/mesh_join.gd").scene("res://assets/models/props/torch-sconce.glb")
	var model: Node3D = packed.instantiate() as Node3D
	# The cone in the model is only a marker. The real flame is the animated cards.
	var marker := model.find_child("flame", true, false) as MeshInstance3D
	if marker != null:
		marker.visible = false
	EnvBiome._panel_paint(model)
	model.position = at
	# The bracket was built pointing toward local -Z after the Y-up export.
	var flat := Vector3(at.x, 0.0, at.z)
	if flat.length() > 0.1:
		model.rotation.y = atan2(flat.x, flat.z)
	model.scale = Vector3.ONE * 1.45
	flame(model, Vector3.ZERO, 1.0, at)
	root.add_child(model)

## Animated fire, as in a sconce or a brazier.
static func flame(parent: Node3D, at: Vector3, size: float = 1.0, seed_at: Vector3 = Vector3.INF) -> void:
	if seed_at == Vector3.INF:
		seed_at = at
	var fire := MeshInstance3D.new()
	fire.name = "flame"
	fire.mesh = _flame_cards()
	fire.position = at
	fire.scale = Vector3.ONE * size
	var paint := ShaderMaterial.new()
	paint.shader = FLAME
	paint.set_shader_parameter("seed", seed_at.x * 0.7 + seed_at.z * 1.3)
	fire.material_override = paint
	fire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(fire)
