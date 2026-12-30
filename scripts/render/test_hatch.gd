extends Node3D
## A trapdoor under an item room or shop pedestal. It opens, lowers the pedestal into a shaft and shuts again.
## It cuts its own opening in the floor through env_hatch.gdshaderinc, so it works on every floor.

const SHADER: Shader = preload("res://scripts/render/test_hatch.gdshader")
const KIT: Shader = preload("res://scripts/render/test_kit.gdshader")
const Toon := preload("res://scripts/render/test_toon.gd")
const Sfx := preload("res://scripts/render/test_sfx.gd")
const SLOTS: Array[String] = ["hatch_a", "hatch_b", "hatch_c", "hatch_d", "hatch_e", "hatch_f"]
const HALF := 0.56
const RIM := 0.16
const DEPTH := 2.4
const DOOR := 0.08
const LENGTH := 2.9
const FRAME := 0
const PLATE := 1
const TRIM := 2
const DARK := 3
const INK := 4
const GLOW := 5

## Frame, plate, trim, dark, ink, glow, height of the floor, grain.
const LOOKS: Dictionary = {
	"forge": ["2e2e30", "242426", "5e4a26", "121214", "0a0a0a", "35d6ff", 0.014, 0.08],
	"undercity": ["6e6252", "55585a", "9a7a3a", "1e1a16", "0c0a08", "ffb030", 0.026, 0.22],
	"clinic": ["3e7c7a", "a4aeae", "a8342e", "2a3236", "141a1a", "35d6ff", 0.011, 0.05],
	"vault": ["465064", "2a3140", "9a7e34", "12161e", "080a10", "35d6ff", 0.011, 0.06],
}

const Kit := preload("res://scripts/render/env/themes/kit.gd")

static func has_look(biome: String) -> bool:
	return LOOKS.has(biome) or Kit.FLOORS.has(biome)

static func look_of(biome: String) -> Array:
	return LOOKS[biome] if LOOKS.has(biome) else Kit.FLOORS[biome].HATCH

static var _meshes: Dictionary = {}
static var _sinking: Dictionary = {}

var _slot := 0
var _biome := "forge"
var _level := 0.0
var _paints: Array[ShaderMaterial] = []
var _doors: Array[Node3D] = []
var _bolts: Array[Node3D] = []
var _lift: Node3D
var _item: Node3D
var _item_from := 0.0
var _light: OmniLight3D
var _time := -1.0
var _sound := false
var _shut := false
var _opened := false

## `lift` carries the pedestal and `item` is what sinks with it, if anything.
func setup(slot: int, biome: String, at: Vector3) -> void:
	_slot = slot
	_biome = biome if has_look(biome) else "forge"
	_level = look_of(_biome)[6]
	position = Vector3(at.x, 0.0, at.z)
	var body := Node3D.new()
	body.position.y = _level
	add_child(body)
	var centre := Vector3(at.x, _level, at.z)
	var fixed := _paint(centre, false)
	var moving := _paint(centre, true)
	_part(body, "frame", fixed)
	_part(body, "shaft", moving)
	for side in [-1.0, 1.0]:
		var door := _part(body, "door", moving)
		door.rotation.y = 0.0 if side > 0.0 else PI
		_doors.append(door)
		var bolt := _part(body, "bolt", fixed)
		bolt.rotation.y = 0.0 if side > 0.0 else PI
		_bolts.append(bolt)
	RenderingServer.global_shader_parameter_set(SLOTS[_slot], Vector4(at.x, at.z, HALF, 1.0))
	_pose(0.0, 0.0, 0.0, 0.8)

func _exit_tree() -> void:
	RenderingServer.global_shader_parameter_set(SLOTS[_slot], Vector4.ZERO)

## Shows the hatch already shut, for a room visited again.
func seal() -> void:
	_pose(0.0, 0.0, 0.0, 0.0)
	set_process(false)

func lower(lift: Node3D, item: Node3D, delay: float, sound: bool) -> void:
	_lift = lift
	_item = item
	_sound = sound
	_time = -delay
	var centre := Vector3(position.x, _level, position.z)
	_sink_paint(lift, centre)
	if item != null:
		_item_from = item.position.y
		_sink_paint(item, centre)
	_light = OmniLight3D.new()
	_light.light_color = Color(look_of(_biome)[5])
	_light.omni_range = 3.2
	_light.light_energy = 0.0
	_light.position.y = 0.5
	add_child(_light)
	preload("res://scripts/render/env/env_lamp_map.gd").live(_light)

