extends Node3D
## Boss exit. Two frames break up through the floor, then a digital portal tears open between them.

const Panels := preload("res://scripts/render/env/env_panels.gd")
const Sfx := preload("res://scripts/render/test_sfx.gd")
const SHADER: Shader = preload("res://scripts/render/test_portal.gdshader")
const HEIGHT: float = 5.0
const SPAN: float = 4.6
const RISE: float = 1.35
const FILL: float = 1.05
const SLOT: float = 0.35
const Art := preload("res://scripts/render/hud/hud_art.gd")

## Portal colours by destination: the face, then the rim. The workshop is green, a colour no other portal uses.
const NEXT_FLOOR: Array[Color] = [Color(0.18, 0.84, 0.96), Color(0.96, 0.76, 0.24)]
const WORKSHOP: Array[Color] = [Color(0.22, 0.95, 0.48), Color(0.82, 1.0, 0.86)]

signal opened

var ready_to_leave: bool = false
## The second of a pair leaves the sounds and the jolt to the first.
var quiet: bool = false
## False while the player stands where the portal rose, until they step out.
var armed: bool = true
var _signs: Array[Label3D] = []

var _left: Node3D
var _right: Node3D
var _bar: Node3D
var _face: MeshInstance3D
var _mat: ShaderMaterial
var _time: float = 0.0
var _skip: bool = false
var _broke: bool = false
var _lit: bool = false
var _bits: Array[Dictionary] = []
## Frame lights tinted to the destination once the portal is labelled.
var _glows: Array[StandardMaterial3D] = []

func setup(instant: bool) -> void:
	_skip = instant
	_slot(-SPAN * 0.5)
	_slot(SPAN * 0.5)
	_left = _frame()
	_right = _frame()
	add_child(_left)
	add_child(_right)
	_left.position = Vector3(-SPAN * 0.5, -HEIGHT, 0.0)
	_right.position = Vector3(SPAN * 0.5, -HEIGHT, 0.0)
	_bar = _crossbar()
	add_child(_bar)
	_bar.position = Vector3(0.0, -0.5, 0.0)
	_face = MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(SPAN - 0.85, HEIGHT - 0.85)
	_face.mesh = quad
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_mat.set_shader_parameter("face_size", quad.size)
	_face.material_override = _mat
	_face.position = Vector3(0.0, HEIGHT * 0.48, 0.02)
	add_child(_face)
	if instant:
		_finish()

## Names where the portal leads and colours it to match.
func label(title: String, under: String, tone: Color, edge: Color) -> void:
	_mat.set_shader_parameter("tone", Vector3(tone.r, tone.g, tone.b))
	_mat.set_shader_parameter("edge", Vector3(edge.r, edge.g, edge.b))
	for glow in _glows:
		glow.albedo_color = tone
		glow.emission = tone
	_sign(title, HEIGHT * 0.6, 0.0072, tone.lerp(Color.WHITE, 0.45))
	_sign(under, HEIGHT * 0.38, 0.0058, Art.PALE)

func retitle(under: String) -> void:
	if _signs.size() > 1:
		_signs[1].text = under

func _sign(text: String, y: float, size: float, colour: Color) -> void:
	var made := Label3D.new()
	made.text = text
	made.font = Art.FONT_SLANT
	made.font_size = 72
	made.pixel_size = size
	made.modulate = colour
	made.outline_modulate = Art.INK
	made.outline_size = 18
	made.position = Vector3(0.0, y, 0.4)
	made.visible = ready_to_leave
	add_child(made)
	_signs.append(made)

func _process(delta: float) -> void:
	if _skip:
		if _mat != null:
			_mat.set_shader_parameter("pulse", 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.0024))
		return
	_time += delta
	var rise: float = 0.0
	if _time > SLOT:
		if not _broke:
			_broke = true
			_burst()
			var cam: Node = get_viewport().get_camera_3d()
			if not quiet:
				Sfx.cue(self, "portal-rise", -4.0, 1.0, 0.0)
			if not quiet and cam != null and cam.has_method("jolt"):
				cam.call("jolt", 0.22)
		rise = clampf((_time - SLOT) / RISE, 0.0, 1.0)
		rise = 1.0 - pow(1.0 - rise, 3.0)
		if rise > 0.9:
			rise = 1.0 + sin((rise - 0.9) / 0.1 * PI) * 0.035
	var y: float = lerpf(-HEIGHT, 0.0, minf(rise, 1.0))
	if rise > 1.0:
		y = (rise - 1.0) * 8.0
	_left.position.y = y
	_right.position.y = y
	_bar.position.y = lerpf(-0.5, HEIGHT - 0.18, clampf((rise - 0.5) / 0.5, 0.0, 1.0))
	var fill: float = 0.0
	if _time > SLOT + RISE:
		if not _lit:
			_lit = true
			if not quiet:
				Sfx.cue(self, "portal-open", -5.0, 1.0, 0.0)
		fill = clampf((_time - SLOT - RISE) / FILL, 0.0, 1.0)
		fill = fill * fill * (3.0 - 2.0 * fill)
	_mat.set_shader_parameter("fill", fill)
	_mat.set_shader_parameter("pulse", 0.5 + 0.5 * sin(_time * 2.2))
	if fill > 0.02:
		for made in _signs:
			made.visible = true
	_step_bits(delta)
	if fill >= 1.0 and not ready_to_leave:
		_finish()

