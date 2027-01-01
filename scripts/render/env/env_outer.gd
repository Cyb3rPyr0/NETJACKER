class_name EnvOuter
extends RefCounted
## Detail on the outside of the room walls. Nothing is laid on the ground beyond them.

const Props := preload("res://scripts/render/test_prop_models.gd")
const Kit := preload("res://scripts/render/cutscene/cutscene_kit.gd")

const LOOKS: Dictionary = {
	"forge": {"mode": "panel", "plate": "gun", "face": "dark", "trim": "metal", "rib": "gunlight", "glow": "orange", "deep": "black"},
	"undercity": {"mode": "panel", "plate": "polymer", "face": "dark", "trim": "metal", "rib": "gun", "glow": "orange", "deep": "black"},
	"clinic": {"mode": "panel", "plate": "polymer", "face": "gunlight", "trim": "metal", "rib": "gun", "glow": "orange", "deep": "dark"},
	"vault": {"mode": "panel", "plate": "dark", "face": "gun", "trim": "metal", "rib": "gunlight", "glow": "orange", "deep": "black"},
	"market": {"mode": "later", "plate": "stone", "face": "dark", "trim": "steel", "rib": "iron", "glow": "glow_amber", "deep": "black"},
	"casino": {"mode": "later", "plate": "purple", "face": "dark", "trim": "brass", "rib": "steel", "glow": "glow_red", "deep": "black"},
	"transit": {"mode": "later", "plate": "grey", "face": "dark", "trim": "steel", "rib": "iron", "glow": "glow_amber", "deep": "black"},
	"station": {"mode": "later", "plate": "iron", "face": "dark", "trim": "chrome", "rib": "steel", "glow": "glow_cyan", "deep": "black"},
	"dojo": {"mode": "later", "plate": "cardboard", "face": "stone", "trim": "iron", "rib": "dark", "glow": "glow_amber", "deep": "black"},
	"plant": {"mode": "kit", "plate": "iron", "face": "grey", "trim": "steel", "rib": "dark", "glow": "glow_cyan", "deep": "black"},
	"armoury": {"mode": "kit", "plate": "iron", "face": "grey", "trim": "steel", "rib": "dark", "glow": "glow_amber", "deep": "black"},
	"archive": {"mode": "kit", "plate": "iron", "face": "grey", "trim": "steel", "rib": "dark", "glow": "glow_cyan", "deep": "black"},
	"factory": {"mode": "kit", "plate": "iron", "face": "grey", "trim": "steel", "rib": "dark", "glow": "glow_cyan", "deep": "black"},
	"hub": {"mode": "later", "plate": "iron", "face": "dark", "trim": "steel", "rib": "grey", "glow": "glow_cyan", "deep": "black"},
}

static var _look: Dictionary = {}
static var _mode := "panel"
static var _biome := "forge"
static var _st: SurfaceTool
static var _thick := 0.16


## Dresses the outer wall faces. Returns a few lamps so that face stays readable.
static func build(parent: Node3D, outline: PackedVector2Array, doors: Array, biome: String, seed_value: int) -> Array[Dictionary]:
	_biome = biome if LOOKS.has(biome) else "forge"
	_look = LOOKS[_biome]
	_mode = str(_look.mode)
	_thick = 0.62 if _mode == "kit" else EnvPanels.WALL_THICK
	var root := Node3D.new()
	root.name = "EnvOuter"
	parent.add_child(root)
	_st = SurfaceTool.new()
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lamps: Array[Dictionary] = []
	for i in outline.size():
		_run(outline[i], outline[(i + 1) % outline.size()], outline, doors, seed_value + i, lamps)
		_corner(outline, i)
	var drawn := MeshInstance3D.new()
	drawn.name = "OuterMesh"
	drawn.mesh = _st.commit()
	drawn.material_override = _paint()
	if _mode == "kit":
		drawn.layers = 2
	root.add_child(drawn)
	return lamps


static func _paint() -> Material:
	if _mode == "kit":
		return Kit.paint()
	return EnvPanels.material()


static func _height(inward: Vector2) -> float:
	if _mode == "kit" and inward.y < -0.7:
		return 0.82
	return EnvPanels.WALL_HEIGHT


static func _run(a: Vector2, b: Vector2, outline: PackedVector2Array, doors: Array, turn: int, lamps: Array[Dictionary]) -> void:
	var length: float = a.distance_to(b)
	if length < 0.4:
		return
	var dir: Vector2 = (b - a) / length
	var inward: Vector2 = EnvWalls.inward_of(a, b, outline)
	var outward: Vector2 = -inward
	var tall: float = _height(inward)
	var yaw: float = atan2(outward.x, outward.y)
	var gaps: Array = EnvWalls.gaps_on(a, b, doors)
	var cursor := 0.0
	while cursor < length - 0.05:
		var span: float = minf(EnvPanels.TILE, length - cursor)
		var mid: float = cursor + span * 0.5
		if not _near_gap(mid, gaps, span * 0.5 + 0.15):
			_bay(a + dir * mid, dir, outward, yaw, span, tall, turn + int(cursor))
		cursor += span
	for gap in gaps:
		_door(a + dir * float(gap.at), dir, outward, yaw, tall)
	if inward.y < -0.7:
		var lamp_at: Vector2 = (a + b) * 0.5 + outward * (_thick + 0.55)
		lamps.append({"at": Vector3(lamp_at.x, tall * 0.7, lamp_at.y), "kind": EnvLights.WALL})