func _process(delta: float) -> void:
	if _lift == null:
		return
	_time += delta
	var t := _time
	if t < 0.0:
		return
	if not _opened and t >= 0.3:
		_opened = true
		if _sound:
			_play("hatch-open")
	if not _shut and t >= 2.45:
		_shut = true
		if _sound:
			_play("hatch-close")
	var unlock := _span(t, 0.0, 0.3) - _span(t, 2.5, 2.7)
	var drop := _span(t, 0.25, 0.45) - _span(t, 2.35, 2.5)
	var open := _span(t, 0.4, 0.95) - _span(t, 1.9, 2.4)
	var glow := 0.8
	if t < 0.4:
		glow = 1.0 if fmod(t, 0.14) < 0.08 else 0.25
	elif t < 2.5:
		glow = 1.0
	else:
		glow = 1.0 - _span(t, 2.5, LENGTH)
	_pose(unlock, drop, open, glow)
	_light.light_energy = open * 1.6
	# A shudder as the locks let go, a small lift to free the doors, then down the shaft.
	var shake := (1.0 - _span(t, 0.0, 0.35)) * 0.018
	var rise := _span(t, 0.2, 0.45) * 0.08
	var fall := clampf((t - 0.85) / 1.05, 0.0, 1.0)
	fall = fall * fall * (3.0 - 2.0 * fall)
	_lift.position = Vector3(sin(t * 90.0) * shake, rise - fall * 2.5, cos(t * 70.0) * shake)
	_lift.visible = fall < 1.0
	if _item != null:
		# The item left behind settles onto its pedestal and folds down to fit the shaft.
		var tuck := _span(t, 0.1, 0.8)
		_item.position.y = lerpf(_item_from, 1.7, tuck)
		_item.scale = Vector3.ONE * lerpf(1.0, 0.55, tuck) * lerpf(1.0, 0.05, smoothstep(0.5, 1.0, fall))
	if t >= LENGTH:
		_lift.get_parent().queue_free()
		_lift = null
		_light.queue_free()
		seal()

func _play(id: String) -> void:
	Sfx.cue(self, id, -8.0)

static func _span(t: float, from: float, to: float) -> float:
	return smoothstep(from, to, t)

func _pose(unlock: float, drop: float, open: float, glow: float) -> void:
	for i in 2:
		var side := 1.0 if i == 0 else -1.0
		_doors[i].position = Vector3(side * open * (HALF + 0.02), -drop * (DOOR + 0.01), 0.0)
		_doors[i].visible = open < 0.999
		_bolts[i].position = Vector3(0.0, 0.0, side * unlock * 0.1)
	for paint in _paints:
		paint.set_shader_parameter("glow_power", glow)

func _paint(centre: Vector3, clipped: bool) -> ShaderMaterial:
	var look: Array = look_of(_biome)
	var tones := PackedColorArray()
	for i in 6:
		tones.append(Color(look[i]))
	var paint := ShaderMaterial.new()
	paint.shader = SHADER
	paint.set_shader_parameter("tones", tones)
	paint.set_shader_parameter("glow", Color(look[5]))
	paint.set_shader_parameter("centre", centre)
	paint.set_shader_parameter("half_width", HALF)
	paint.set_shader_parameter("depth", DEPTH)
	paint.set_shader_parameter("grain", look[7])
	paint.set_shader_parameter("clipped", clipped)
	_paints.append(paint)
	return paint

