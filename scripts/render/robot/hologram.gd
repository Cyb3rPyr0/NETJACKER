extends Node3D
## A finished run's build, projected as a hologram that slowly turns.

const Body := preload("res://scripts/render/test_player_body.gd")
const Parts := preload("res://scripts/render/robot/robot_parts.gd")
const Toon := preload("res://scripts/render/test_toon.gd")
const Records := preload("res://scripts/autoload/run_records.gd")
const SHADER: Shader = preload("res://scripts/render/robot/hologram.gdshader")
const SIZE := 1.2

var body: Node3D
var _time := 0.0
var _aim_in := 3.0
var _owed := 0.0
var _still := false

func dress(record: Dictionary, glow: Color, phase: float) -> void:
	_time = phase * 2.1
	_aim_in = 2.0 + phase * 1.3
	body = Body.new()
	add_child(body)
	var worn := Parts.worn(Records.items(record, "chips"))
	for slot in Parts.SLOTS:
		if worn.has(slot):
			body.fit_part(slot, worn[slot])
	body.equip(Records.weapon_id(record))
	_still = body.spider != null
	body.scale = Vector3.ONE * (SIZE * (0.8 if _still else 1.0))
	body.face(Vector2(0, 1))
	body.set("_yaw", body.get("_target_yaw"))
	for i in 12:
		body.animate(0.05, Vector2.ZERO, false)
	var line := ShaderMaterial.new()
	line.shader = Toon.OUTLINE
	line.set_shader_parameter("width", 0.012)
	line.set_shader_parameter("line_color", glow)
	var made := {}
	for node in body.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if str(mesh.name).ends_with("_glow"):
			mesh.visible = false
		elif mesh.material_override is ShaderMaterial:
			var was := mesh.material_override as ShaderMaterial
			if was.shader == Toon.OUTLINE:
				mesh.material_override = line
			elif was.shader == Toon.TOON:
				mesh.material_override = _paint(was, glow, phase, line, made)
		for i in mesh.get_surface_override_material_count():
			var was := mesh.get_surface_override_material(i) as ShaderMaterial
			if was != null:
				mesh.set_surface_override_material(i, _paint(was, glow, phase, line, made))

func _paint(was: ShaderMaterial, glow: Color, phase: float, line: ShaderMaterial, made: Dictionary) -> ShaderMaterial:
	if made.has(was):
		return made[was]
	var paint := ShaderMaterial.new()
	paint.shader = SHADER
	for key in ["step_light", "self_light", "many", "tones", "shine"]:
		var v = was.get_shader_parameter(key)
		if v != null:
			paint.set_shader_parameter(key, v)
	paint.set_shader_parameter("glow", glow)
	paint.set_shader_parameter("phase", phase)
	if was.next_pass != null:
		paint.next_pass = line
	made[was] = paint
	return paint

func _process(delta: float) -> void:
	if body == null:
		return
	_time += delta
	_owed += delta
	# Five bodies at half rate is plenty.
	if _owed < 0.03:
		return
	var step := _owed
	_owed = 0.0
	var a := sin(_time * 0.45) * 0.9
	var way := Vector2(sin(a), cos(a))
	if not _still:
		body.face(way)
	_aim_in -= step
	if _aim_in <= 0.0:
		_aim_in = randf_range(5.0, 9.0)
		body.aim_weapon(Vector2(0, 1) if _still else way)
	body.animate(step, Vector2.ZERO, false)
