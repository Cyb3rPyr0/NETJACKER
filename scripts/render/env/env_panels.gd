class_name EnvPanels
extends RefCounted
## The grey floor and wall panel models, ready to be laid out as a room.
## Each model becomes one surface so a whole room of panels stays cheap to draw.

const SHADER: Shader = preload("res://scripts/render/env/env_panel.gdshader")
const WALL_SHADER: Shader = preload("res://scripts/render/env/env_wall_panel.gdshader")
const UNDERCITY: Shader = preload("res://scripts/render/env/env_undercity.gdshader")
const STONE: Texture2D = preload("res://assets/textures/undercity-slab.webp")
const PANEL_TEX: Texture2D = preload("res://assets/textures/undercity-panel.webp")
const WATER_TEX: Texture2D = preload("res://assets/textures/undercity-sewage.webp")
const GRATE_TEX: Texture2D = preload("res://assets/textures/undercity-grate.webp")
const Toon := preload("res://scripts/render/test_toon.gd")
const Later := preload("res://scripts/render/env/env_theme.gd")
const DIR := "res://assets/models/panels/"

## Size the models were built to, in metres.
const TILE := 2.0
const WALL_HEIGHT := 2.4
const WALL_THICK := 0.16
const DOOR_OPENING := 1.1
const DOOR_HEIGHT := 2.08
## Matches test_room; used so the lifted leaf is not shader-clipped.
const DOOR_LIFT := 2.12
## Drops a floor tile so its raised plates sit level with the ground.
const FLOOR_DROP := 0.092
const FLOOR_THICK := 0.08
## The dark backing of a doorway sits this far behind the wall.
const VOID_DEPTH := 0.5

const PAINTS: Array[String] = ["polymer", "gun", "gunlight", "metal", "dark", "ink", "black", "orange", "water"]
const INK := 5
const INK_WIDTH := 0.02
## Standard door leaves (a/b) get a heavier ink line so they read in combat rooms.
const DOOR_INK_WIDTH := 0.034
const INK_DROP := 0.005
## Trim is grown by this much, so it never flickers against the slab it sits on.
const TRIM_LIFT := 0.003
const CHUNK := 8.0
const LAMP := 7
## Paint of a lamp that is switched off.
const LAMP_OFF := 4
## Side of an octagon next to its width.
const OCTAGON_SIDE := 0.414

## Plainer Forge floor tiles: the frame of a modelled tile with these plates inside, as [x, z, width, depth].
const PLAIN: Dictionary = {
	"plain": [[0.0, 0.0, 1.56, 1.56]],
	"split": [[-0.41, 0.0, 0.74, 1.56], [0.41, 0.0, 0.74, 1.56]],
	"quad": [[-0.41, -0.41, 0.74, 0.74], [0.41, -0.41, 0.74, 0.74], [-0.41, 0.41, 0.74, 0.74], [0.41, 0.41, 0.74, 0.74]],
}
## Forge tiles built on the plain ones with small details added. The letter picks the detail.
const DETAILED: Dictionary = {
	"plain-hatch": "plain", "plain-tread": "plain", "plain-seam": "plain",
	"plain-patch": "plain", "plain-mark": "plain", "plain-handle": "plain",
	"split-handle": "split",
	"quad-bolts": "quad", "quad-hatch": "quad",
	"lamp": "plain",
}
const DETAIL_Y := 0.0955
## How far Forge floor tones are pulled toward the middle grey, so the floor sits behind the props.
const CALM := 0.25
const CALM_INK := 0.016

static var _meshes: Dictionary = {}
static var _calm: ShaderMaterial
static var _paint: ShaderMaterial
## Active floor look. The Forge keeps the grey panels.
static var biome: String = "forge"

static func use_biome(id: String) -> void:
	if biome == id and _paint != null:
		return
	biome = id
	_paint = null
	_calm = null

## Softer paint for Forge floor tiles.
static func floor_material() -> ShaderMaterial:
	if biome != "forge":
		return material()
	if _calm == null:
		_calm = material().duplicate() as ShaderMaterial
		# Floors keep receiving shadows. The wall paint does not.
		_calm.shader = SHADER
		var tones: PackedColorArray = (_calm.get_shader_parameter("tones") as PackedColorArray).duplicate()
		var mid: Color = tones[4 + 2].lerp(tones[2], 0.5)
		for i in tones.size():
			if i / 4 != LAMP:
				tones[i] = tones[i].lerp(mid, CALM * (0.6 if i / 4 == INK else 1.0))
		# Forge floors hold no water, so that paint marks worn safety stripes.
		for i in 4:
			tones[32 + i] = Color("4a3c22")
		_calm.set_shader_parameter("tones", tones)
	return _calm