## Swaps in copies of the toon paints that hide and darken whatever is down the shaft.
func _sink_paint(root: Node3D, centre: Vector3) -> void:
	var made: Dictionary = {}
	for node in root.find_children("*", "GeometryInstance3D", true, false):
		(node as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mesh := node as MeshInstance3D
		if mesh == null:
			continue
		for i in mesh.get_surface_override_material_count():
			var old := mesh.get_surface_override_material(i) as ShaderMaterial
			if old == null:
				continue
			if not made.has(old):
				made[old] = _sink_copy(old, centre)
			mesh.set_surface_override_material(i, made[old])

func _sink_copy(old: ShaderMaterial, centre: Vector3) -> ShaderMaterial:
	if not old.shader in [Toon.TOON, Toon.OUTLINE, KIT]:
		return old
	if not _sinking.has(old.shader):
		var code: String = old.shader.code
		var head := "uniform vec3 hatch_centre;\nuniform float hatch_half = 0.56;\nvarying vec3 hatch_at;\n"
		if code.contains("void vertex() {"):
			code = code.replace("void vertex() {", head + "void vertex() {")
			code = code.replace("// hatch_hook", "hatch_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;")
		else:
			code = code.replace("void fragment() {", head + "void vertex() {\n\thatch_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;\n}\nvoid fragment() {")
		code = code.replace("void fragment() {", """void fragment() {
	float below = hatch_centre.y - hatch_at.y;
	if (below > 0.0) {
		vec3 eye = INV_VIEW_MATRIX[3].xyz;
		vec2 hit = mix(eye, hatch_at, (eye.y - hatch_centre.y) / max(eye.y - hatch_at.y, 0.0001)).xz - hatch_centre.xz;
		if (max(abs(hit.x), abs(hit.y)) > hatch_half) {
			discard;
		}
	}
	float fade = 1.0 - smoothstep(0.1, 2.2, below) * 0.85;""")
		var end := code.rfind("}")
		code = code.substr(0, end) + "\tALBEDO *= fade;\n" + ("\tEMISSION *= fade;\n" if old.shader != Toon.OUTLINE else "") + "}\n"
		var shader := Shader.new()
		shader.code = code
		_sinking[old.shader] = shader
	var copy := old.duplicate() as ShaderMaterial
	copy.shader = _sinking[old.shader]
	copy.set_shader_parameter("hatch_centre", centre)
	copy.set_shader_parameter("hatch_half", HALF)
	if old.next_pass is ShaderMaterial:
		copy.next_pass = _sink_copy(old.next_pass, centre)
	return copy

func _part(parent: Node3D, kind: String, paint: ShaderMaterial) -> MeshInstance3D:
	var key := _biome + kind
	if not _meshes.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		match kind:
			"frame":
				_frame(st, _biome)
			"shaft":
				_shaft(st)
			"door":
				_door(st, _biome)
			"bolt":
				_box(st, Vector3(0, 0.03, HALF + 0.01), Vector3(0.2, 0.04, 0.16), INK)
				_box(st, Vector3(0, 0.035, HALF + 0.01), Vector3(0.16, 0.04, 0.12), TRIM)
		_meshes[key] = st.commit()
	var mesh := MeshInstance3D.new()
	mesh.mesh = _meshes[key]
	mesh.material_override = paint
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mesh)
	return mesh

static func _ring(st: SurfaceTool, inner: float, outer: float, y: float, h: float, tone: int) -> void:
	var mid := (inner + outer) * 0.5
	var w := outer - inner
	for s in [-1.0, 1.0]:
		_box(st, Vector3(0, y, s * mid), Vector3(outer * 2.0, h, w), tone)
		_box(st, Vector3(s * mid, y, 0), Vector3(w, h, inner * 2.0), tone)

static func _frame(st: SurfaceTool, biome: String) -> void:
	var out := HALF + RIM
	_ring(st, HALF, out + 0.025, 0.0, 0.02, INK)
	_ring(st, HALF, out, 0.0, 0.04, FRAME)
	_ring(st, HALF, HALF + 0.025, 0.0, 0.048, INK)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var c := Vector3(sx, 0.022, sz) * Vector3(HALF + RIM * 0.55, 1, HALF + RIM * 0.55)
			_box(st, c, Vector3(0.1, 0.012, 0.1), INK)
			_box(st, c + Vector3.UP * 0.006, Vector3(0.06, 0.012, 0.06), GLOW if (biome in ["vault", "clinic"] or Kit.FLOORS.has(biome)) else TRIM)
		# Running lights along the sides the doors slide under.
		for k in [-1.0, 1.0]:
			_box(st, Vector3(sx * (HALF + RIM * 0.55), 0.022, k * 0.25), Vector3(0.04, 0.01, 0.3), GLOW)
			_box(st, Vector3(k * 0.32, 0.022, sx * (HALF + RIM * 0.55)), Vector3(0.24, 0.01, 0.05), TRIM)
	if biome == "undercity":
		for i in 5:
			var a := -0.4 + i * 0.2
			for s in [-1.0, 1.0]:
				_box(st, Vector3(s * (HALF + RIM * 0.55), 0.021, a), Vector3(RIM * 0.9, 0.004, 0.015), INK)

