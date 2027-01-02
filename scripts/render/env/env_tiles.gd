extends RefCounted
## Textured floors for the Clinic and the Server vault. Each patch of flooring belongs to what stands on it:
## mosaic round the operating table, vents under server racks, a walkway from the doors.
## The vault also gets loose cables, which are only drawn and stop nobody.

const SHADER: Shader = preload("res://scripts/render/env/env_tiles.gdshader")
const ATLAS: Dictionary = {
	"clinic": preload("res://assets/textures/clinic-floor.webp"),
	"vault": preload("res://assets/textures/vault-floor.webp"),
}
const Props := preload("res://scripts/render/test_prop_models.gd")
const Guide := preload("res://scripts/render/env/env_guide.gd")
const Vault := preload("res://scripts/render/env/env_vault.gd")
const TOP := 0.008

## Tiles in each atlas, as [tile, weight].
const BASE: Dictionary = {
	"clinic": [[0, 40], [1, 30], [2, 9], [3, 6], [4, 6], [13, 2], [12, 1]],
	"vault": [[0, 40], [1, 28], [3, 5]],
}
## Flooring for each kind of furniture: [tiles, reach in metres].
const ZONES: Dictionary = {
	"clinic": {
		"surgery": [[6, 6, 6, 7], 2.6], "pod": [[6, 6, 7], 1.8], "bed": [[5], 1.9],
		"shelf": [[8], 1.9], "equip": [[8], 1.9], "cabinet": [[8], 1.7], "fridge": [[11], 1.8],
		"lockers": [[14], 1.9], "medcounter": [[4], 1.9],
		"shop-counter": [[5], 1.2], "shop-counter-wide": [[5], 1.2], "shop-shelf": [[8], 1.5], "shop-shelf-small": [[8], 1.2],
		"item-post": [[6], 1.0], "item-shrine": [[6, 6, 7], 2.0], "boss-pillar": [[6], 1.6], "boss-gate": [[11], 2.0],
	},
	"vault": {},
}
## Patches laid on bare floor.
const PATCHES: Dictionary = {"clinic": [4, 14, 5], "vault": []}
const WALK: Dictionary = {"clinic": 9}
const CROSS := 15
const GROMMET := 12
const CABLES: Array[String] = ["blue", "yellow", "grey", "dark", "orange", "blue", "teal", "grey"]

static var _paints: Dictionary = {}
static var _wire: ShaderMaterial

static func has(biome: String) -> bool:
	return ATLAS.has(biome)

