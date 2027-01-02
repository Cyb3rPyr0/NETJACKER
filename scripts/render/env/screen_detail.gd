extends Node3D
## Bezel, panel lines and a moving display laid over every world screen.
## Gameplay stays on the prop. This only draws.

const Toon := preload("res://scripts/render/test_toon.gd")
## Kit palette slot for the display colour.
const SCREEN_SLOT := 16
const SKIP: Array[String] = [
	"archive-core", "archive-pad", "toxic-barrel",
	"wood-crate", "wood-stack", "wood-pile", "wood-tall",
	"hub-racks",
]
## Displays that are not the kit screen slot: clinic vitals, blank boards, forge readout.
const EXTRA: Dictionary = {
	"clinic-monitor": [
		{"c": Vector3(-0.04, 1.183, 0.148), "n": Vector3(0.0, 0.343, 0.939), "w": 0.36, "h": 0.24},
	],
	"armoury-board": [
		{"c": Vector3(0.0, 1.90, 0.055), "n": Vector3(0.0, 0.0, 1.0), "w": 2.72, "h": 1.12},
	],
	"transit-board": [
		{"c": Vector3(0.0, 1.90, 0.222), "n": Vector3(0.0, 0.0, 1.0), "w": 2.42, "h": 0.96},
		{"c": Vector3(0.0, 1.90, -0.222), "n": Vector3(0.0, 0.0, -1.0), "w": 2.42, "h": 0.96},
	],
	"market-board": [
		{"c": Vector3(0.0, 0.60, 0.15), "n": Vector3(0.0, 0.213, 0.977), "w": 0.52, "h": 0.74},
		{"c": Vector3(0.0, 0.60, -0.15), "n": Vector3(0.0, 0.213, -0.977), "w": 0.52, "h": 0.74},
	],
	"forge-control": [
		{"c": Vector3(-0.39, 1.38, 0.286), "n": Vector3(0.0, 0.0, 1.0), "w": 0.28, "h": 0.36},
	],
	"clinic-surgery": [
		{"c": Vector3(0.0, 0.45, 0.188), "n": Vector3(0.0, 0.0, 1.0), "w": 0.15, "h": 0.18},
		{"c": Vector3(0.10, 1.55, 0.312), "n": Vector3(0.0, 0.0, 1.0), "w": 0.24, "h": 0.10},
	],
	"boss-reactor": [
		{"c": Vector3(-1.55, 1.45, 0.35), "n": Vector3(0.0, 0.0, 1.0), "w": 0.82, "h": 0.82},
		{"c": Vector3(1.55, 1.45, 0.35), "n": Vector3(0.0, 0.0, 1.0), "w": 0.82, "h": 0.82},
		{"c": Vector3(0.0, 1.30, 0.55), "n": Vector3(0.0, 0.0, 1.0), "w": 0.42, "h": 0.42},
	],
	"vault-ups": [
		{"c": Vector3(-0.04, 0.68, 0.400), "n": Vector3(0.0, 0.0, 1.0), "w": 0.14, "h": 0.06},
	],
	"vault-cooler": [
		{"c": Vector3(-0.35, 1.28, 0.438), "n": Vector3(0.0, 0.0, 1.0), "w": 0.30, "h": 0.08},
	],
	"vault-case": [
		{"c": Vector3(-0.08, 0.468, 0.292), "n": Vector3(0.0, 0.0, 1.0), "w": 0.10, "h": 0.05},
	],
	"vault-cases": [
		{"c": Vector3(-0.09, 0.425, 0.317), "n": Vector3(0.0, 0.0, 1.0), "w": 0.10, "h": 0.05},
		{"c": Vector3(-0.162, 0.85, 0.230), "n": Vector3(-0.199, 0.0, 0.980), "w": 0.10, "h": 0.05},
	],
	"vault-flight": [
		{"c": Vector3(0.0, 0.71, 0.394), "n": Vector3(0.0, 0.0, 1.0), "w": 0.34, "h": 0.06},
	],
	"shop-counter-28": [
		{"c": Vector3(0.88, 1.31, -0.07), "n": Vector3(0.0, 0.343, 0.939), "w": 0.34, "h": 0.20},
	],
	"shop-counter-32": [
		{"c": Vector3(1.08, 1.31, -0.07), "n": Vector3(0.0, 0.343, 0.939), "w": 0.34, "h": 0.20},
	],
	"hub-power": [
		{"c": Vector3(0.02, 1.10, 0.508), "n": Vector3(0.0, 0.0, 1.0), "w": 0.36, "h": 0.66},
	],
	"transit-vend": [
		{"c": Vector3(-0.17, 1.40, 0.408), "n": Vector3(0.0, 0.0, 1.0), "w": 0.14, "h": 0.12},
		{"c": Vector3(0.83, 1.40, 0.408), "n": Vector3(0.0, 0.0, 1.0), "w": 0.14, "h": 0.12},
		{"c": Vector3(-0.17, 0.95, 0.408), "n": Vector3(0.0, 0.0, 1.0), "w": 0.12, "h": 0.10},
		{"c": Vector3(0.83, 0.95, 0.408), "n": Vector3(0.0, 0.0, 1.0), "w": 0.12, "h": 0.10},
	],
	"plant-reactor": [
		{"c": Vector3(0.0, 0.60, 0.888), "n": Vector3(0.0, 0.0, 1.0), "w": 0.36, "h": 0.10},
	],
	"plant-boss-pillar": [
		{"c": Vector3(0.0, 0.60, 0.888), "n": Vector3(0.0, 0.0, 1.0), "w": 0.36, "h": 0.10},
	],
	"market-signboard": [
		{"c": Vector3(0.0, 1.45, 0.138), "n": Vector3(0.0, 0.0, 1.0), "w": 1.14, "h": 0.90},
	],
	"market-vendor": [
		{"c": Vector3(-0.10, 1.15, 0.478), "n": Vector3(0.0, 0.0, 1.0), "w": 0.56, "h": 0.80},
		{"c": Vector3(0.35, 1.06, 0.478), "n": Vector3(0.0, 0.0, 1.0), "w": 0.16, "h": 0.28},
	],
	"market-vend": [
		{"c": Vector3(-0.18, 1.26, 0.472), "n": Vector3(0.0, 0.0, 1.0), "w": 0.16, "h": 0.42},
		{"c": Vector3(0.86, 1.26, 0.472), "n": Vector3(0.0, 0.0, 1.0), "w": 0.16, "h": 0.42},
	],
	"market-vend1": [
		{"c": Vector3(0.34, 1.26, 0.472), "n": Vector3(0.0, 0.0, 1.0), "w": 0.16, "h": 0.42},
	],
	"clinic-equip": [
		{"c": Vector3(-0.44, 1.10, 0.232), "n": Vector3(0.0, 0.0, 1.0), "w": 0.34, "h": 0.22},
	],
	"vault-battery": [
		{"c": Vector3(-0.29, 0.30, 0.312), "n": Vector3(0.0, 0.0, 1.0), "w": 0.17, "h": 0.15},
		{"c": Vector3(0.0, 0.30, 0.312), "n": Vector3(0.0, 0.0, 1.0), "w": 0.17, "h": 0.15},
		{"c": Vector3(0.29, 0.30, 0.312), "n": Vector3(0.0, 0.0, 1.0), "w": 0.17, "h": 0.15},
		{"c": Vector3(-0.29, 0.72, 0.312), "n": Vector3(0.0, 0.0, 1.0), "w": 0.17, "h": 0.15},
		{"c": Vector3(0.0, 0.72, 0.312), "n": Vector3(0.0, 0.0, 1.0), "w": 0.17, "h": 0.15},
		{"c": Vector3(0.29, 0.72, 0.312), "n": Vector3(0.0, 0.0, 1.0), "w": 0.17, "h": 0.15},
	],
	"foe-casino-slots": [
		{"c": Vector3(0.0, 1.45, 0.49), "n": Vector3(0.0, 0.0, 1.0), "w": 0.74, "h": 0.42},
		{"c": Vector3(0.0, 1.95, 0.20), "n": Vector3(0.0, 0.0, 1.0), "w": 0.47, "h": 0.16},
	],
}
## Blank faces that need drawn content, not only a scan over existing art.
const FILL: Array[String] = ["armoury-board"]