static func _shaft(st: SurfaceTool) -> void:
	var w := HALF
	for s in [-1.0, 1.0]:
		_box(st, Vector3(0, -DEPTH * 0.5, s * (w + 0.05)), Vector3(w * 2.0 + 0.2, DEPTH, 0.1), DARK)
		_box(st, Vector3(s * (w + 0.05), -DEPTH * 0.5, 0), Vector3(0.1, DEPTH, w * 2.0), DARK)
		# Guide rails.
		for k in [-0.3, 0.3]:
			_box(st, Vector3(k, -DEPTH * 0.5 - 0.1, s * (w - 0.03)), Vector3(0.08, DEPTH - 0.2, 0.06), FRAME)
			_box(st, Vector3(s * (w - 0.03), -DEPTH * 0.5 - 0.1, k), Vector3(0.06, DEPTH - 0.2, 0.08), FRAME)
	for i in 6:
		_ring(st, w - 0.02, w, -0.3 - i * 0.36, 0.05, GLOW if i == 0 or i == 3 else PLATE)
	_box(st, Vector3(0, -DEPTH, 0), Vector3(w * 2.0, 0.05, w * 2.0), INK)

## The east leaf. The west leaf is the same one turned round.
static func _door(st: SurfaceTool, biome: String) -> void:
	var w := HALF
	_box(st, Vector3(w * 0.5, -DOOR * 0.5, 0), Vector3(w, DOOR, w * 2.0), INK)
	_box(st, Vector3(w * 0.5, -0.002, 0), Vector3(w - 0.03, 0.01, w * 2.0 - 0.03), PLATE)
	var y := 0.005
	if Kit.FLOORS.has(biome):
		# Each mark is [x, z, width, depth, tone, turn].
		for mark in look_of(biome)[8]:
			_box(st, Vector3(mark[0], y + (0.003 if mark[4] == GLOW else 0.0), mark[1]), Vector3(mark[2], 0.008, mark[3]), mark[4], mark[5] if mark.size() > 5 else 0.0)
		return
	match biome:
		"undercity":
			for i in 4:
				_box(st, Vector3(w * 0.5, y, -0.39 + i * 0.26), Vector3(w - 0.04, 0.006, 0.02), INK)
			_box(st, Vector3(0.4, y, 0), Vector3(0.08, 0.01, w * 2.0 - 0.1), TRIM)
			for i in 5:
				_box(st, Vector3(0.4, y + 0.005, -0.44 + i * 0.22), Vector3(0.035, 0.008, 0.035), DARK)
			_box(st, Vector3(0.12, y, 0), Vector3(0.05, 0.01, 0.5), FRAME)
		"clinic":
			_box(st, Vector3(0.16, y, 0), Vector3(0.3, 0.006, 0.14), TRIM)
			_box(st, Vector3(0.075, y, 0), Vector3(0.13, 0.006, 0.6), TRIM)
			_box(st, Vector3(0.46, y, 0), Vector3(0.06, 0.006, w * 2.0 - 0.16), FRAME)
		"vault":
			for i in 6:
				_box(st, Vector3(0.3, y, -0.375 + i * 0.15), Vector3(0.3, 0.006, 0.06), INK)
			_box(st, Vector3(0.07, y, 0), Vector3(0.03, 0.008, 0.7), GLOW)
			for s in [-1.0, 1.0]:
				_box(st, Vector3(0.28, y, s * 0.5), Vector3(0.44, 0.006, 0.04), TRIM)
		_:
			for i in 4:
				_box(st, Vector3(0.1, y, -0.36 + i * 0.24), Vector3(0.1, 0.006, 0.07), TRIM, 0.6)
			for s in [-1.0, 1.0]:
				_box(st, Vector3(0.36, y, s * 0.3), Vector3(0.22, 0.006, 0.26), INK)
				_box(st, Vector3(0.36, y + 0.003, s * 0.3), Vector3(0.18, 0.006, 0.22), FRAME)
			_box(st, Vector3(0.36, y, 0), Vector3(0.2, 0.008, 0.04), GLOW)

static func _box(st: SurfaceTool, at: Vector3, size: Vector3, tone: int, yaw: float = 0.0) -> void:
	var h := size * 0.5
	var turn := Basis(Vector3.UP, yaw)
	st.set_color(Color8(tone * 16, 0, 0))
	for axis in 3:
		for s in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[axis] = s
			var u := Vector3.ZERO
			u[(axis + 1) % 3] = 1.0
			var v := n.cross(u)
			var c := n * h
			var a := u * h
			var b := v * h
			st.set_normal(turn * n)
			# Clockwise seen from outside.
			for p in [c - a - b, c - a + b, c + a + b, c - a - b, c + a + b, c + a - b]:
				st.add_vertex(at + turn * p)
