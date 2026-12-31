extends Node3D
## In-engine opening. A dark bay, the bare head wakes, a claw drops it on the belt,
## and the frame is welded together before the player takes control.

signal finished
signal skipped

const Parts := preload("res://scripts/render/robot/robot_parts.gd")
const Sfx := preload("res://scripts/render/test_sfx.gd")
const Art := preload("res://scripts/render/hud/hud_art.gd")

## Fit order after the head is on the belt. Bone is where the camera and the weld look.
const STEPS: Array[Dictionary] = [
	{"slot": "core", "bone": "hips", "from": Vector3(-3.4, 0.2, 0.0)},
	{"slot": "legs", "bone": "thigh.L", "from": Vector3(-2.2, 1.4, 1.6)},
	{"slot": "feet", "bone": "foot.L", "from": Vector3(-1.4, 0.4, -1.5)},
	{"slot": "chest", "bone": "chest", "from": Vector3(-0.4, 2.2, 0.0)},
	{"slot": "arms", "bone": "upper.L", "from": Vector3(1.2, 1.8, 1.5)},
	{"slot": "hands", "bone": "hand.L", "from": Vector3(2.0, 1.2, -1.4)},
	{"slot": "eyes", "bone": "head", "from": Vector3(0.2, 2.4, 0.4)},
]

var room: Node3D
var player: CharacterBody3D
var body: Node3D
var camera: Camera3D

var _stop := false
var _head: Node3D
var _eyes: Node3D
var _claw: Node3D
var _belt: Node3D
var _sparks: CPUParticles3D
var _fade: ColorRect
var _skip: Label
var _title: Label
var _arms: Array[Node3D] = []
var _lamps: Array[OmniLight3D] = []
var _look := Vector3.ZERO
var _offset := Vector3(0.4, 1.6, 2.2)
var _ambient := 0.7
var _dimmed: Array = []
var _scrap: Array[Node3D] = []

func begin(host: Node3D) -> void:
	room = host
	player = host.get_node("Player") as CharacterBody3D
	body = player.get_node("Body") as Node3D
	camera = host.get_node("Camera") as Camera3D
	_build_stage()
	_build_scrap()
	_build_overlay()
	_dim_room()
	body.call("bare")
	player.process_mode = Node.PROCESS_MODE_DISABLED
	player.visible = false
	camera.call("cinema", true)
	_run()

func _process(delta: float) -> void:
	if camera == null or not is_instance_valid(camera):
		return
	camera.call("cinema_look", _look, _offset)
	if _belt != null:
		for roller in _belt.get_children():
			if roller is MeshInstance3D and str(roller.name).begins_with("Roll"):
				roller.rotate_x(delta * 4.0)
	for arm in _arms:
		arm.rotation.y += delta * 0.4
	if _head != null and is_instance_valid(_head) and _eyes != null:
		var sway := sin(Time.get_ticks_msec() * 0.0018) * 0.35
		_head.rotation.y = sway
		_look_eyes(sway)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		skip()

func skip() -> void:
	if _stop:
		return
	_stop = true
	skipped.emit()

## Leaves the finished frame standing where the tutorial starts.
func finish_now() -> void:
	_stop = true
	_restore()