static func material() -> ShaderMaterial:
	if _paint == null and Later.has(biome):
		_paint = Later.material(biome)
	if _paint == null:
		var tones := PackedColorArray()
		var palette: Dictionary = EnvBiome.tones(biome)
		for key in PAINTS:
			var row: Array = palette[key] if palette.has(key) else Toon.GREYS[key]
			for tone in row:
				tones.append(Color(str(tone)))
		_paint = ShaderMaterial.new()
		_paint.shader = UNDERCITY if biome == "undercity" else (WALL_SHADER if biome == "forge" else SHADER)
		_paint.set_shader_parameter("tones", tones)
		if biome == "undercity":
			_paint.set_shader_parameter("stone", STONE)
			_paint.set_shader_parameter("panel", PANEL_TEX)
			_paint.set_shader_parameter("water", WATER_TEX)
			_paint.set_shader_parameter("grate", GRATE_TEX)
	return _paint

## Lines the Undercity stone slabs up with the room's floor grid.
static func set_grid(corner: Vector2) -> void:
	if biome == "undercity":
		material().set_shader_parameter("grid", corner)

## Sets the colour of every lamp in the room.
static func set_lamps(colour: Color) -> void:
	material().set_shader_parameter("lamp", colour)
	if biome == "forge":
		floor_material().set_shader_parameter("lamp", colour)

static func floor_mesh(id: String, lit: bool = false) -> ArrayMesh:
	if biome != "forge" and EnvBiome.TONES.has(biome):
		return EnvBiome.floor_mesh(biome, id, lit)
	if DETAILED.has(id):
		if not _meshes.has(id):
			_meshes[id] = _detailed(id)
		return _meshes[id]
	if PLAIN.has(id):
		if not _meshes.has(id):
			_meshes[id] = _plain(PLAIN[id])
		return _meshes[id]
	return _mesh("floor-" + id, Vector3.UP, lit)

static func _plain(plates: Array) -> ArrayMesh:
	return _plain_into(plates).commit()

static func _plain_into(plates: Array) -> SurfaceTool:
	var st := _build_into("floor-i", Vector3.UP, false, true)
	for plate in plates:
		var at := Vector3(plate[0], 0.087, plate[1])
		var size := Vector3(plate[2], 0.012, plate[3])
		_box(st, at, size, Basis.IDENTITY, 1, false)
		_box(st, at - Vector3(0, INK_DROP * 1.5, 0), size + Vector3(CALM_INK * 2.0, 0, CALM_INK * 2.0), Basis.IDENTITY, INK, false)
		if plates.size() == 1:
			for corner in [Vector3(1, 0, 1), Vector3(1, 0, -1), Vector3(-1, 0, 1), Vector3(-1, 0, -1)]:
				_box(st, corner * 0.66 + Vector3(0, 0.096, 0), Vector3(0.05, 0.008, 0.05), Basis.IDENTITY, 2, false)
	return st

