extends Node3D
## Boss exit. Two frames break up through the floor, then a digital portal fills between them.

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
	_face.material_override = _mat
	_face.position = Vector3(0.0, HEIGHT * 0.48, 0.02)
	add_child(_face)
	if instant:
		_finish()

## Names where the portal leads and colours it to match.
func label(title: String, under: String, tone: Color, edge: Color) -> void:
	_mat.set_shader_parameter("tone", Vector3(tone.r, tone.g, tone.b))
	_mat.set_shader_parameter("edge", Vector3(edge.r, edge.g, edge.b))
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
		[Vector3(0.0, HEIGHT * 0.5, 0.0), Vector3(0.78, HEIGHT, 0.62), "gun"],
		[Vector3(0.0, 0.18, 0.0), Vector3(1.2, 0.36, 1.05), "gunlight"],
		[Vector3(0.0, HEIGHT - 0.16, 0.0), Vector3(1.05, 0.28, 0.78), "gunlight"],
		[Vector3(0.34, HEIGHT * 0.52, 0.28), Vector3(0.08, HEIGHT - 0.9, 0.06), "orange"],
		[Vector3(-0.34, HEIGHT * 0.52, 0.28), Vector3(0.08, HEIGHT - 0.9, 0.06), "orange"],
		[Vector3(0.0, 1.15, 0.33), Vector3(0.5, 0.08, 0.05), "orange"],
		[Vector3(0.0, 2.55, 0.33), Vector3(0.5, 0.08, 0.05), "orange"],
		[Vector3(0.0, 3.95, 0.33), Vector3(0.5, 0.08, 0.05), "orange"],
		[Vector3(0.22, HEIGHT * 0.5, -0.28), Vector3(0.1, HEIGHT - 0.8, 0.08), "metal"],
	]
	root.add_child(Panels.single(Panels.boxes(parts), Transform3D.IDENTITY))
	return root

func _crossbar() -> Node3D:
	var root := Node3D.new()
	var parts: Array = [
		[Vector3(0.0, 0.0, 0.0), Vector3(SPAN + 0.85, 0.42, 0.55), "gun"],
		[Vector3(0.0, 0.26, 0.0), Vector3(SPAN + 1.05, 0.12, 0.68), "gunlight"],
		[Vector3(0.0, -0.18, 0.24), Vector3(SPAN - 0.15, 0.07, 0.06), "orange"],
		[Vector3(-SPAN * 0.5 - 0.15, 0.0, 0.0), Vector3(0.34, 0.55, 0.7), "gunlight"],
		[Vector3(SPAN * 0.5 + 0.15, 0.0, 0.0), Vector3(0.34, 0.55, 0.7), "gunlight"],
	]
	root.add_child(Panels.single(Panels.boxes(parts), Transform3D.IDENTITY))
	return root

func _slot(x: float) -> void:
	var parts: Array = [
		[Vector3(0.0, 0.03, 0.0), Vector3(1.35, 0.06, 1.2), "dark"],
		[Vector3(0.0, 0.07, 0.0), Vector3(1.05, 0.04, 0.9), "orange"],
	]
	var slot: MeshInstance3D = Panels.single(Panels.boxes(parts), Transform3D.IDENTITY)
	slot.position = Vector3(x, 0.0, 0.0)
	add_child(slot)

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