func contains(at: Vector3) -> bool:
	var inside := covers(at)
	if not inside:
		armed = true
	return ready_to_leave and armed and inside

func covers(at: Vector3, margin: float = 0.0) -> bool:
	var local: Vector3 = to_local(at)
	return absf(local.x) < SPAN * 0.38 + margin and absf(local.z) < 1.15 + margin and local.y < HEIGHT

func _finish() -> void:
	_left.position.y = 0.0
	_right.position.y = 0.0
	_bar.position.y = HEIGHT - 0.18
	_mat.set_shader_parameter("fill", 1.0)
	ready_to_leave = true
	for made in _signs:
		made.visible = true
	_skip = true
	opened.emit()

func _frame() -> Node3D:
	var root := Node3D.new()
	var parts: Array = [
		[Vector3(0.0, HEIGHT * 0.5, 0.0), Vector3(0.62, HEIGHT - 0.15, 0.5), "gun"],
		[Vector3(0.0, 0.1, 0.0), Vector3(1.28, 0.2, 1.12), "dark"],
		[Vector3(0.0, 0.28, 0.0), Vector3(1.12, 0.16, 0.96), "gunlight"],
		[Vector3(0.0, 0.42, 0.0), Vector3(0.92, 0.1, 0.78), "metal"],
		[Vector3(0.0, HEIGHT - 0.22, 0.0), Vector3(0.98, 0.16, 0.82), "gunlight"],
		[Vector3(0.0, HEIGHT - 0.06, 0.0), Vector3(1.12, 0.14, 0.94), "metal"],
		[Vector3(0.28, HEIGHT * 0.5, 0.0), Vector3(0.1, HEIGHT - 1.05, 0.56), "metal"],
		[Vector3(-0.28, HEIGHT * 0.5, 0.0), Vector3(0.1, HEIGHT - 1.05, 0.56), "metal"],
		[Vector3(0.0, HEIGHT * 0.5, -0.28), Vector3(0.46, HEIGHT - 1.1, 0.08), "dark"],
	]
	# Collars, vents, clamps, a conduit and a service plate, at the pedestal's level of fittings.
	for y in [1.15, 2.5, 3.85]:
		parts.append([Vector3(0.0, y, 0.0), Vector3(0.86, 0.14, 0.72), "gunlight"])
		parts.append([Vector3(0.0, y, 0.37), Vector3(0.42, 0.05, 0.04), "ink"])
		parts.append([Vector3(0.0, y, 0.4), Vector3(0.28, 0.025, 0.03), "metal"])
	for y in [1.7, 3.15]:
		parts.append([Vector3(0.0, y, 0.28), Vector3(0.4, 0.42, 0.05), "dark"])
		for i in 4:
			parts.append([Vector3(0.0, y - 0.14 + i * 0.09, 0.32), Vector3(0.3, 0.035, 0.03), "ink"])
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			parts.append([Vector3(sx * 0.5, 0.22, sz * 0.44), Vector3(0.16, 0.14, 0.16), "ink"])
			parts.append([Vector3(sx * 0.5, 0.32, sz * 0.44), Vector3(0.08, 0.08, 0.08), "gunlight"])
			parts.append([Vector3(sx * 0.28, HEIGHT - 0.28, sz * 0.32), Vector3(0.1, 0.1, 0.1), "gunlight"])
		parts.append([Vector3(sx * 0.36, 2.05, 0.3), Vector3(0.07, 0.07, 0.05), "metal"])
		parts.append([Vector3(sx * 0.36, 3.45, 0.3), Vector3(0.07, 0.07, 0.05), "metal"])
		parts.append([Vector3(sx * 0.34, HEIGHT * 0.5, 0.0), Vector3(0.08, HEIGHT - 1.3, 0.1), "dark"])
	parts.append([Vector3(0.0, 4.45, 0.3), Vector3(0.36, 0.62, 0.06), "dark"])
	parts.append([Vector3(0.0, 4.45, 0.34), Vector3(0.28, 0.54, 0.04), "metal"])
	parts.append([Vector3(0.0, 4.62, 0.37), Vector3(0.16, 0.06, 0.03), "gunlight"])
	for i in 3:
		parts.append([Vector3(0.0, 4.28 + i * 0.07, 0.37), Vector3(0.16, 0.025, 0.025), "ink"])
	parts.append([Vector3(0.18, 2.4, -0.34), Vector3(0.08, 2.8, 0.08), "metal"])
	parts.append([Vector3(0.18, 1.3, -0.34), Vector3(0.12, 0.08, 0.12), "gunlight"])
	parts.append([Vector3(0.18, 3.5, -0.34), Vector3(0.12, 0.08, 0.12), "gunlight"])
	root.add_child(Panels.single(Panels.boxes(parts), Transform3D.IDENTITY))
	_glow(root, Vector3(0.0, HEIGHT * 0.52, 0.36), Vector3(0.09, HEIGHT - 1.2, 0.04))
	_glow(root, Vector3(0.0, 0.32, 0.52), Vector3(0.5, 0.04, 0.035))
	_glow(root, Vector3(0.0, HEIGHT - 0.08, 0.44), Vector3(0.56, 0.04, 0.035))
	return root