static var _ink: StandardMaterial3D
static var _cyan: StandardMaterial3D
static var _amber: StandardMaterial3D
static var _glass: StandardMaterial3D
static var _scan: StandardMaterial3D

var _bits: Array[Dictionary] = []
var _time := 0.0

## Hang detail on a prop. Safe to call twice.
static func attach(model: Node3D, stem: String = "") -> void:
	if model == null:
		return
	if stem == "":
		stem = _stem_of(model)
	if stem in SKIP or model.get_node_or_null("ScreenDetail") != null:
		return
	var screens := _find(model, stem)
	if screens.is_empty():
		return
	var host: Node3D = load("res://scripts/render/env/screen_detail.gd").new()
	host.name = "ScreenDetail"
	host.set_meta("keep", true)
	model.add_child(host)
	host._build(screens, stem)

## Plant walls are the mesh itself, and batching would drop a child overlay.
static func attach_wall(parent: Node3D, wall: MeshInstance3D, stem: String) -> void:
	if parent == null or wall == null:
		return
	attach_at(parent, wall.transform, _find(wall, stem), stem)

## One overlay at a placed wall or panel. Safe to call with an empty screen list.
static func attach_at(parent: Node3D, place: Transform3D, screens: Array, stem: String) -> void:
	if parent == null or screens.is_empty():
		return
	var host: Node3D = load("res://scripts/render/env/screen_detail.gd").new()
	host.name = "ScreenDetail"
	host.set_meta("keep", true)
	host.transform = place
	parent.add_child(host)
	host._build(screens, stem)