func _run() -> void:
	_fade.modulate.a = 1.0
	_dark(true)
	_look = room.get("_middle") + Vector3(0.0, 1.15, 0.2)
	_offset = Vector3(0.15, 0.35, 1.7)
	await _wait(0.7)
	if _stop:
		return
	# The head is the only light. It turns on, then the eyes search the dark.
	_head = _piece("head")
	_head.position = room.get("_middle") + Vector3(0.0, 1.15, 0.15)
	_head.rotation.y = 0.4
	add_child(_head)
	_eyes = _piece("eyes")
	_head.add_child(_eyes)
	_eyes.position = Vector3.ZERO
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(0.45, 0.9, 1.0)
	lamp.light_energy = 0.0
	lamp.omni_range = 4.5
	_head.add_child(lamp)
	Sfx.cue(self, "servo", -8.0, 0.8, 0.0)
	var wake := create_tween()
	wake.tween_property(lamp, "light_energy", 3.2, 0.45)
	wake.parallel().tween_property(_fade, "modulate:a", 0.0, 1.1)
	await _wait(0.9)
	if _stop:
		return
	Sfx.cue(self, "lock-on", -10.0, 1.1, 0.0)
	await _glance(Vector3(-0.7, 0.1, 0.2), 0.7)
	await _glance(Vector3(0.8, -0.05, -0.15), 0.8)
	await _glance(Vector3(0.05, 0.25, 0.4), 0.55)
	if _stop:
		return
	# A claw takes the head and drops it on the belt.
	Sfx.cue(self, "grab", -6.0, 0.9, 0.0)
	_claw.visible = true
	_claw.global_position = _head.global_position + Vector3(0.0, 2.4, 0.0)
	var grab := create_tween()
	grab.tween_property(_claw, "global_position", _head.global_position + Vector3(0.0, 0.28, 0.0), 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await _wait(0.6)
	if _stop:
		return
	_head.reparent(_claw)
	_head.position = Vector3(0.0, -0.22, 0.0)
	Sfx.cue(self, "hatch-open", -8.0, 0.8, 0.0)
	var belt_at: Vector3 = room.get("_middle") + Vector3(-2.6, 0.42, 0.0)
	var carry := create_tween()
	carry.tween_property(_claw, "global_position", belt_at + Vector3(0.0, 1.5, 0.0), 1.1).set_trans(Tween.TRANS_SINE)
	_offset = Vector3(1.6, 1.3, 2.6)
	await _wait(1.15)
	if _stop:
		return
	Sfx.cue(self, "drop", -7.0, 0.7, 0.0)
	var drop := create_tween()
	drop.tween_property(_claw, "global_position:y", belt_at.y + 0.55, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await _wait(0.3)
	if _stop:
		return
	_head.reparent(self)
	_head.global_position = belt_at
	camera.call("jolt", 0.12)
	Sfx.cue(self, "slam-light", -6.0, 0.8, 0.0)
	var lift := create_tween()
	lift.tween_property(_claw, "global_position:y", belt_at.y + 2.2, 0.4)
	_dark(false)
	await _wait(0.35)
	if _stop:
		return
	# The belt carries the head to the stand while the rest of the line lights up.
	Sfx.cue(self, "train-pass", -14.0, 1.4, 0.0, 0.4)
	var ride := create_tween()
	ride.tween_property(_head, "global_position", room.get("_middle") + Vector3(0.0, 0.42, 0.0), 1.6).set_trans(Tween.TRANS_SINE)
	_offset = Vector3(2.2, 1.8, 3.4)
	await _wait(1.7)
	if _stop:
		return
	_head.queue_free()
	_head = null
	player.visible = true
	player.global_position = room.get("_middle")
	body.call("reveal_part", "head")
	_weld("head")
	await _wait(0.45)
	for step in STEPS:
		if _stop:
			return
		await _fit(step)
	if _stop:
		return
	await _wake_up()
	if _stop:
		return
	finished.emit()

func _fit(step: Dictionary) -> void:
	var slot := str(step.slot)
	var piece := _piece(slot)
	var start: Vector3 = room.get("_middle") + step.from
	piece.position = start
	add_child(piece)
	Sfx.cue(self, "servo", -9.0, 1.0, 0.06)
	var aim: Vector3 = body.call("bone_point", str(step.bone))
	_look = aim
	_offset = Vector3(1.1, 0.7, 2.0) if slot != "eyes" else Vector3(0.2, 0.25, 1.35)
	var fly := create_tween()
	fly.tween_property(piece, "global_position", player.global_position, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await _wait(0.72)
	if _stop:
		piece.queue_free()
		return
	piece.queue_free()
	body.call("reveal_part", slot)
	_weld(str(step.bone))
	await _wait(0.38)

func _wake_up() -> void:
	_look = body.call("bone_point", "head")
	_offset = Vector3(0.0, 0.4, 2.4)
	Sfx.cue(self, "pulse-ready", -5.0, 0.9, 0.0)
	for lamp in _lamps:
		lamp.light_energy = 4.0
	_title.modulate.a = 0.0
	_title.visible = true
	var show := create_tween()
	show.tween_property(_title, "modulate:a", 1.0, 0.35)
	await _wait(1.3)
	if _stop:
		return
	# Pull back to the game camera so the tutorial starts in the same room.
	var pull := create_tween()
	pull.tween_method(_pull_back, 0.0, 1.0, 0.9)
	await _wait(0.95)
	_title.visible = false
	_restore()

## Unfinished frames, powered off and missing pieces, sit around the line.
func _build_scrap() -> void:
	var mid: Vector3 = room.get("_middle")
	var poses: Array[Dictionary] = [
		{"at": Vector3(-3.6, 0.0, 2.4), "turn": 0.6, "lie": 1.35, "hide": ["head", "eyes"]},
		{"at": Vector3(3.4, 0.0, 2.2), "turn": -0.8, "lie": 0.0, "hide": ["arms", "hands"]},
		{"at": Vector3(-4.2, 0.0, -2.2), "turn": 1.2, "lie": 1.5, "hide": ["legs", "feet", "chest"]},
		{"at": Vector3(3.8, 0.0, -2.6), "turn": -2.2, "lie": 0.35, "hide": ["head", "eyes", "arms"]},
		{"at": Vector3(0.4, 0.0, 3.6), "turn": 3.0, "lie": 1.2, "hide": ["chest", "hands"]},
		{"at": Vector3(-1.2, 0.0, -3.8), "turn": 0.2, "lie": 0.0, "hide": ["feet", "head"]},
	]
	for pose in poses:
		var frame := Node3D.new()
		add_child(frame)
		frame.position = mid + pose.at
		frame.rotation = Vector3(float(pose.lie), float(pose.turn), 0.0)
		for slot in Parts.SLOTS:
			if slot == "hat" or (pose.hide as Array).has(slot):
				continue
			var piece := _piece(slot)
			frame.add_child(piece)
			_dead_paint(piece)
		_scrap.append(frame)

func _dead_paint(node: Node) -> void:
	if node is MeshInstance3D:
		var paint := StandardMaterial3D.new()
		paint.albedo_color = Color(0.07, 0.075, 0.08)
		paint.roughness = 0.7
		paint.metallic = 0.6
		(node as MeshInstance3D).material_override = paint
	for child in node.get_children():
		_dead_paint(child)

func _dim_room() -> void:
	_dimmed.clear()
	for light in room.find_children("*", "Light3D", true, false):
		if is_ancestor_of(light):
			continue
		_dimmed.append([light, (light as Light3D).light_energy])
		(light as Light3D).light_energy = 0.0

func _pull_back(weight: float) -> void:
	var head: Vector3 = body.call("bone_point", "head")
	_look = head.lerp(player.global_position + Vector3(0.0, 1.15, 0.0), weight)
	_offset = Vector3(0.0, 0.4, 2.4).lerp(Vector3(0.0, 14.0, 12.0), weight)

func _restore() -> void:
	if body != null and is_instance_valid(body):
		for slot in Parts.SLOTS:
			if slot != "hat":
				body.call("reveal_part", slot)
		body.call("show_weapon")
	if player != null and is_instance_valid(player):
		player.visible = true
		player.process_mode = Node.PROCESS_MODE_INHERIT
	if camera != null and is_instance_valid(camera):
		camera.call("cinema", false)
	for pair in _dimmed:
		var light: Light3D = pair[0]
		if is_instance_valid(light):
			light.light_energy = float(pair[1])
	_dimmed.clear()
	var world := room.get_node_or_null("WorldEnvironment") as WorldEnvironment if room != null else null
	if world != null and world.environment != null:
		world.environment.ambient_light_energy = _ambient
	queue_free()

func _weld(bone: String) -> void:
	var at: Vector3 = body.call("bone_point", bone)
	_sparks.global_position = at
	_sparks.restart()
	Sfx.cue(self, "sizzle", -6.0, 1.0, 0.08)
	Sfx.cue(self, "install", -8.0, 1.0, 0.04)
	camera.call("jolt", 0.08)
	_look = at

func _glance(turn: Vector3, seconds: float) -> void:
	if _head == null:
		return
	var tween := create_tween()
	tween.tween_property(_head, "rotation", turn, seconds).set_trans(Tween.TRANS_SINE)
	await _wait(seconds)

func _look_eyes(sway: float) -> void:
	if _eyes == null:
		return
	_eyes.rotation.y = sway * 0.4

func _dark(on: bool) -> void:
	for lamp in _lamps:
		lamp.light_energy = 0.15 if on else 2.4
	var world := room.get_node_or_null("WorldEnvironment") as WorldEnvironment
	if world != null and world.environment != null:
		if on:
			_ambient = world.environment.ambient_light_energy
		world.environment.ambient_light_energy = 0.03 if on else 0.45
	if not on:
		_fade.modulate.a = 0.0

func _piece(slot: String) -> Node3D:
	var scene: PackedScene = load(Parts.path(slot, "frame")) as PackedScene
	var node := scene.instantiate() as Node3D
	node.scale = Vector3.ONE * 1.15
	return node

func _build_stage() -> void:
	var mid: Vector3 = room.get("_middle")
	_belt = Node3D.new()
	_belt.name = "Belt"
	add_child(_belt)
	_belt.position = mid + Vector3(-1.3, 0.18, 0.0)
	var bed := _box(Vector3(6.4, 0.12, 1.15), Color(0.08, 0.09, 0.11))
	_belt.add_child(bed)
	for i in 9:
		var roller := MeshInstance3D.new()
		roller.name = "Roll%d" % i
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.07
		cyl.bottom_radius = 0.07
		cyl.height = 1.05
		roller.mesh = cyl
		roller.rotation.z = PI * 0.5
		roller.position = Vector3(-2.8 + i * 0.7, 0.08, 0.0)
		roller.material_override = _paint(Color(0.18, 0.2, 0.24))
		_belt.add_child(roller)
	for side: float in [-0.62, 0.62]:
		var rail := _box(Vector3(6.4, 0.08, 0.06), Color(0.35, 0.22, 0.08))
		rail.position = Vector3(0.0, 0.1, side)
		_belt.add_child(rail)
	_claw = Node3D.new()
	_claw.visible = false
	add_child(_claw)
	var jaw_l := _box(Vector3(0.08, 0.35, 0.08), Color(0.25, 0.27, 0.3))
	jaw_l.position = Vector3(-0.16, -0.1, 0.0)
	_claw.add_child(jaw_l)
	var jaw_r := _box(Vector3(0.08, 0.35, 0.08), Color(0.25, 0.27, 0.3))
	jaw_r.position = Vector3(0.16, -0.1, 0.0)
	_claw.add_child(jaw_r)
	var wrist := _box(Vector3(0.42, 0.1, 0.16), Color(0.16, 0.17, 0.2))
	_claw.add_child(wrist)
	for x: float in [-1.6, 1.6]:
		var arm := Node3D.new()
		arm.position = mid + Vector3(x, 0.0, -1.3)
		add_child(arm)
		var post := _box(Vector3(0.16, 2.2, 0.16), Color(0.12, 0.13, 0.16))
		post.position.y = 1.1
		arm.add_child(post)
		var torch := _box(Vector3(0.7, 0.08, 0.08), Color(0.4, 0.28, 0.1))
		torch.position = Vector3(0.3, 1.7, 0.4)
		arm.add_child(torch)
		_arms.append(arm)
	for x: float in [-2.2, 0.0, 2.2]:
		var lamp := OmniLight3D.new()
		lamp.light_color = Color(1.0, 0.72, 0.4)
		lamp.light_energy = 0.15
		lamp.omni_range = 7.0
		lamp.position = mid + Vector3(x, 3.2, 0.4)
		add_child(lamp)
		_lamps.append(lamp)
	_sparks = CPUParticles3D.new()
	_sparks.emitting = false
	_sparks.one_shot = true
	_sparks.amount = 28
	_sparks.lifetime = 0.35
	_sparks.explosiveness = 0.9
	_sparks.direction = Vector3(0.0, 1.0, 0.0)
	_sparks.spread = 70.0
	_sparks.initial_velocity_min = 1.4
	_sparks.initial_velocity_max = 3.2
	_sparks.gravity = Vector3(0.0, -4.0, 0.0)
	_sparks.scale_amount_min = 0.03
	_sparks.scale_amount_max = 0.06
	var spark := SphereMesh.new()
	spark.radius = 0.03
	spark.height = 0.06
	_sparks.mesh = spark
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(1.0, 0.75, 0.3)
	glow.emission_enabled = true
	glow.emission = Color(1.0, 0.55, 0.15)
	_sparks.material_override = glow
	add_child(_sparks)

func _build_overlay() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 45
	add_child(layer)
	_fade = ColorRect.new()
	_fade.color = Color(0.0, 0.0, 0.0, 1.0)
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_fade)
	for top: bool in [true, false]:
		var bar := ColorRect.new()
		bar.color = Color(0.0, 0.0, 0.0, 1.0)
		bar.anchor_left = 0.0
		bar.anchor_right = 1.0
		bar.anchor_top = 0.0 if top else 0.88
		bar.anchor_bottom = 0.12 if top else 1.0
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(bar)
	_title = Label.new()
	_title.text = "NETJACKER"
	_title.visible = false
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_title.add_theme_font_override("font", Art.FONT_SLANT)
	_title.add_theme_font_size_override("font_size", 64)
	_title.add_theme_color_override("font_color", Art.GOLD)
	layer.add_child(_title)
	_skip = Label.new()
	_skip.text = "ESC  SKIP"
	_skip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_skip.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_skip.offset_top = -36.0
	_skip.add_theme_font_override("font", Art.FONT_BOLD)
	_skip.add_theme_font_size_override("font_size", 16)
	_skip.add_theme_color_override("font_color", Art.DIM)
	layer.add_child(_skip)

func _box(size: Vector3, colour: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	node.material_override = _paint(colour)
	return node

func _paint(colour: Color) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.albedo_color = colour
	paint.roughness = 0.55
	paint.metallic = 0.7
	return paint

func _wait(seconds: float) -> void:
	var left := seconds
	while left > 0.0 and not _stop:
		await get_tree().process_frame
		left -= get_process_delta_time()