func _crossbar() -> Node3D:
	var root := Node3D.new()
	var parts: Array = [
		[Vector3(0.0, 0.0, 0.0), Vector3(SPAN + 0.7, 0.34, 0.48), "gun"],
		[Vector3(0.0, 0.22, 0.0), Vector3(SPAN + 0.95, 0.1, 0.6), "gunlight"],
		[Vector3(0.0, -0.2, 0.0), Vector3(SPAN + 0.55, 0.08, 0.4), "metal"],
		[Vector3(-SPAN * 0.5 - 0.12, 0.0, 0.0), Vector3(0.38, 0.58, 0.72), "gunlight"],
		[Vector3(SPAN * 0.5 + 0.12, 0.0, 0.0), Vector3(0.38, 0.58, 0.72), "gunlight"],
	]
	for x in [-1.7, -0.85, 0.0, 0.85, 1.7]:
		parts.append([Vector3(x, 0.0, 0.26), Vector3(0.1, 0.26, 0.05), "ink"])
		parts.append([Vector3(x, 0.26, 0.22), Vector3(0.08, 0.06, 0.06), "metal"])
		parts.append([Vector3(x, -0.22, 0.18), Vector3(0.14, 0.06, 0.08), "gunlight"])
	for side in [-1.0, 1.0]:
		parts.append([Vector3(side * (SPAN * 0.5 + 0.12), 0.22, 0.28), Vector3(0.16, 0.08, 0.04), "ink"])
		parts.append([Vector3(side * (SPAN * 0.5 + 0.12), -0.08, 0.3), Vector3(0.1, 0.1, 0.04), "gunlight"])
	root.add_child(Panels.single(Panels.boxes(parts), Transform3D.IDENTITY))
	_glow(root, Vector3(0.0, -0.16, 0.28), Vector3(SPAN - 0.35, 0.035, 0.03))
	return root

func _slot(x: float) -> void:
	var parts: Array = [
		[Vector3(0.0, 0.025, 0.0), Vector3(1.42, 0.05, 1.26), "dark"],
		[Vector3(0.0, 0.055, 0.0), Vector3(1.18, 0.03, 1.02), "metal"],
		[Vector3(0.0, 0.07, 0.0), Vector3(0.92, 0.025, 0.78), "ink"],
	]
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			parts.append([Vector3(sx * 0.58, 0.06, sz * 0.5), Vector3(0.08, 0.04, 0.08), "gunlight"])
	var slot: MeshInstance3D = Panels.single(Panels.boxes(parts), Transform3D.IDENTITY)
	slot.position = Vector3(x, 0.0, 0.0)
	add_child(slot)
	_glow(self, Vector3(x, 0.075, 0.0), Vector3(0.7, 0.02, 0.56))

func _glow(host: Node3D, at: Vector3, size: Vector3) -> void:
	var lamp := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	lamp.mesh = box
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = Color(1.0, 0.45, 0.2)
	paint.emission_enabled = true
	paint.emission = Color(1.0, 0.45, 0.2)
	paint.emission_energy_multiplier = 2.4
	lamp.material_override = paint
	lamp.position = at
	lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(lamp)
	_glows.append(paint)

func _burst() -> void:
	for side in [-1.0, 1.0]:
		for i in 4:
			var parts: Array = [[Vector3.ZERO, Vector3(0.38, 0.16, 0.28), "gunlight" if i % 2 == 0 else "dark"]]
			var bit: MeshInstance3D = Panels.single(Panels.boxes(parts), Transform3D.IDENTITY)
			bit.position = Vector3(side * SPAN * 0.5, 0.08, 0.0)
			add_child(bit)
			var outward := Vector3(side * (1.1 + float(i) * 0.3), 2.1 + float(i) * 0.4, 0.6 + float(i) * 0.25)
			_bits.append({"node": bit, "vel": outward, "life": 0.7})

func _step_bits(delta: float) -> void:
	for bit in _bits:
		var node: MeshInstance3D = bit.node
		if node == null or not is_instance_valid(node):
			continue
		bit.life = float(bit.life) - delta
		var vel: Vector3 = bit.vel
		vel.y -= 9.0 * delta
		bit.vel = vel
		node.position += vel * delta
		if float(bit.life) <= 0.0:
			node.visible = false