static func _stem_of(model: Node3D) -> String:
	var path := model.scene_file_path
	if path != "":
		return path.get_file().get_basename()
	return str(model.name)

func _process(delta: float) -> void:
	_time += delta
	for bit in _bits:
		var scan := bit.scan as MeshInstance3D
		var travel: float = bit.travel
		var u := _scan_u(_time, float(bit.speed), float(bit.phase))
		scan.position = bit.origin + bit.up * ((u - 0.5) * travel)
		var pulse := 0.72 + 0.28 * sin(_time * 3.1 + float(bit.phase) * 6.0)
		if fposmod(_time * 7.0 + float(bit.phase), 11.0) < 0.08:
			pulse *= 0.45
		(scan.material_override as StandardMaterial3D).emission_energy_multiplier = 1.4 * pulse
		var tick := bit.tick as MeshInstance3D
		var slide := fposmod(_time * float(bit.slide) + float(bit.phase), 1.0)
		tick.position = bit.tick_from + bit.right * ((slide - 0.5) * float(bit.width) * 0.55)
		(tick.material_override as StandardMaterial3D).emission_energy_multiplier = 1.1 + 0.5 * pulse
		if bit.has("bars"):
			var bars: Array = bit.bars
			for i in bars.size():
				var bar := bars[i] as MeshInstance3D
				var h: float = 0.35 + 0.65 * absf(sin(_time * (1.3 + i * 0.17) + float(bit.phase) + i))
				bar.scale = Vector3(1.0, h, 1.0)
				bar.position.y = bit.bar_base + float(bit.bar_h) * h * 0.5

func _build(screens: Array, stem: String) -> void:
	_paint()
	var fill := stem in FILL
	var live := _live_index(screens, stem)
	for i in screens.size():
		_one(screens[i], stem, i, fill, i == live)
	set_process(not _bits.is_empty())

## Grouped screens keep one moving display. A lone screen moves only sometimes.
func _live_index(screens: Array, stem: String) -> int:
	if screens.is_empty():
		return -1
	if screens.size() == 1:
		return 0 if _solo_moves(stem, screens[0]) else -1
	var best := 0
	var best_area := 0.0
	for i in screens.size():
		var area := float(screens[i].w) * float(screens[i].h)
		if area > best_area:
			best_area = area
			best = i
	return best