static func _detailed(id: String) -> ArrayMesh:
	var st := _plain_into(PLAIN[DETAILED[id]])
	var y := DETAIL_Y
	match id:
		"plain-hatch":
			_inset(st, Vector2(0.18, -0.12), Vector2(0.3, 0.26), 3)
			_flat(st, Vector2(0.18, 0.06), Vector2(0.1, 0.025), y + 0.004, INK)
			for s in [-1.0, 1.0]:
				_flat(st, Vector2(0.18 + s * 0.16, -0.38), Vector2(0.06, 0.03), y + 0.004, 2)
		"plain-tread":
			for i in 5:
				for j in 5:
					var c := Vector2((i - 2) * 0.2, (j - 2) * 0.2)
					_bar(st, c, 0.07, 0.018, PI * (0.25 if (i + j) % 2 == 0 else -0.25), y, 3)
		"plain-seam":
			_seam(st, Vector2(0.0, -0.3), Vector2(0.78, 0.012))
			_seam(st, Vector2(0.25, 0.24), Vector2(0.012, 0.54))
			for i in 4:
				_flat(st, Vector2(-0.5 + i * 0.2, -0.2), Vector2(0.022, 0.022), y, 2)
			_inset(st, Vector2(0.5, 0.3), Vector2(0.12, 0.2), 0)
		"plain-patch":
			_inset(st, Vector2(-0.25, 0.2), Vector2(0.26, 0.2), 0)
			for s in [Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1), Vector2(-1, -1)]:
				_flat(st, Vector2(-0.25, 0.2) + s * Vector2(0.2, 0.14), Vector2(0.022, 0.022), y + 0.004, 2)
			_bar(st, Vector2(0.3, -0.3), 0.2, 0.01, 0.5, y, 4)
			_bar(st, Vector2(0.38, -0.18), 0.12, 0.01, 0.6, y, 4)
		"plain-mark":
			for i in 3:
				_bar(st, Vector2(-0.36 + i * 0.16, 0.5), 0.1, 0.035, 1.0, y, 8)
			_flat(st, Vector2(0.38, -0.5), Vector2(0.16, 0.025), y, 2)
			_flat(st, Vector2(0.32, -0.42), Vector2(0.1, 0.02), y, 3)
		"plain-handle":
			_ring(st, Vector2.ZERO, Vector2(0.5, 0.5), 0.012, 4)
			_inset(st, Vector2(0.0, 0.3), Vector2(0.16, 0.06), 4)
			_flat(st, Vector2(0.0, 0.3), Vector2(0.12, 0.015), y + 0.004, 2)
		"split-handle":
			for s in [-1.0, 1.0]:
				_inset(st, Vector2(s * 0.2, 0.0), Vector2(0.05, 0.16), 4)
				_seam(st, Vector2(s * 0.41, s * 0.4), Vector2(0.37, 0.012))
		"quad-bolts":
			for c in [Vector2(0.41, 0.41), Vector2(0.41, -0.41), Vector2(-0.41, 0.41), Vector2(-0.41, -0.41)]:
				for s in [-1.0, 1.0]:
					_flat(st, c + Vector2(s, s) * 0.26, Vector2(0.022, 0.022), y, 2)
			_ring(st, Vector2(0.41, -0.41), Vector2(0.16, 0.16), 0.012, 4)
		"quad-hatch":
			_inset(st, Vector2(-0.41, 0.41), Vector2(0.2, 0.2), 3)
			_flat(st, Vector2(-0.41, 0.41), Vector2(0.08, 0.02), y + 0.004, INK)
			_bar(st, Vector2(0.41, -0.41), 0.2, 0.012, PI * 0.25, y, 4)
		"lamp":
			_inset(st, Vector2(0.0, 0.56), Vector2(0.5, 0.07), 4)
			_flat(st, Vector2(0.0, 0.56), Vector2(0.44, 0.035), y + 0.004, LAMP)
			_seam(st, Vector2(0.0, 0.36), Vector2(0.78, 0.012))
			_inset(st, Vector2(-0.2, -0.2), Vector2(0.28, 0.24), 3)
			_flat(st, Vector2(-0.2, -0.04), Vector2(0.1, 0.025), y + 0.004, INK)
			for i in 3:
				_flat(st, Vector2(0.4, -0.36 + i * 0.14), Vector2(0.14, 0.025), y, 4)
	return st.commit()

static func _inset(st: SurfaceTool, c: Vector2, h: Vector2, paint: int) -> void:
	_flat(st, c, h + Vector2(0.016, 0.016), DETAIL_Y, INK)
	_flat(st, c, h, DETAIL_Y + 0.002, paint)

static func _seam(st: SurfaceTool, c: Vector2, h: Vector2) -> void:
	_flat(st, c, h, DETAIL_Y, INK)

static func _ring(st: SurfaceTool, c: Vector2, h: Vector2, w: float, paint: int) -> void:
	for s in [-1.0, 1.0]:
		_flat(st, c + Vector2(0, s * h.y), Vector2(h.x + w, w), DETAIL_Y, paint)
		_flat(st, c + Vector2(s * h.x, 0), Vector2(w, h.y), DETAIL_Y, paint)

static func _bar(st: SurfaceTool, c: Vector2, long: float, wide: float, turn: float, y: float, paint: int) -> void:
	var quad := PackedVector2Array()
	for p in [Vector2(-long, -wide), Vector2(long, -wide), Vector2(long, wide), Vector2(-long, wide)]:
		quad.append(c + (p as Vector2).rotated(turn))
	_face(st, quad, y, paint)

