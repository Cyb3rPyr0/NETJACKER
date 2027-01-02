extends RefCounted
## Shared building blocks for the later floors. Each floor's own look lives in themes/<id>.gd:
## its palette, walkway, floor tiles, furniture groups and the dressing of its special rooms.

const Props := preload("res://scripts/render/test_prop_models.gd")
const Path := preload("res://scripts/render/env/env_path.gd")
const PANEL: Shader = preload("res://scripts/render/env/env_theme_panel.gdshader")
const FLOOR: Shader = preload("res://scripts/render/env/env_theme_floor.gdshader")
const LOOKS: Dictionary = Props.Later.FLOORS
## The hideout and its side rooms share this kit but are not floors of a run.
const HOMES: Dictionary = Props.Later.HOMES
const LAMP := 28
const INK := 29
const TOP := 0.008

static var _meshes: Dictionary = {}
## Set while a boss arena with walls of its own is being built.
static var arena := ""
static var _floors: Dictionary = {}

static func has(biome: String) -> bool:
	return LOOKS.has(biome) or HOMES.has(biome)

static func look(biome: String) -> Dictionary:
	return HOMES[biome].LOOK if HOMES.has(biome) else LOOKS[biome].LOOK

static func palette(biome: String) -> PackedColorArray:
	var tones := PackedColorArray()
	var swap: Dictionary = HOMES[biome].TONES if HOMES.has(biome) else LOOKS[biome].TONES
	for key in Props.KIT_TONES:
		tones.append(Color(str(swap.get(key, Props.KIT_TONES[key]))))
	return tones

# Walls, borders and doors

static func material(biome: String) -> ShaderMaterial:
	var paint := ShaderMaterial.new()
	paint.shader = PANEL
	paint.set_shader_parameter("palette", palette(biome))
	var l := look(biome)
	paint.set_shader_parameter("chase", Props.KIT_TONES.keys().find(l.get("chase", "")))
	paint.set_shader_parameter("view", l.get("view", 0))
	paint.set_shader_parameter("rush", Props.KIT_TONES.keys().find(l.get("rush", "")))
	paint.set_shader_parameter("wear", l.get("wear", 0.1))
	paint.set_shader_parameter("self_light", l.get("wall_light", 0.6))
	return paint

static func mesh(biome: String, part: String, lit: bool = true) -> ArrayMesh:
	if arena != "" and part.begins_with("wall-"):
		part = arena + part
	var key := "%s-%s-%s" % [biome, part, lit]
	if EnvPanels.standard_door_stem(part):
		key += "-rim"
	if not _meshes.has(key):
		_meshes[key] = _build(biome, part, lit)
	return _meshes[key]