func _solo_moves(stem: String, screen: Dictionary) -> bool:
	var c: Vector3 = screen.c
	var key := "%s|%d|%d|%d" % [stem, int(round(c.x * 20.0)), int(round(c.y * 20.0)), int(round(c.z * 20.0))]
	return absi(key.hash()) % 3 == 0

## Sweep forward, then jump back a little twice in a short burst.
func _scan_u(time: float, speed: float, phase: float) -> float:
	var u := time * speed + phase
	var cycle := fposmod(time + phase * 5.0, 3.4)
	if cycle < 0.1 or (cycle > 0.2 and cycle < 0.32):
		u -= 0.08
	return fposmod(u, 1.0)

func _one(screen: Dictionary, stem: String, index: int, fill: bool, live: bool) -> void:
	var n: Vector3 = (screen.n as Vector3).normalized()
	var w: float = screen.w
	var h: float = screen.h
	var centre: Vector3 = screen.c
	var up_hint := Vector3.UP if absf(n.y) < 0.92 else Vector3.FORWARD
	var right := up_hint.cross(n)
	if right.length() < 0.001:
		right = Vector3.RIGHT
	right = right.normalized()
	var up := n.cross(right).normalized()
	var basis := Basis(right, up, n)
	var lift := 0.012
	var bezel := 0.036 if minf(w, h) > 0.28 else (0.012 if minf(w, h) < 0.12 else 0.022)
	# Dark frame and corner brackets.
	_bar(centre, basis, Vector3(0.0, h * 0.5 + bezel * 0.35, lift), Vector3(w + bezel * 2.0, bezel, 0.012), _ink)
	_bar(centre, basis, Vector3(0.0, -h * 0.5 - bezel * 0.35, lift), Vector3(w + bezel * 2.0, bezel, 0.012), _ink)
	_bar(centre, basis, Vector3(-w * 0.5 - bezel * 0.35, 0.0, lift), Vector3(bezel, h, 0.012), _ink)
	_bar(centre, basis, Vector3(w * 0.5 + bezel * 0.35, 0.0, lift), Vector3(bezel, h, 0.012), _ink)
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			_bar(centre, basis, Vector3(sx * (w * 0.5 + bezel * 0.15), sy * (h * 0.5 - bezel * 0.2), lift + 0.004), Vector3(bezel * 1.6, bezel * 0.45, 0.01), _cyan)
			_bar(centre, basis, Vector3(sx * (w * 0.5 - bezel * 0.2), sy * (h * 0.5 + bezel * 0.15), lift + 0.004), Vector3(bezel * 0.45, bezel * 1.6, 0.01), _cyan)
	# Inner panel lines.
	_bar(centre, basis, Vector3(0.0, h * 0.38, lift + 0.003), Vector3(w * 0.86, 0.008, 0.006), _ink)
	_bar(centre, basis, Vector3(0.0, -h * 0.38, lift + 0.003), Vector3(w * 0.86, 0.008, 0.006), _ink)
	_bar(centre, basis, Vector3(-w * 0.42, 0.0, lift + 0.003), Vector3(0.008, h * 0.7, 0.006), _ink)
	var glass := _quad(centre + n * (lift + 0.002), basis, Vector2(w * 0.96, h * 0.96), _glass if not fill else _glass_fill())
	glass.transparency = 0.35 if fill else 0.62
	var bars: Array[MeshInstance3D] = []
	if fill or minf(w, h) > 0.42:
		var count := 5 if w > h else 4
		for i in count:
			var bw := w * 0.08
			var bh := h * (0.18 + 0.08 * (i % 3))
			var x := -w * 0.28 + float(i) * (w * 0.56 / float(maxi(count - 1, 1)))
			var bar := _quad(centre + n * (lift + 0.006) + right * x + up * (-h * 0.08), basis, Vector2(bw, bh), _amber if i % 2 == 0 else _cyan)
			bars.append(bar)
	if not live:
		return
	var scan := _quad(centre + n * (lift + 0.008), basis, Vector2(w * 0.9, maxf(0.012, h * 0.045)), _scan)
	var tick := _quad(centre + n * (lift + 0.007) + up * (-h * 0.32), basis, Vector2(w * 0.22, maxf(0.01, h * 0.04)), _cyan)
	var phase := float(index) * 0.37 + float(stem.hash() % 17) * 0.05
	_bits.append({
		"scan": scan,
		"tick": tick,
		"origin": scan.position,
		"tick_from": tick.position,
		"up": up,
		"right": right,
		"travel": h * 0.78,
		"width": w,
		"speed": 0.22 + float(index % 3) * 0.05,
		"slide": 0.18 + float(index % 2) * 0.04,
		"phase": phase,
		"bars": bars,
		"bar_base": -h * 0.08,
		"bar_h": h * 0.22,
	})