## Heavy plating for a line of `count` crushers: three cells wide, one cell longer than the line,
## with a striped border and a bolted bed under each crusher.
static func crusher_pad(count: int) -> ArrayMesh:
	var key := "pad-%d" % count
	if _meshes.has(key):
		return _meshes[key]
	var st := _start()
	var half := Vector2(TILE * 1.5, TILE * (count + 1) * 0.5)
	_box(st, Vector3(0, FLOOR_THICK * 0.5, 0), Vector3(half.x * 2.0, FLOOR_THICK, half.y * 2.0), Basis.IDENTITY, INK, false)
	var y := FLOOR_THICK + 0.002
	_flat(st, Vector2.ZERO, half - Vector2(0.04, 0.04), y, 4)
	# Striped border.
	var edge := half - Vector2(0.12, 0.12)
	var band := 0.3
	for k in 4:
		var turn := k * PI * 0.5
		var run: float = edge.x if k % 2 == 0 else edge.y
		var out: float = edge.y if k % 2 == 0 else edge.x
		var n := roundi(run * 2.0 / 0.5)
		var w := run * 2.0 / n
		for i in n:
			var a := -run + i * w
			var quad := PackedVector2Array()
			for p in [Vector2(a, out - band), Vector2(a + w * 0.5, out - band), Vector2(a + w * 0.5 + band, out), Vector2(a + band, out)]:
				quad.append(Vector2(minf(p.x, run), p.y).rotated(turn))
			_face(st, quad, y + 0.002, 8)
	y += 0.004
	var inner := edge - Vector2(band + 0.06, band + 0.06)
	_flat(st, Vector2.ZERO, inner + Vector2(0.04, 0.04), y, INK)
	y += 0.002
	# Plates on the 2 m grid.
	for i in 3:
		for j in count + 1:
			var lo := Vector2(-half.x + i * TILE, -half.y + j * TILE).max(-inner) + Vector2(0.03, 0.03)
			var hi := Vector2(-half.x + (i + 1) * TILE, -half.y + (j + 1) * TILE).min(inner) - Vector2(0.03, 0.03)
			var c := (lo + hi) * 0.5
			_flat(st, c, (hi - lo) * 0.5, y, 0)
			for s in [Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1), Vector2(-1, -1)]:
				_flat(st, c + s * ((hi - lo) * 0.5 - Vector2(0.1, 0.1)), Vector2(0.035, 0.035), y + 0.002, 2)
	# A bed under each crusher, with a grate at either side.
	y += 0.004
	for i in count:
		var z := (i - (count - 1) * 0.5) * TILE
		_flat(st, Vector2(0, z), Vector2(1.98, 0.97), y, INK)
		_flat(st, Vector2(0, z), Vector2(1.94, 0.93), y + 0.002, 2)
		for s in [-1.0, 1.0]:
			_flat(st, Vector2(s * 2.24, z), Vector2(0.16, 0.7), y, INK)
			_flat(st, Vector2(s * 2.24, z), Vector2(0.13, 0.67), y + 0.001, 6)
			for g in 7:
				_flat(st, Vector2(s * 2.24, z - 0.6 + g * 0.2), Vector2(0.13, 0.06), y + 0.002, 1)
	_meshes[key] = st.commit()
	return _meshes[key]

static func _flat(st: SurfaceTool, c: Vector2, h: Vector2, y: float, paint: int) -> void:
	_face(st, PackedVector2Array([c + Vector2(-h.x, -h.y), c + Vector2(h.x, -h.y), c + Vector2(h.x, h.y), c + Vector2(-h.x, h.y)]), y, paint)

static func _face(st: SurfaceTool, quad: PackedVector2Array, y: float, paint: int) -> void:
	for i in [0, 1, 2, 0, 2, 3]:
		_vertex(st, Vector3(quad[i].x, y, quad[i].y), Vector3.UP, paint)

## Floor paint with worn safety yellow in place of water, for the crusher flooring.
static func pad_material() -> ShaderMaterial:
	if not _meshes.has("pad-paint"):
		var paint := floor_material().duplicate() as ShaderMaterial
		var tones: PackedColorArray = (paint.get_shader_parameter("tones") as PackedColorArray).duplicate()
		for i in 4:
			tones[32 + i] = Color("5a4620")
		paint.set_shader_parameter("tones", tones)
		_meshes["pad-paint"] = paint
	return _meshes["pad-paint"]

static func wall_mesh(id: String, lit: bool = false) -> ArrayMesh:
	if biome != "forge" and EnvBiome.TONES.has(biome):
		return EnvBiome.wall_mesh(biome, id, lit)
	return _mesh("wall-" + id, Vector3.BACK, lit)

static func corner_mesh() -> ArrayMesh:
	if biome == "undercity":
		return EnvBiome.wall_mesh(biome, "corner", false)
	return _mesh("wall-corner", Vector3.BACK)

static func edge_mesh(id: String) -> ArrayMesh:
	if biome == "undercity":
		return EnvBiome.edge_mesh(id, EnvEdge.DEPTH)
	return _mesh("edge-" + id, Vector3.UP)