static func _build(biome: String, part: String, lit: bool) -> ArrayMesh:
	var packed := load("res://assets/models/panels/themes/%s-%s.glb" % [biome, part]) as PackedScene
	if packed == null:
		return ArrayMesh.new()
	var scene: Node = packed.instantiate()
	var source: Mesh = (scene.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	var face := Vector3.UP if part.begins_with("edge") else Vector3.BACK
	var off: int = Props.KIT_TONES.keys().find(look(biome).get("lamp_off", "dark"))
	var rush: int = Props.KIT_TONES.keys().find(look(biome).get("rush", ""))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for surface in source.get_surface_count():
		var arrays: Array = source.surface_get_arrays(surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
		var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var inked := PackedInt32Array()
		for i in range(0, index.size(), 3):
			var slot := int(uv[index[i]].x)
			var a: Vector3 = points[index[i]]
			var flat: Vector3 = (points[index[i + 2]] - a).cross(points[index[i + 1]] - a).normalized()
			var glows := slot == LAMP or (slot >= 12 and slot <= 16)
			if slot != INK and not glows and slot != rush:
				inked.append_array([index[i], index[i + 1], index[i + 2]])
			if face == Vector3.UP and flat.y < -0.5:
				continue
			if slot == LAMP and not lit:
				slot = off
			var rim: bool = EnvPanels.standard_door_stem(part) and slot != INK
			st.set_color(Color8(slot * 8, 255 if rim or uv[index[i]].y > 0.5 else 0, 0))
			st.set_normal(flat)
			for j in 3:
				st.add_vertex(points[index[i + j]])
		if not inked.is_empty() and not part.ends_with("corner"):
			var ink := SurfaceTool.new()
			ink.begin(Mesh.PRIMITIVE_TRIANGLES)
			var ink_w: float = EnvPanels.DOOR_INK_WIDTH if EnvPanels.standard_door_stem(part) else 0.016
			EnvPanels._ink(ink, points, normals, inked, face, ink_w)
			var lines: Array = ink.commit_to_arrays()
			if lines.size() > 0 and lines[Mesh.ARRAY_VERTEX] != null:
				st.set_color(Color8(INK * 8, 0, 0))
				st.set_normal(face)
				for p: Vector3 in lines[Mesh.ARRAY_VERTEX]:
					st.add_vertex(p)
	scene.free()
	return st.commit()

# Floors

static func plan(biome: String, theme: String, outline: PackedVector2Array, doors: Array, middle: Vector2, seed_value: int) -> void:
	var l := look(biome)
	var walk: Dictionary = l.walk
	Path.clear()
	if theme == biome:
		pass # Combat and clinic fight keep the atlas floor; clinic guides live in env_tiles, not Path.
	elif theme in EnvShapes.SPECIAL:
		pass # No door spokes, hub medallion, or plaza walkway overlay on special rooms.

static func _quiet_walk(paint: ShaderMaterial, look: Dictionary) -> void:
	var quiet := PackedVector4Array()
	quiet.resize(Path.MOST)
	paint.set_shader_parameter("runs", quiet)
	paint.set_shader_parameter("run_count", 0)
	paint.set_shader_parameter("half_width", float(look.walk.get("half", 1.2)))
	paint.set_shader_parameter("hub", Vector4.ZERO)
	paint.set_shader_parameter("plaza", Vector4.ZERO)
	paint.set_shader_parameter("chase", 0.0)
	paint.set_shader_parameter("lane", 0.0)
	paint.set_shader_parameter("scroll", Vector2.ZERO)

static func floor_build(root: Node3D, biome: String, theme: String, outline: PackedVector2Array, fittings: Array, seed_value: int) -> void:
	var l := look(biome)
	if l.has("painting"):
		_painted(root, biome, outline, l.painting)
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 31 + 977
	var bounds := Rect2(outline[0], Vector2.ZERO)
	for p in outline:
		bounds = bounds.expand(p)
	var count := Vector2i((bounds.size / EnvPanels.TILE).round())
	var step := Vector2(bounds.size.x / count.x, bounds.size.y / count.y)
	var cells: Dictionary = {}
	var whole: Dictionary = {}
	for x in count.x:
		for y in count.y:
			var at := bounds.position + (Vector2(x, y) + Vector2(0.5, 0.5)) * step
			var inside := 0
			for c in [Vector2(-0.48, -0.48), Vector2(0.48, -0.48), Vector2(0.48, 0.48), Vector2(-0.48, 0.48)]:
				if Geometry2D.is_point_in_polygon(at + c * step, outline):
					inside += 1
			if inside > 0:
				cells[Vector2i(x, y)] = at
				if inside == 4:
					whole[Vector2i(x, y)] = true
	var laid: Dictionary = {}
	var zones: Dictionary = l.zones
	for kind in zones:
		var zone: Array = zones[kind]
		for f in fittings:
			if f.kind != kind and f.kind != biome + "-" + kind:
				continue
			var front := Vector2(sin(f.turn), cos(f.turn))
			var quarter: int = posmod(roundi(f.turn / (PI * 0.5)), 4) if l.get("turn_zones", true) else 0
			var reach: float = zone[1]
			var all_round: bool = zone.size() > 2 and zone[2]
			for cell in cells:
				if laid.has(cell):
					continue
				var off: Vector2 = cells[cell] - f.at
				var along: float = absf(off.dot(Vector2(front.y, -front.x)))
				var out: float = off.dot(front)
				var h: Vector2 = f.size * 0.5
				if along < h.x + (reach if all_round else 0.7) and out < h.y + reach and out > -(h.y + (reach if all_round else 1.0)):
					laid[cell] = [zone[0][rng.randi_range(0, zone[0].size() - 1)], quarter]
	# A border course along the walls.
	var rim: int = l.get("rims", {}).get(theme, l.get("rim", -1))
	if rim >= 0:
		for cell in cells:
			if not laid.has(cell) and EnvShapes.wall_distance(outline, cells[cell]) < 1.6:
				laid[cell] = [rim, 0]
	var patches: Array = EnvFloor._shuffled(l.get("patches", []), rng) if theme == biome else []
	var made := 0
	for cell in EnvFloor._shuffled(whole.keys(), rng):
		if patches.is_empty() or made >= clampi(cells.size() / 45, 1, 4):
			break
		var span := Vector2i(rng.randi_range(2, 3), 2)
		var block: Array[Vector2i] = []
		for x in span.x:
			for y in span.y:
				var c: Vector2i = cell + Vector2i(x, y)
				if whole.has(c) and not laid.has(c):
					block.append(c)
		if block.size() == span.x * span.y:
			for c in block:
				laid[c] = [patches[made % patches.size()], 0]
			made += 1
	var base: Array = l.get("rooms", {}).get(theme, l.base)
	var paint := _floor_paint(biome).duplicate() as ShaderMaterial
	Path.clear()
	_quiet_walk(paint, l)
	var chunks: Dictionary = {}
	var spin: bool = l.get("spin", false)
	for cell in cells:
		if not laid.has(cell):
			laid[cell] = [EnvRoom.Tiles._weighted(base, rng), rng.randi_range(0, 3) if spin else 0]
		var key := Vector2i(cell.x / 4, cell.y / 4)
		if not chunks.has(key):
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			chunks[key] = st
		EnvRoom.Tiles._tile(chunks[key], cells[cell], step, laid[cell][0], laid[cell][1], rng.randf_range(0.97, 1.03), outline, whole.has(cell))
	for key in chunks:
		var drawn := MeshInstance3D.new()
		drawn.mesh = (chunks[key] as SurfaceTool).commit()
		drawn.material_override = paint
		root.add_child(drawn)

## One painting stretched over the whole room.
static func _painted(root: Node3D, biome: String, outline: PackedVector2Array, area: Rect2) -> void:
	if not _floors.has(biome):
		var paint := ShaderMaterial.new()
		paint.shader = FLOOR
		paint.set_shader_parameter("atlas", load("res://assets/textures/%s-floor.webp" % biome))
		paint.set_shader_parameter("gain", look(biome).get("gain", 1.0))
		paint.set_shader_parameter("lane", look(biome).get("lane", 1.6))
		paint.set_shader_parameter("ripple", look(biome).get("ripple", Vector3.ZERO))
		_floors[biome] = paint
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var index := Geometry2D.triangulate_polygon(outline)
	for i in range(0, index.size(), 3):
		var tri: Array[Vector2] = [outline[index[i]], outline[index[i + 1]], outline[index[i + 2]]]
		if (tri[1] - tri[0]).cross(tri[2] - tri[0]) < 0.0:
			tri.reverse()
		for p in tri:
			EnvRoom.Tiles._put(st, p, TOP, (p - area.position) / area.size, Color(0.5, 0.0, 0.0))
	var drawn := MeshInstance3D.new()
	drawn.mesh = st.commit()
	drawn.material_override = _floors[biome]
	root.add_child(drawn)

static func _floor_paint(biome: String) -> ShaderMaterial:
	if not _floors.has(biome):
		var paint := ShaderMaterial.new()
		paint.shader = FLOOR
		paint.set_shader_parameter("atlas", load("res://assets/textures/%s-floor.webp" % biome))
		paint.set_shader_parameter("walk", load("res://assets/textures/%s-walk.webp" % biome))
		paint.set_shader_parameter("gain", look(biome).get("gain", 1.0))
		_floors[biome] = paint
	return _floors[biome]

## Light spilling from the furniture that glows.
static func glows(biome: String, most: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var table: Dictionary = look(biome).get("glows", {})
	var spots: Array[Vector2] = []
	for kind in table:
		for f in EnvBiome.fittings:
			if (f.kind != kind and f.kind != biome + "-" + kind) or out.size() >= most:
				continue
			var g: Array = table[kind]
			var at: Vector2 = f.at + Vector2(sin(f.turn), cos(f.turn)) * float(g[1])
			if spots.any(func(o: Vector2) -> bool: return o.distance_to(at) < 3.5):
				continue
			spots.append(at)
			out.append({"at": Vector3(at.x, 2.8, at.y), "kind": {"energy": g[2] if g.size() > 2 else 1.2, "reach": 5.0}, "colour": g[0]})
	return out