static func _bay(at: Vector2, dir: Vector2, outward: Vector2, yaw: float, span: float, tall: float, turn: int) -> void:
	var face: Vector2 = at + outward * (_thick + 0.03)
	_box(Vector3(face.x, tall * 0.5, face.y), Vector3(span - 0.06, tall - 0.08, 0.06), str(_look.plate), yaw)
	_box(Vector3(face.x, tall - 0.08, face.y) + _out(outward, 0.03), Vector3(span - 0.02, 0.1, 0.08), str(_look.trim), yaw)
	_box(Vector3(face.x, 0.1, face.y) + _out(outward, 0.03), Vector3(span - 0.02, 0.16, 0.08), str(_look.deep), yaw)
	var inset: Vector2 = face + outward * 0.025
	_box(Vector3(inset.x, tall * 0.52, inset.y), Vector3(span - 0.38, tall * 0.58, 0.03), str(_look.face), yaw)
	if tall > 1.2:
		_box(Vector3(inset.x, tall * 0.72, inset.y) + _out(outward, 0.01), Vector3(span - 0.5, 0.05, 0.025), str(_look.glow), yaw)
		_rib(at, dir, outward, yaw, span, tall, turn)
	else:
		_box(Vector3(inset.x, 0.78, inset.y), Vector3(span - 0.3, 0.04, 0.03), str(_look.glow), yaw)
	_fitting(at, dir, outward, yaw, tall, turn)


static func _rib(at: Vector2, dir: Vector2, outward: Vector2, yaw: float, span: float, tall: float, turn: int) -> void:
	var seam: Vector2 = at - dir * (span * 0.5) + outward * (_thick + 0.05)
	_box(Vector3(seam.x, tall * 0.5, seam.y), Vector3(0.08, tall - 0.12, 0.07), str(_look.rib), yaw)
	if turn % 2 == 0:
		var vent: Vector2 = at + outward * (_thick + 0.07)
		_box(Vector3(vent.x, tall * 0.28, vent.y), Vector3(span * 0.42, 0.28, 0.04), str(_look.deep), yaw)
		for i in 3:
			_box(Vector3(vent.x, tall * 0.2 + i * 0.08, vent.y) + _out(outward, 0.015), Vector3(span * 0.34, 0.025, 0.02), str(_look.trim), yaw)


static func _fitting(at: Vector2, _dir: Vector2, outward: Vector2, yaw: float, tall: float, turn: int) -> void:
	if tall < 1.2:
		return
	var pick: int = turn % 4
	var mount: Vector2 = at + outward * (_thick + 0.08)
	match pick:
		0:
			_box(Vector3(mount.x, tall * 0.48, mount.y), Vector3(0.42, 0.55, 0.08), str(_look.trim), yaw)
			_box(Vector3(mount.x, tall * 0.48, mount.y) + _out(outward, 0.03), Vector3(0.22, 0.22, 0.04), str(_look.glow), yaw)
		1:
			_box(Vector3(mount.x, tall * 0.55, mount.y), Vector3(0.1, tall * 0.7, 0.1), str(_look.rib), yaw)
			_box(Vector3(mount.x, tall * 0.88, mount.y), Vector3(0.28, 0.1, 0.16), str(_look.trim), yaw)
		2:
			_box(Vector3(mount.x, tall * 0.38, mount.y), Vector3(0.7, 0.18, 0.07), str(_look.deep), yaw)
			_box(Vector3(mount.x, tall * 0.38, mount.y) + _out(outward, 0.02), Vector3(0.5, 0.06, 0.03), str(_look.glow), yaw)
		_:
			_box(Vector3(mount.x, tall * 0.62, mount.y), Vector3(0.5, 0.7, 0.06), str(_look.face), yaw)
			_box(Vector3(mount.x, tall * 0.9, mount.y), Vector3(0.18, 0.08, 0.08), str(_look.trim), yaw)