static func door_wall_mesh(id: String, lit: bool = false) -> ArrayMesh:
	if biome == "undercity":
		return EnvBiome.wall_mesh(biome, "door", lit)
	return _mesh("wall-door-" + id, Vector3.BACK, lit)

static func door_mesh(id: String) -> ArrayMesh:
	return _mesh("door-" + id, Vector3.BACK, true)

static func standard_door_stem(stem: String) -> bool:
	return stem == "door-a" or stem == "door-b"

## A door rises into the wall above it. Whatever would stick out over the top is not drawn.
static func door_material(base: ShaderMaterial) -> ShaderMaterial:
	var paint: ShaderMaterial = base.duplicate() as ShaderMaterial
	paint.set_shader_parameter("ceiling", _door_ceiling_closed())
	return paint


## Clip hidden when the leaf is lifted clear of the doorway.
static func _door_ceiling_closed() -> float:
	return WALL_HEIGHT - 0.06


static func _door_ceiling_open() -> float:
	return WALL_HEIGHT + DOOR_LIFT + DOOR_HEIGHT + 0.35


static func set_door_ceiling(paint: ShaderMaterial, open: bool) -> void:
	paint.set_shader_parameter("ceiling", _door_ceiling_open() if open else _door_ceiling_closed())

## Draws many copies of a panel. Split into chunks so each part of the room gets its own lamps.
static func scatter(root: Node3D, mesh: ArrayMesh, places: Array[Transform3D], paint: Material = null) -> void:
	var chunks: Dictionary = {}
	for place in places:
		var key := Vector2i(floori(place.origin.x / CHUNK), floori(place.origin.z / CHUNK))
		if not chunks.has(key):
			chunks[key] = []
		chunks[key].append(place)
	for key in chunks:
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = mesh
		many.instance_count = chunks[key].size()
		for i in many.instance_count:
			many.set_instance_transform(i, chunks[key][i])
		var drawn := MultiMeshInstance3D.new()
		drawn.multimesh = many
		drawn.material_override = paint if paint != null else material()
		drawn.set_meta("places", chunks[key])
		root.add_child(drawn)

static func single(mesh: ArrayMesh, place: Transform3D) -> MeshInstance3D:
	var drawn := MeshInstance3D.new()
	drawn.mesh = mesh
	drawn.material_override = material()
	drawn.transform = place
	return drawn

## Furniture made of plain boxes in the same paints. Each part is [centre, size, paint, turn],
## where turn is a yaw in degrees or a full rotation.
static func boxes(parts: Array) -> ArrayMesh:
	var st := _start()
	for part in parts:
		var turn := Basis.IDENTITY
		if part.size() > 3:
			turn = part[3] if part[3] is Basis else Basis(Vector3.UP, deg_to_rad(float(part[3])))
		_box(st, part[0], part[1], turn, PAINTS.find(part[2]), false)
		if part[2] != "orange" and part[2] != "ink":
			_box(st, part[0], (part[1] as Vector3) + Vector3.ONE * INK_WIDTH, turn, INK, true)
	return st.commit()

## `inside_out` keeps only the far faces, which draws an ink line around the box.
static func _box(st: SurfaceTool, at: Vector3, size: Vector3, turn: Basis, paint: int, inside_out: bool) -> void:
	var box := BoxMesh.new()
	box.size = size
	var arrays: Array = box.get_mesh_arrays()
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	if inside_out:
		index.reverse()
	for i in index:
		_vertex(st, at + turn * points[i], turn * normals[i], paint)

static func _mesh(stem: String, face: Vector3, lit: bool = false) -> ArrayMesh:
	if Later.has(biome) and not stem.begins_with("floor-"):
		return Later.mesh(biome, stem, lit or stem.begins_with("edge"))
	var key: String = stem + " lit" if lit else stem
	if standard_door_stem(stem):
		key += "-rim"
	if not _meshes.has(key):
		_meshes[key] = _build(stem, face, lit)
	return _meshes[key]

static func _build(stem: String, face: Vector3, lit: bool) -> ArrayMesh:
	return _build_into(stem, face, lit).commit()