func _bar(centre: Vector3, basis: Basis, local: Vector3, size: Vector3, paint: Material) -> void:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.material_override = paint
	mesh.layers = Toon.DRAW_LAYER
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh.transform = Transform3D(basis, centre + basis * local)
	add_child(mesh)

func _quad(at: Vector3, basis: Basis, size: Vector2, paint: Material) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = size
	mesh.mesh = quad
	mesh.material_override = paint
	mesh.layers = Toon.DRAW_LAYER
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh.transform = Transform3D(basis, at)
	add_child(mesh)
	return mesh

static func _paint() -> void:
	if _ink != null:
		return
	_ink = _flat(Color("07090e"), Color("07090e"), 0.0, false)
	_cyan = _flat(Color("1a4a62"), Color("5ae4ff"), 2.4, false)
	_amber = _flat(Color("4a3410"), Color("ffc050"), 2.2, false)
	_glass = _flat(Color(0.04, 0.14, 0.22, 0.38), Color("2490c4"), 0.7, true)
	_scan = _flat(Color(0.55, 0.95, 1.0, 0.82), Color("d8fbff"), 2.8, true)

static func _glass_fill() -> StandardMaterial3D:
	return _flat(Color(0.04, 0.1, 0.16, 0.72), Color("123a58"), 0.5, true)

static func _flat(albedo: Color, emit: Color, energy: float, blend: bool) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = albedo
	mat.emission_enabled = energy > 0.0
	mat.emission = emit
	mat.emission_energy_multiplier = energy
	mat.disable_receive_shadows = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	if blend:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return mat

static func _find(model: Node3D, stem: String) -> Array:
	var faces: Array = []
	var meshes: Array = model.find_children("*", "MeshInstance3D", true, false)
	if model is MeshInstance3D:
		meshes.append(model)
	var box := AABB()
	var started := false
	for node in meshes:
		var one := node as MeshInstance3D
		if one.mesh == null or str(one.name) == "ScreenDetail":
			continue
		var xf := _xform(model, one)
		var world := xf * one.mesh.get_aabb()
		if not started:
			box = world
			started = true
		else:
			box = box.merge(world)
		_faces(one, xf, faces)
	var mid := box.get_center() if started else Vector3.ZERO
	var screens := _cluster(faces, mid)
	if EXTRA.has(stem):
		for extra in EXTRA[stem]:
			if not _near(screens, extra.c, extra.n):
				screens.append(extra)
	return screens