static func _door(at: Vector2, dir: Vector2, outward: Vector2, yaw: float, tall: float) -> void:
	var half: float = EnvPanels.DOOR_OPENING * 0.5 + 0.08
	var jamb_h: float = minf(tall, EnvPanels.DOOR_HEIGHT + 0.12)
	for side in [-1.0, 1.0]:
		var jamb: Vector2 = at + dir * side * half + outward * (_thick + 0.05)
		_box(Vector3(jamb.x, jamb_h * 0.5, jamb.y), Vector3(0.14, jamb_h, 0.1), str(_look.trim), yaw)
	if tall > jamb_h + 0.05:
		var lintel: Vector2 = at + outward * (_thick + 0.05)
		_box(Vector3(lintel.x, (tall + jamb_h) * 0.5, lintel.y), Vector3(half * 2.0 + 0.2, tall - jamb_h, 0.08), str(_look.plate), yaw)
	var lamp: Vector2 = at + outward * (_thick + 0.06)
	_box(Vector3(lamp.x, minf(tall - 0.08, jamb_h + 0.06), lamp.y), Vector3(0.7, 0.06, 0.05), str(_look.glow), yaw)


static func _corner(outline: PackedVector2Array, i: int) -> void:
	var before: Vector2 = EnvWalls.inward_of(outline[i - 1], outline[i], outline)
	var after: Vector2 = EnvWalls.inward_of(outline[i], outline[(i + 1) % outline.size()], outline)
	var outward: Vector2 = -(before + after).normalized()
	var south: bool = outward.y > 0.55
	var tall: float = 0.9 if _mode == "kit" and south else EnvPanels.WALL_HEIGHT
	var at: Vector2 = outline[i] + outward * (_thick + 0.08)
	_box(Vector3(at.x, tall * 0.5, at.y), Vector3(0.22, tall, 0.22), str(_look.trim))
	_box(Vector3(at.x, tall + 0.04, at.y), Vector3(0.28, 0.08, 0.28), str(_look.glow))


static func _near_gap(cursor: float, gaps: Array, reach: float) -> bool:
	for gap in gaps:
		if absf(float(gap.at) - cursor) < reach + EnvPanels.DOOR_OPENING * 0.5:
			return true
	return false


static func _out(outward: Vector2, dist: float) -> Vector3:
	return Vector3(outward.x, 0.0, outward.y) * dist


static func _box(at: Vector3, size: Vector3, paint: String, yaw: float = 0.0) -> void:
	var turn := Basis(Vector3.UP, yaw)
	var hx: float = size.x * 0.5
	var hy: float = size.y * 0.5
	var hz: float = size.z * 0.5
	var faces: Array = [
		[Vector3(-hx, -hy, hz), Vector3(hx, -hy, hz), Vector3(hx, hy, hz), Vector3(-hx, hy, hz), Vector3.BACK],
		[Vector3(hx, -hy, -hz), Vector3(-hx, -hy, -hz), Vector3(-hx, hy, -hz), Vector3(hx, hy, -hz), Vector3.FORWARD],
		[Vector3(hx, -hy, hz), Vector3(hx, -hy, -hz), Vector3(hx, hy, -hz), Vector3(hx, hy, hz), Vector3.RIGHT],
		[Vector3(-hx, -hy, -hz), Vector3(-hx, -hy, hz), Vector3(-hx, hy, hz), Vector3(-hx, hy, -hz), Vector3.LEFT],
		[Vector3(-hx, hy, hz), Vector3(hx, hy, hz), Vector3(hx, hy, -hz), Vector3(-hx, hy, -hz), Vector3.UP],
		[Vector3(-hx, -hy, -hz), Vector3(hx, -hy, -hz), Vector3(hx, -hy, hz), Vector3(-hx, -hy, hz), Vector3.DOWN],
	]
	for face in faces:
		var n: Vector3 = turn * (face[4] as Vector3)
		var p0: Vector3 = at + turn * (face[0] as Vector3)
		var p1: Vector3 = at + turn * (face[1] as Vector3)
		var p2: Vector3 = at + turn * (face[2] as Vector3)
		var p3: Vector3 = at + turn * (face[3] as Vector3)
		_tri(p0, p1, p2, n, paint)
		_tri(p0, p2, p3, n, paint)


static func _tri(a: Vector3, b: Vector3, c: Vector3, n: Vector3, paint: String) -> void:
	var slot: int = _slot(paint)
	for p in [a, b, c]:
		if _mode == "kit":
			_st.set_uv2(Vector2(slot, 0.0))
		elif _mode == "later":
			_st.set_color(Color8(slot * 8, 0, 0))
		else:
			_st.set_color(Color8(slot * 16, 0, 0))
		_st.set_normal(n)
		_st.add_vertex(p)


static func _slot(paint: String) -> int:
	if _mode == "kit":
		var names: Array[String] = ["white", "grey", "steel", "dark", "black", "teal", "red", "green", "yellow", "blue", "cardboard", "orange", "glow_cyan", "glow_green", "glow_red", "glow_amber", "screen", "glass", "purple", "chrome", "iron", "rust", "brass", "stone", "sewage", "verdigris", "paintred", "cloth"]
		var i: int = names.find(paint)
		return i if i >= 0 else 3
	if _mode == "later":
		var i: int = Props.KIT_TONES.keys().find(paint)
		return i if i >= 0 else 3
	var i: int = EnvPanels.PAINTS.find(paint)
	return i if i >= 0 else 4