## `fittings` lists the furniture as {kind, at, turn, size}.
static func build(root: Node3D, biome: String, theme: String, outline: PackedVector2Array, doors: Array, middle: Vector2, lamps: Array, fittings: Array, seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 31 + 977
	var bounds := Rect2(outline[0], Vector2.ZERO)
	for p in outline:
		bounds = bounds.expand(p)
	var count := Vector2i((bounds.size / EnvPanels.TILE).round())
	var step := Vector2(bounds.size.x / count.x, bounds.size.y / count.y)
	if biome == "vault":
		bounds.position = Vault.origin
		count = Vault.count
		step = Vector2.ONE * Vault.TILE
	var cells: Dictionary = {}
	var whole: Dictionary = {}
	for x in count.x:
		for y in count.y:
			var cell := Vector2i(x, y)
			var at := bounds.position + (Vector2(cell) + Vector2(0.5, 0.5)) * step
			var inside := 0
			for c in [Vector2(-0.45, -0.45), Vector2(0.45, -0.45), Vector2(0.45, 0.45), Vector2(-0.45, 0.45)]:
				if Geometry2D.is_point_in_polygon(at + c * step, outline):
					inside += 1
			if inside > 0:
				cells[cell] = at
				if inside == 4:
					whole[cell] = true
	# cell -> [tile, quarter]
	var laid: Dictionary = {}
	var special: bool = theme in EnvShapes.SPECIAL
	var guided: bool = biome == "clinic" and not special and not doors.is_empty()
	Guide.clear()

	# Walkways.
	if guided:
		Guide.plan(outline, doors, middle, fittings, EnvBiome.Layout.props + EnvBiome.Layout.hazards, rng)
		for cell in cells:
			if Guide.touches(cells[cell], step * 0.5):
				laid[cell] = [WALK[biome], rng.randi_range(0, 3), true]
		if Guide.lone:
			var end := Vector2i(((Vector2(Guide.stop) - bounds.position) / step).floor())
			laid[end] = [CROSS, 0, true]
			Guide.trim_end()
	elif biome == "vault":
		for cell in Vault.laid:
			if cells.has(cell):
				laid[cell] = [Vault.laid[cell], 0, true]
	elif biome == "clinic" and theme == "boss":
		# A ring of terrazzo round the quarantine seal.
		for cell in cells:
			var far: float = (cells[cell] as Vector2).length()
			if far < 8.5:
				laid[cell] = [9 if far > 6.5 else 5, 0, true]
	elif biome == "clinic" and theme == "challenge":
		for cell in cells:
			var far: float = (cells[cell] as Vector2).length()
			if far < 7.0 or EnvFloor.on_path(cells[cell], doors, middle):
				laid[cell] = [9 if far > 5.0 else 5, 0, true]
	elif biome == "clinic" and theme == "shop":
		for cell in cells:
			if absf(cells[cell].x) < 7.0 and cells[cell].y > -1.0 and cells[cell].y < 4.0:
				laid[cell] = [4, 0, true]
	elif EnvFloor.DOOR_WALK and (not special or theme == "boss"):
		for cell in cells:
			if EnvFloor.on_path(cells[cell], doors, middle):
				laid[cell] = [WALK[biome], 0]

	# Flooring that belongs to the furniture.
	var zones: Dictionary = ZONES[biome]
	var order: Array = zones.keys()
	for kind in order:
		for f in fittings:
			if f.kind != kind:
				continue
			var tiles: Array = zones[kind][0]
			var reach: float = zones[kind][1]
			var front := Vector2(sin(f.turn), cos(f.turn))
			var quarter: int = posmod(roundi(f.turn / (PI * 0.5)), 4)
			for cell in cells:
				var off: Vector2 = cells[cell] - f.at
				var along: float = absf(off.dot(Vector2(front.y, -front.x)))
				var out: float = off.dot(front)
				var half: Vector2 = f.size * 0.5
				var round_it: bool = kind in ["surgery", "item-post", "boss-pillar"]
				var behind: float = half.y + (reach if round_it else 1.0)
				if along < half.x + (reach if round_it else 0.8) and out < half.y + reach and out > -behind:
					if laid.has(cell) and laid[cell].size() > 2:
						continue
					laid[cell] = [tiles[rng.randi_range(0, tiles.size() - 1)], quarter, true]

	# A few bare patches, so open floor varies too.
	var free: Array = EnvFloor._shuffled(whole.keys().filter(func(c): return not laid.has(c)), rng)
	var patches: Array = EnvFloor._shuffled(PATCHES[biome], rng)
	var made := 0
	for cell in free:
		if patches.is_empty() or made >= clampi(cells.size() / 40, 1, 4):
			break
		var span := Vector2i(rng.randi_range(2, 3), 2)
		var block: Array[Vector2i] = []
		for x in span.x:
			for y in span.y:
				var c: Vector2i = cell + Vector2i(x, y)
				if whole.has(c) and not laid.has(c):
					block.append(c)
		if block.size() < span.x * span.y:
			continue
		var tile: int = patches[made % patches.size()]
		for c in block:
			laid[c] = [tile, 0]
		made += 1

	var wires: Array = []
	if biome == "vault" and theme in ["vault", "boss"]:
		wires = _plan_wires(fittings, cells, whole, laid, bounds, step, outline, doors, middle, rng, theme == "boss")

	for cell in cells:
		if not laid.has(cell):
			laid[cell] = [_weighted(BASE[biome], rng), rng.randi_range(0, 3)]

	var paint := _paint(biome, theme)
	if guided:
		paint = paint.duplicate()
		paint.set_shader_parameter("guided", true)
		paint.set_shader_parameter("guide", Guide.mask())
		paint.set_shader_parameter("guide_origin", Vector2(Guide.origin))
		paint.set_shader_parameter("guide_size", Vector2(Guide.size))
	var chunks: Dictionary = {}
	for cell in cells:
		var key := Vector2i(cell.x / 4, cell.y / 4)
		if not chunks.has(key):
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			chunks[key] = st
		var light: float = rng.randf_range(0.96, 1.04)
		_tile(chunks[key], cells[cell], step, laid[cell][0], laid[cell][1], light, outline, whole.has(cell))
	for lamp in lamps:
		var at := Vector2(lamp.at.x, lamp.at.z)
		var cell := Vector2i(((at - bounds.position) / step).floor())
		if not whole.has(cell) or (theme == "challenge" and at.length() < 6.0) or (guided and Guide.touches(cells[cell], step * 0.5)):
			continue
		var st: SurfaceTool = chunks[Vector2i(cell.x / 4, cell.y / 4)]
		var c: Vector2 = cells[cell]
		var turned: bool = laid[cell][1] % 2 == 1
		var spot: Vector2 = c + (Vector2(0.8, 0.0) if turned else Vector2(0.0, 0.8))
		var half := Vector2(0.035, 0.6) if turned else Vector2(0.6, 0.035)
		_quad(st, spot, half, TOP + 0.006, Color(0.5, 1.0, 0.0))
	for key in chunks:
		var drawn := MeshInstance3D.new()
		drawn.mesh = (chunks[key] as SurfaceTool).commit()
		drawn.material_override = paint
		root.add_child(drawn)
	if not wires.is_empty():
		_draw_wires(root, wires, rng)

static func _weighted(table: Array, rng: RandomNumberGenerator) -> int:
	var total := 0
	for row in table:
		total += row[1]
	var pick := rng.randi_range(0, total - 1)
	for row in table:
		pick -= row[1]
		if pick < 0:
			return row[0]
	return table[0][0]

static func _paint(biome: String, theme: String) -> ShaderMaterial:
	var key := biome + theme
	if not _paints.has(key):
		var paint := ShaderMaterial.new()
		paint.shader = SHADER
		paint.set_shader_parameter("atlas", ATLAS[biome])
		paint.set_shader_parameter("lamp", EnvLights.COLOURS[theme][0])
		_paints[key] = paint
	return _paints[key]

static func _put(st: SurfaceTool, p: Vector2, y: float, uv: Vector2, col: Color) -> void:
	st.set_color(col)
	st.set_normal(Vector3.UP)
	st.set_uv(uv)
	st.add_vertex(Vector3(p.x, y, p.y))

static func _quad(st: SurfaceTool, c: Vector2, h: Vector2, y: float, col: Color) -> void:
	var pts := [c + Vector2(-h.x, -h.y), c + Vector2(h.x, -h.y), c + Vector2(h.x, h.y), c + Vector2(-h.x, h.y)]
	for i in [0, 1, 2, 0, 2, 3]:
		_put(st, pts[i], y, Vector2.ZERO, col)

static func _tile(st: SurfaceTool, c: Vector2, step: Vector2, tile: int, quarter: int, light: float, outline: PackedVector2Array, whole: bool) -> void:
	var h := step * 0.5
	var square := PackedVector2Array([c + Vector2(-h.x, -h.y), c + Vector2(h.x, -h.y), c + Vector2(h.x, h.y), c + Vector2(-h.x, h.y)])
	var pieces: Array = [square] if whole else Geometry2D.intersect_polygons(square, outline)
	var origin := Vector2(tile % 4, tile / 4)
	var col := Color(light * 0.5, 0.0, 0.0)
	for piece in pieces:
		var index := Geometry2D.triangulate_polygon(piece)
		for i in range(0, index.size(), 3):
			var tri: Array[Vector2] = [piece[index[i]], piece[index[i + 1]], piece[index[i + 2]]]
			if (tri[1] - tri[0]).cross(tri[2] - tri[0]) < 0.0:
				tri.reverse()
			for p in tri:
				var uv: Vector2 = ((p - c) / step).rotated(-quarter * PI * 0.5)
				uv = (uv + Vector2(0.5, 0.5)).clamp(Vector2(0.004, 0.004), Vector2(0.996, 0.996))
				_put(st, p, TOP, (origin + uv) / 4.0, col)

# Loose cables

static func _blocked(p: Vector2, fittings: Array, spare: float) -> bool:
	for f in fittings:
		var off: Vector2 = (p - f.at).rotated(f.turn)
		if absf(off.x) < f.size.x * 0.5 + spare and absf(off.y) < f.size.y * 0.5 + spare:
			return true
	return false

static func _open(p: Vector2, outline: PackedVector2Array, doors: Array, middle: Vector2) -> bool:
	if not Geometry2D.is_point_in_polygon(p, outline) or EnvShapes.wall_distance(outline, p) < 0.6 or p.distance_to(middle) < 2.0:
		return false
	for door in doors:
		if p.distance_to(door.position) < 2.2:
			return false
	return true

## Bundles that leave a rack or console and end in a floor grommet, another machine, or a loose plug.
static func _plan_wires(fittings: Array, cells: Dictionary, whole: Dictionary, laid: Dictionary, bounds: Rect2, step: Vector2, outline: PackedVector2Array, doors: Array, middle: Vector2, rng: RandomNumberGenerator, arena: bool) -> Array:
	var sources: Array = EnvFloor._shuffled(fittings.filter(func(f): return f.kind in ["row", "server", "console", "cooler"]), rng)
	var want: int = 3 if arena else clampi(cells.size() / 45, 2, 4)
	var wires: Array = []
	var used: Array[Vector2] = []
	for f in sources:
		if wires.size() >= want:
			break
		if used.any(func(u: Vector2) -> bool: return u.distance_to(f.at) < 6.0):
			continue
		var front := Vector2(sin(f.turn), cos(f.turn))
		var side := Vector2(front.y, -front.x)
		for attempt in 14:
			var from: Vector2 = f.at + side * rng.randf_range(-0.4, 0.4) * f.size.x + front * (f.size.y * 0.5 - 0.1)
			var heading: Vector2 = front.rotated(rng.randf_range(-1.1, 1.1))
			var goal: Vector2 = from + heading * rng.randf_range(3.0, 5.5)
			var cell := Vector2i(((goal - bounds.position) / step).floor())
			if not whole.has(cell) or laid.has(cell):
				continue
			var to: Vector2 = cells[cell]
			var plugged := rng.randf() < 0.65
			# Sometimes run on to another machine.
			var other: Dictionary = {}
			for g in sources:
				var gap: float = (g.at as Vector2).distance_to(f.at)
				if gap > 3.5 and gap < 8.0 and (g.at - f.at).normalized().dot(front) > 0.4 and rng.randf() < 0.5:
					other = g
					break
			if not other.is_empty():
				to = other.at
				plugged = false
			elif not _open(to, outline, doors, middle) or _blocked(to, fittings, 0.8):
				continue
			var clear := true
			for i in range(1, 10):
				var p := from.lerp(to, i / 10.0)
				if p.distance_to(from) < 0.6 or (not other.is_empty() and p.distance_to(to) < 1.6):
					continue
				if not Geometry2D.is_point_in_polygon(p, outline) or _blocked(p, fittings, 0.1):
					clear = false
					break
			if not clear:
				continue
			if plugged:
				laid[cell] = [GROMMET, 0]
			wires.append({"from": from, "out": front, "to": to, "end": "machine" if not other.is_empty() else ("grommet" if plugged else "loose")})
			used.append(f.at)
			break
	return wires

static func _draw_wires(root: Node3D, wires: Array, rng: RandomNumberGenerator) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var slots: Array = Props.KIT_TONES.keys()
	for wire in wires:
		var from: Vector2 = wire.from
		var to: Vector2 = wire.to
		var length := from.distance_to(to)
		var way := (to - from) / length
		var side := Vector2(-way.y, way.x)
		var sway := rng.randf_range(0.4, 0.9) * (1.0 if rng.randf() < 0.5 else -1.0)
		var c1: Vector2 = from + (wire.out as Vector2) * length * 0.35 + side * sway
		var c2: Vector2 = to - way * length * 0.3 - side * sway
		var count := rng.randi_range(3, 5)
		var colours: Array = EnvFloor._shuffled(CABLES, rng)
		for k in count:
			var slot: int = slots.find(colours[k])
			var r := rng.randf_range(0.028, 0.045)
			var spread := (k - (count - 1) * 0.5) * 0.11
			var phase := rng.randf() * TAU
			var wobble := rng.randf_range(0.05, 0.22)
			var stop := 1.0
			var tail := Vector2.ZERO
			if wire.end == "loose":
				stop = rng.randf_range(0.7, 1.0)
				tail = side * spread * 2.5
			var loop_at := rng.randf_range(0.35, 0.65) if rng.randf() < 0.3 else -1.0
			var path := PackedVector3Array()
			var steps := 36
			var lift := TOP + r * 0.8 + k * 0.004
			for i in steps + 1:
				var t := float(i) / steps * stop
				var p := from.bezier_interpolate(c1, c2, to, t)
				var d := from.bezier_derivative(c1, c2, to, t).normalized()
				var n := Vector2(-d.y, d.x)
				var fan := sin(t * PI) * 0.8 + 0.4
				if wire.end == "grommet":
					fan *= lerpf(1.0, 0.3, smoothstep(0.8, 1.0, t))
				p += n * (spread * fan + sin(t * 9.0 + phase) * wobble * sin(t * PI)) + tail * t * t
				var y := lift
				if wire.end == "grommet" and i == steps:
					y = -0.05
				path.append(Vector3(p.x, y, p.y))
				# A slack loop lying on the floor.
				if loop_at > 0.0 and t >= loop_at and t < stop - 0.1:
					loop_at = -1.0
					var rad := rng.randf_range(0.22, 0.35)
					var hub := p + n * rad
					for j in range(1, 15):
						var a := TAU * j / 14.0
						var q := hub - n.rotated(a) * rad + d * 0.15 * j / 14.0
						path.append(Vector3(q.x, lift + 0.03 * j / 14.0, q.y))
			_tube(st, path, r, slot)
			if wire.end == "loose":
				var tip := path[-1]
				var dir := (tip - path[-2]).normalized()
				_tube(st, PackedVector3Array([tip, tip + dir * 0.14]), r * 1.7, slots.find("steel" if k % 2 else "black"))
	var drawn := MeshInstance3D.new()
	drawn.name = "Cables"
	drawn.mesh = st.commit()
	if _wire == null:
		_wire = (Props._kit("kit", true) as ShaderMaterial).duplicate()
		_wire.next_pass = null
		_wire.set_shader_parameter("self_light", 0.8)
		# Muted insulation, so cables never read as something dangerous.
		var tones := PackedColorArray()
		var muted := {"blue": "3a5a8c", "yellow": "8f7a3a", "grey": "5a6478", "dark": "343c4c", "orange": "8a5236", "teal": "3a6e70"}
		for key in slots:
			tones.append(Color(str(muted.get(key, Props.KIT_TONES[key]))))
		_wire.set_shader_parameter("palette", tones)
	drawn.material_override = _wire
	drawn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(drawn)

static func _tube(st: SurfaceTool, path: PackedVector3Array, r: float, slot: int) -> void:
	const SIDES := 6
	var rings: Array = []
	for i in path.size():
		var d := (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]).normalized()
		var u := d.cross(Vector3.UP).normalized()
		if u == Vector3.ZERO:
			u = Vector3.RIGHT
		var v := u.cross(d)
		var ring: Array[Vector3] = []
		for s in SIDES:
			var a := TAU * s / SIDES
			ring.append(u * cos(a) + v * sin(a))
		rings.append(ring)
	st.set_uv2(Vector2(slot + 0.5, 0.0))
	for i in path.size() - 1:
		for s in SIDES:
			var s2 := (s + 1) % SIDES
			var a: Vector3 = rings[i][s]
			var b: Vector3 = rings[i][s2]
			var c: Vector3 = rings[i + 1][s2]
			var e: Vector3 = rings[i + 1][s]
			for tri in [[path[i], a, path[i], b, path[i + 1], c], [path[i], a, path[i + 1], c, path[i + 1], e]]:
				var p0: Vector3 = tri[0] + tri[1] * r
				var p1: Vector3 = tri[2] + tri[3] * r
				var p2: Vector3 = tri[4] + tri[5] * r
				var flip: bool = (p2 - p0).cross(p1 - p0).dot(tri[1] + tri[3] + tri[5]) < 0.0
				for j in ([0, 4, 2] if flip else [0, 2, 4]):
					st.set_normal(tri[j + 1])
					st.add_vertex(tri[j] + tri[j + 1] * r)