static func _faces(one: MeshInstance3D, xf: Transform3D, faces: Array) -> void:
	var mesh := one.mesh
	for s in mesh.get_surface_count():
		var arrays: Array = mesh.surface_get_arrays(s)
		var uv2: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2] if arrays[Mesh.ARRAY_TEX_UV2] != null else PackedVector2Array()
		var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR] if arrays[Mesh.ARRAY_COLOR] != null else PackedColorArray()
		if uv2.is_empty() and colors.is_empty():
			continue
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var norms: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL] if arrays[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
		var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		var count := idx.size() if not idx.is_empty() else verts.size()
		for i in range(0, count - 2, 3):
			var ia := idx[i] if not idx.is_empty() else i
			var ib := idx[i + 1] if not idx.is_empty() else i + 1
			var ic := idx[i + 2] if not idx.is_empty() else i + 2
			if not _screen_vert(uv2, colors, ia):
				continue
			var a := xf * verts[ia]
			var b := xf * verts[ib]
			var c := xf * verts[ic]
			var cross := (b - a).cross(c - a)
			var area := cross.length() * 0.5
			if area < 0.003:
				continue
			var n := cross.normalized()
			# Kit meshes wind the other way. The authored normal is the side that shows.
			if ia < norms.size() and ib < norms.size() and ic < norms.size():
				var authored := (xf.basis * ((norms[ia] + norms[ib] + norms[ic]) / 3.0))
				if authored.length() > 0.001 and n.dot(authored) < 0.0:
					n = -n
			faces.append({"n": n, "area": area, "c": (a + b + c) / 3.0, "a": a, "b": b, "d": c})

static func _cluster(faces: Array, mid: Vector3) -> Array:
	var used: Array[bool] = []
	used.resize(faces.size())
	var screens: Array = []
	for i in faces.size():
		if used[i]:
			continue
		used[i] = true
		var group: Array = [faces[i]]
		var box := AABB(faces[i].a, Vector3.ZERO).expand(faces[i].b).expand(faces[i].d)
		var grew := true
		while grew:
			grew = false
			for j in faces.size():
				if used[j]:
					continue
				if (faces[j].n as Vector3).dot(faces[i].n) < 0.92:
					continue
				if not box.grow(0.16).has_point(faces[j].c):
					continue
				used[j] = true
				group.append(faces[j])
				box = box.expand(faces[j].a).expand(faces[j].b).expand(faces[j].d)
				grew = true
		var area := 0.0
		var csum := Vector3.ZERO
		var nsum := Vector3.ZERO
		for g in group:
			area += g.area
			csum += g.c * g.area
			nsum += g.n * g.area
		if area < 0.015:
			continue
		var n: Vector3 = nsum.normalized()
		var centre: Vector3 = csum / area
		if n.y < -0.35:
			continue
		# Kit models face +Z. The reverse of a panel faces into the housing.
		if n.z < -0.35 and n.y < 0.45:
			continue
		# The top lip of a screen box is not the display. A flat tablet still is.
		if n.y > 0.85 and minf(box.size.x, box.size.z) < 0.12 and maxf(box.size.x, box.size.z) > 0.2:
			continue
		var up_hint := Vector3.UP if absf(n.y) < 0.92 else Vector3.FORWARD
		var right := up_hint.cross(n).normalized()
		var up := n.cross(right).normalized()
		var min_r := INF
		var max_r := -INF
		var min_u := INF
		var max_u := -INF
		for g in group:
			for p in [g.a, g.b, g.d]:
				var d: Vector3 = p - centre
				min_r = minf(min_r, d.dot(right))
				max_r = maxf(max_r, d.dot(right))
				min_u = minf(min_u, d.dot(up))
				max_u = maxf(max_u, d.dot(up))
		var w := max_r - min_r
		var h := max_u - min_u
		if w < 0.12 or h < 0.055:
			continue
		if minf(w, h) < 0.05:
			continue
		# Wide short strips are rack lights, not displays.
		if h < 0.08 and w > 0.55:
			continue
		if maxf(w, h) > 1.6 and minf(w, h) < 0.2:
			continue
		if n.y > 0.88 and w * h > 1.3:
			continue
		screens.append({"c": centre, "n": n, "w": w, "h": h})
	return screens

static func _screen_vert(uv2: PackedVector2Array, colors: PackedColorArray, ia: int) -> bool:
	if ia < uv2.size() and int(uv2[ia].x) == SCREEN_SLOT:
		return true
	if uv2.is_empty() and ia < colors.size() and int(round(colors[ia].r * 255.0 / 8.0)) == SCREEN_SLOT:
		return true
	return false

static func _near(screens: Array, at: Vector3, normal: Vector3 = Vector3.ZERO) -> bool:
	for screen in screens:
		if (screen.c as Vector3).distance_to(at) >= 0.12:
			continue
		if normal != Vector3.ZERO and (screen.n as Vector3).dot(normal) < 0.5:
			continue
		return true
	return false

static func _xform(root: Node, node: Node3D) -> Transform3D:
	if node == root:
		return Transform3D.IDENTITY
	var xf := Transform3D.IDENTITY
	var walk: Node = node
	while walk != null and walk != root:
		xf = (walk as Node3D).transform * xf
		walk = walk.get_parent()
	return xf