## With `frame_only`, everything inside the rim of a floor tile is left out.
static func _build_into(stem: String, face: Vector3, lit: bool, frame_only: bool = false) -> SurfaceTool:
	var scene: Node = (load(DIR + stem + ".glb") as PackedScene).instantiate()
	var source: Mesh = (scene.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	var st := _start()
	for surface in source.get_surface_count():
		var paint: int = PAINTS.find(source.surface_get_material(surface).resource_name)
		var arrays: Array = source.surface_get_arrays(surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		if frame_only and paint != 0:
			var kept := PackedInt32Array()
			for i in range(0, index.size(), 3):
				var mid: Vector3 = (points[index[i]] + points[index[i + 1]] + points[index[i + 2]]) / 3.0
				if maxf(absf(mid.x), absf(mid.z)) > 0.89:
					kept.append_array(index.slice(i, i + 3))
			index = kept
			if index.is_empty():
				continue
		if paint == INK and stem.begins_with("wall-door"):
			_deepen(points)
		if paint == LAMP and not lit:
			paint = LAMP_OFF
		var rim: bool = standard_door_stem(stem)
		var drop_band := stem.begins_with("wall-") and paint == 3
		var band_root := {}
		if drop_band:
			band_root = _band_roots(points, index)
		# Large dark insets read as framed bands across the wall. Small dark fittings stay.
		var drop_inset := stem.begins_with("wall-") and (paint == 4 or paint == 1)
		var inset_root := {}
		if drop_inset:
			inset_root = _wide_roots(points, index, paint == 1)
		# Thin wall ink is a black band. The doorway opening stays dark.
		var ink_band := {}
		if paint == INK and stem.begins_with("wall-"):
			ink_band = _band_roots(points, index, 0.2, 0.25)
		for i in range(0, index.size(), 3):
			var a: Vector3 = points[index[i]]
			var flat: Vector3 = (points[index[i + 2]] - a).cross(points[index[i + 1]] - a).normalized()
			if face == Vector3.UP and flat.y < -0.5:
				continue
			if drop_band and band_root.has(_spot(a)):
				continue
			if drop_inset and inset_root.has(_spot(a)):
				continue
			# Raised ink strips still read as bands after they are recoloured.
			if ink_band.has(_spot(a)):
				continue
			for j in 3:
				_vertex(st, points[index[i + j]], flat, paint, rim and paint != INK)
		# Wall panels already meet as plates. Extra ink outlines read as dark bands across the wall.
		if paint != INK and not stem.begins_with("wall-"):
			var ink_w: float = CALM_INK if stem.begins_with("floor-") and not stem.begins_with("floor-hole") else INK_WIDTH
			if standard_door_stem(stem):
				ink_w = DOOR_INK_WIDTH
			_ink(st, points, normals, index, face, ink_w)
	scene.free()
	return st

## A model seen from every side, with an ink line around each of its parts.
## Cut into squares of `chunk` metres, so each stretch of a big model gets its own lamps.
## Faces lying inside `bare` are left out, to make room for floor tiles.
static func outlined(source: Mesh, chunk: float = INF, bare: PackedVector2Array = PackedVector2Array()) -> Array[ArrayMesh]:
	var tools: Dictionary = {}
	for surface in source.get_surface_count():
		var paint: int = PAINTS.find(source.surface_get_material(surface).resource_name)
		var arrays: Array = source.surface_get_arrays(surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var sums: Dictionary = {}
		for i in points.size():
			var spot: Vector3i = _spot(points[i])
			sums[spot] = (sums.get(spot, Vector3.ZERO) as Vector3) + normals[i]
		var lift: float = 0.0 if paint == 0 else TRIM_LIFT
		for i in range(0, index.size(), 3):
			if not bare.is_empty():
				var mid: Vector3 = (points[index[i]] + points[index[i + 1]] + points[index[i + 2]]) / 3.0
				if mid.y < 0.5:
					var centre := Vector2(mid.x, mid.z)
					var over := Geometry2D.is_point_in_polygon(centre, bare)
					for j in 3:
						var p: Vector3 = points[index[i + j]]
						var near := Vector2(p.x, p.z).move_toward(centre, 0.05)
						if Geometry2D.is_point_in_polygon(near, bare) and EnvShapes.wall_distance(bare, near) > 0.03:
							over = true
					if over:
						continue
			var face := PackedVector3Array()
			var line := PackedVector3Array()
			for j in 3:
				var at: Vector3 = points[index[i + j]]
				var out: Vector3 = (sums[_spot(at)] as Vector3).normalized()
				face.append(at + out * lift)
				line.append(at + out * INK_WIDTH * 0.75)
			_split(tools, face, normals[index[i]], paint, chunk)
			if paint != LAMP and paint != INK:
				line.reverse()
				_split(tools, line, normals[index[i]], INK, chunk)
	var meshes: Array[ArrayMesh] = []
	for cell in tools:
		meshes.append((tools[cell] as SurfaceTool).commit())
	return meshes

## A floor tile laid at `place`, trimmed to the pieces of floor in `inside`.
static func clipped(id: String, place: Transform3D, inside: Array[PackedVector2Array]) -> ArrayMesh:
	var arrays: Array = floor_mesh(id).surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var colours: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var st := _start()
	for piece in inside:
		var tris := Geometry2D.triangulate_polygon(piece)
		for t in range(0, tris.size(), 3):
			var a := piece[tris[t]]
			var b := piece[tris[t + 1]]
			var c := piece[tris[t + 2]]
			var mid := (a + b + c) / 3.0
			var planes: Array[Plane] = []
			for pair in [[a, b], [b, c], [c, a]]:
				var n: Vector2 = (pair[1] - pair[0]).normalized().orthogonal()
				if n.dot(mid - pair[0]) > 0.0:
					n = -n
				planes.append(Plane(Vector3(n.x, 0, n.y), n.dot(pair[0])))
			for i in range(0, points.size(), 3):
				var face := PackedVector3Array([place * points[i], place * points[i + 1], place * points[i + 2]])
				for plane in planes:
					if face.size() > 2:
						face = Geometry3D.clip_polygon(face, plane)
				if face.size() < 3:
					continue
				st.set_color(colours[i])
				st.set_normal(place.basis * normals[i])
				for k in range(1, face.size() - 1):
					for corner in [0, k, k + 1]:
						st.add_vertex(face[corner])
	return st.commit()

static func _split(tools: Dictionary, face: PackedVector3Array, normal: Vector3, paint: int, chunk: float) -> void:
	var low := Vector2i.ZERO
	var high := Vector2i.ZERO
	if chunk < INF:
		var box := AABB(face[0], Vector3.ZERO).expand(face[1]).expand(face[2])
		low = Vector2i(floori(box.position.x / chunk), floori(box.position.z / chunk))
		high = Vector2i(floori(box.end.x / chunk), floori(box.end.z / chunk))
	for x in range(low.x, high.x + 1):
		for z in range(low.y, high.y + 1):
			var piece: PackedVector3Array = face
			if low != high:
				for side in [Plane(Vector3.RIGHT, (x + 1) * chunk), Plane(Vector3.LEFT, -x * chunk), Plane(Vector3.BACK, (z + 1) * chunk), Plane(Vector3.FORWARD, -z * chunk)]:
					if piece.size() > 2:
						piece = Geometry3D.clip_polygon(piece, side)
			if piece.size() < 3:
				continue
			var cell := Vector2i(x, z)
			if not tools.has(cell):
				tools[cell] = _start()
			for i in range(1, piece.size() - 1):
				for corner in [0, i, i + 1]:
					_vertex(tools[cell], piece[corner], normal, paint)

## The middle of every separate lamp in a model.
static func lamp_spots(source: Mesh) -> Array[Vector3]:
	var spots: Array[Vector3] = []
	for surface in source.get_surface_count():
		if source.surface_get_material(surface).resource_name != PAINTS[LAMP]:
			continue
		var arrays: Array = source.surface_get_arrays(surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var parent: Dictionary = {}
		for point in points:
			parent[_spot(point)] = _spot(point)
		for i in range(0, index.size(), 3):
			for j in [1, 2]:
				parent[_root(parent, _spot(points[index[i + j]]))] = _root(parent, _spot(points[index[i]]))
		var bounds: Dictionary = {}
		for point in points:
			var part: Vector3i = _root(parent, _spot(point))
			bounds[part] = (bounds[part] as AABB).expand(point) if bounds.has(part) else AABB(point, Vector3.ZERO)
		for part in bounds:
			spots.append((bounds[part] as AABB).get_center())
	return spots

## A dark plate wider than a fitting is a banded inset, not a small detail.
static func _wide_roots(points: PackedVector3Array, index: PackedInt32Array, skip_shell: bool = false) -> Dictionary:
	var parent: Dictionary = {}
	var spots: Array[Vector3i] = []
	for i in points.size():
		var spot := _spot(points[i])
		spots.append(spot)
		parent[spot] = spot
	for i in range(0, index.size(), 3):
		var a: Vector3i = _root(parent, spots[index[i]])
		for j in [1, 2]:
			parent[_root(parent, spots[index[i + j]])] = a
	var bounds: Dictionary = {}
	for i in points.size():
		var part: Vector3i = _root(parent, spots[i])
		bounds[part] = (bounds[part] as AABB).expand(points[i]) if bounds.has(part) else AABB(points[i], Vector3.ZERO)
	var drop := {}
	for part in bounds:
		var size: Vector3 = (bounds[part] as AABB).size
		if skip_shell and size.x > 1.8 and size.y > 2.0:
			continue
		if size.x > 0.45 and size.y > 0.45:
			drop[part] = true
	var marked := {}
	for i in points.size():
		if drop.has(_root(parent, spots[i])):
			marked[spots[i]] = true
	return marked

## Long thin metal strips on a wall read as dark horizontal or vertical bands.
static func _band_roots(points: PackedVector3Array, index: PackedInt32Array, thin_most: float = 0.16, long_least: float = 0.7) -> Dictionary:
	var parent: Dictionary = {}
	var spots: Array[Vector3i] = []
	for i in points.size():
		var spot := _spot(points[i])
		spots.append(spot)
		parent[spot] = spot
	for i in range(0, index.size(), 3):
		var a: Vector3i = _root(parent, spots[index[i]])
		for j in [1, 2]:
			parent[_root(parent, spots[index[i + j]])] = a
	var bounds: Dictionary = {}
	for i in points.size():
		var part: Vector3i = _root(parent, spots[i])
		bounds[part] = (bounds[part] as AABB).expand(points[i]) if bounds.has(part) else AABB(points[i], Vector3.ZERO)
	var drop := {}
	for part in bounds:
		var size: Vector3 = (bounds[part] as AABB).size
		var long := maxf(size.x, size.y)
		var thin := minf(size.x, size.y)
		if long > long_least and thin < thin_most:
			drop[part] = true
	var marked := {}
	for i in points.size():
		if drop.has(_root(parent, spots[i])):
			marked[spots[i]] = true
	return marked

static func _spot(point: Vector3) -> Vector3i:
	return Vector3i((point * 5000.0).round())

## A flat dark copy of every raised part, slightly larger and just behind it, so each edge gets a drawn line.
static func _ink(st: SurfaceTool, points: PackedVector3Array, normals: PackedVector3Array, index: PackedInt32Array, face: Vector3, most: float = INK_WIDTH) -> void:
	var sums: Dictionary = {}
	var parent: Dictionary = {}
	var spots: Array[Vector3i] = []
	for i in points.size():
		var spot: Vector3i = _spot(points[i])
		spots.append(spot)
		sums[spot] = (sums.get(spot, Vector3.ZERO) as Vector3) + normals[i]
		parent[spot] = spot
	for i in range(0, index.size(), 3):
		var a: Vector3i = _root(parent, spots[index[i]])
		for j in [1, 2]:
			parent[_root(parent, spots[index[i + j]])] = a
	var bounds: Dictionary = {}
	for i in points.size():
		var part: Vector3i = _root(parent, spots[i])
		bounds[part] = (bounds[part] as AABB).expand(points[i]) if bounds.has(part) else AABB(points[i], Vector3.ZERO)
	for i in range(0, index.size(), 3):
		var facing: Vector3 = normals[index[i]] + normals[index[i + 1]] + normals[index[i + 2]]
		if facing.normalized().dot(face) < 0.3:
			continue
		var size: Vector3 = (bounds[_root(parent, spots[index[i]])] as AABB).size
		size -= face * size.dot(face)
		var width: float = minf(most, minf(size.x if size.x > 0.0 else 9.0, maxf(size.y, size.z)) * 0.3)
		var grows := Vector3.ZERO
		var line: Array[Vector3] = []
		for j in 3:
			var out: Vector3 = sums[spots[index[i + j]]]
			out -= face * out.dot(face)
			var grow: Vector3 = Vector3(signf(out.x), signf(out.y), signf(out.z)) * width if out.length() > 0.2 else Vector3.ZERO
			if absf(out.x) < 0.2:
				grow.x = 0.0
			if absf(out.y) < 0.2:
				grow.y = 0.0
			if absf(out.z) < 0.2:
				grow.z = 0.0
			grows += grow.abs()
			line.append(points[index[i + j]] + grow - face * INK_DROP)
		# A line that never leaves its face stays hidden under it.
		if grows != Vector3.ZERO:
			for p in line:
				_vertex(st, p, face, INK)

static func _root(parent: Dictionary, spot: Vector3i) -> Vector3i:
	while parent[spot] != spot:
		parent[spot] = parent[parent[spot]]
		spot = parent[spot]
	return spot

## Pushes the dark backing of a doorway away from the wall, leaving room for the door.
static func _deepen(points: PackedVector3Array) -> void:
	for i in points.size():
		if absf(points[i].x) < DOOR_OPENING * 0.5 and points[i].z < 0.0:
			points[i].z -= VOID_DEPTH

static func _start() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st

static func _vertex(st: SurfaceTool, at: Vector3, normal: Vector3, paint: int, shader_outline: bool = false) -> void:
	st.set_color(Color8(paint * 16, 255 if shader_outline else 0, 0))
	st.set_normal(normal)
	st.add_vertex(at)
