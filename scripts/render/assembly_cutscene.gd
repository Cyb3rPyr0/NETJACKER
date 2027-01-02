extends Node3D
## The opening: J4ck's head wakes in the dark, is carried to an assembly line and built into a body.
## It plays inside the factory with the real player, who hops off the line as the camera is handed back.

signal finished

const Kit := preload("res://scripts/render/cutscene/cutscene_kit.gd")
const Pose := preload("res://scripts/render/cutscene/cutscene_rig.gd")
const Factory := preload("res://scripts/render/cutscene/factory.gd")
const Parts := preload("res://scripts/render/robot/robot_parts.gd")
const Fx := preload("res://scripts/render/foes/foe_fx.gd")
const Bits := preload("res://scripts/render/foes/foe_bits.gd")
const Sfx := preload("res://scripts/render/test_sfx.gd")
const Art := preload("res://scripts/render/hud/hud_art.gd")
const HudKey := preload("res://scripts/render/hud/hud_key.gd")
const Graphics := preload("res://scripts/autoload/graphics.gd")
const SHAFT: Shader = preload("res://scripts/render/cutscene/cutscene_shaft.gdshader")

const SIZE := 1.15
const HEAD := Vector3(0, 1.495, 0.03)
const EYES := Vector3(0, 1.492, 0.17)
const DECK := Factory.DECK
const REST := Factory.REST
const LAND := Factory.LAND
const DROP_X := -9.8
const LOW := 0.62
const GRIP := 0.46
const AMBER := Color(1.0, 0.6, 0.25)
const SPARK := Color(1.0, 0.72, 0.3)
const WELD := Color(0.65, 0.85, 1.0)

# Beats, in seconds.
const T_ON := 1.3
const T_CLAW := 6.9
const T_GRAB := 8.3
const T_LET := 10.3
const T_LAND := 10.75
const T_BUILD := 12.8
const STEP := 2.6
## Once the arms are on, the fingers are tried out.
const T_FLEX := T_BUILD + STEP * 3.0
const T_CHARGE := T_FLEX + 1.2
const T_WAKE := T_CHARGE + 2.6
const T_GUN := T_WAKE + 1.5
## The hand turns to the grip, then the fingers close around the handle.
const T_CATCH := T_GUN + 0.34
## Pistol in the right hand, matching the live hold. Grip at the origin, barrel along -Z.
const HOLD_GUN := Transform3D(Basis(Vector3(0.0, 0.0, 1.0), Vector3(-1.0, 0.0, 0.0), Vector3(0.0, -1.0, 0.0)), Vector3(-0.055385, 0.065769, -0.048462))
const T_TITLE := T_WAKE + 2.1
const T_OUT := T_WAKE + 5.0
const T_HOP := T_OUT + 0.7
const T_DOWN := T_HOP + 0.6
const T_END := T_OUT + 3.0

## Each station: parts [mount, way in, spin, delay, part already fitted to it], and the two joints welded.
const STATIONS: Array = [
	{"name": "TORSO", "parts": [["core", Vector3(1.0, 0.0, 0.5), Vector3(0, 1.8, 0), -0.35], ["chest", Vector3(-0.9, 0.2, 0.8), Vector3(0, -1.2, 0.2), 0.0]], "weld": [Vector3(0.22, 1.12, 0.1), Vector3(-0.22, 1.12, 0.1)]},
	{"name": "LEGS", "parts": [["legs.L", Vector3(0.8, 0.15, 0.4), Vector3(0, 0, 0.7), 0.0, "feet.L"], ["legs.R", Vector3(-0.8, 0.15, 0.4), Vector3(0, 0, -0.7), 0.0, "feet.R"]], "weld": [Vector3(0.18, 0.72, 0.1), Vector3(-0.18, 0.72, 0.1)]},
	{"name": "ARMS", "parts": [["arms.L", Vector3(0.8, 0.3, 0.2), Vector3(1.5, 0, 0.4), 0.0, "hands.L"], ["arms.R", Vector3(-0.8, 0.3, 0.2), Vector3(-1.5, 0, -0.4), 0.0, "hands.R"]], "weld": [Vector3(0.3, 1.2, 0.06), Vector3(-0.3, 1.2, 0.06)]},
]
const SEAT := 1.25
const WELD_A := 1.55
const WELD_B := 2.3
## Where the waking head turns: time, yaw, pitch, tilt, seconds taken.
const GLANCES: Array = [
	[0.0, 0.0, 0.25, 0.0, 0.3], [2.2, 0.0, 0.0, 0.0, 0.4], [2.75, -0.3, 0.02, -0.06, 0.22], [3.05, 0.32, -0.04, 0.08, 0.22],
	[3.4, -0.12, 0.1, -0.14, 0.25], [3.8, -1.0, 0.05, -0.05, 0.3], [4.25, -1.15, 0.12, 0.06, 0.2], [4.7, 0.95, 0.12, 0.06, 0.35],
	[5.15, 1.1, 0.02, -0.06, 0.2], [5.5, 0.3, -0.05, 0.1, 0.25], [5.8, -0.25, 0.05, -0.08, 0.2], [6.1, 0.05, 0.0, 0.12, 0.3],
	[6.6, 0.0, -0.6, 0.0, 0.4],
]
## Where the eyes dart, off the way the head faces: time, right, up, openness.
const DARTS: Array = [
	[0.0, 0.0, 0.0, 1.0], [2.3, -1.0, 0.1, 1.25], [2.54, 1.0, -0.2, 1.25], [2.78, -0.7, 0.7, 1.1], [3.04, 1.0, 0.2, 1.3],
	[3.3, -0.4, -1.0, 0.8], [3.56, 0.5, -0.9, 0.8], [3.82, -1.0, 0.0, 1.3], [4.08, 0.3, 0.5, 1.0], [4.34, -0.9, -0.4, 1.2],
	[4.6, 0.2, 0.9, 0.85], [4.86, 1.0, 0.0, 1.3], [5.12, -0.6, -0.6, 1.0], [5.38, 0.9, 0.3, 1.2], [5.64, -0.2, 0.8, 0.9],
	[5.88, -1.0, 0.1, 1.3], [6.1, -1.0, -0.3, 1.3], [6.32, 0.9, 0.5, 1.1], [6.52, -0.5, -0.5, 0.85],
	[6.72, 0.3, 0.2, 0.8], [6.9, 0.0, 1.0, 1.4], [7.3, -0.8, 0.8, 1.4], [7.52, 0.8, 0.9, 1.4], [7.76, 0.0, 1.0, 1.4],
]
## The bay lights come on from here.
const T_BAY := T_LAND + 0.5
## A tube striking: seconds, brightness.
const STRIKE: Array[Vector2] = [Vector2(0.0, 0.0), Vector2(0.06, 0.55), Vector2(0.16, 0.15), Vector2(0.24, 0.75), Vector2(0.34, 0.4), Vector2(0.5, 0.85), Vector2(0.8, 1.0)]
## The whole bay warming up behind the tubes.
const WARM: Array[Vector2] = [Vector2(0.0, 0.0), Vector2(0.1, 0.16), Vector2(0.25, 0.06), Vector2(0.38, 0.28), Vector2(0.52, 0.18), Vector2(0.85, 0.55), Vector2(1.45, 1.0)]
const WAKE_EYES: Array[Vector2] = [Vector2(0.0, 0.0), Vector2(0.08, 0.5), Vector2(0.2, 0.12), Vector2(0.3, 0.65), Vector2(0.45, 0.3), Vector2(0.75, 1.0)]

var t := 0.0
var _room: Node3D
var _music: Node
var _home := Vector3.ZERO
var _player: CharacterBody3D
var _body: Node3D
var _cam: Camera3D
var _fov := 40.0
var _near := 0.05
var _me: Pose
var _done := false
var _cyan := Color(0.2, 0.8, 1.0)

var _set: Node3D
var _sky: Node3D
var _fx: Node3D
var _works: Node3D
var _ride: Node3D
var _mast: Node3D
var _cradle: Node3D
var _clamp: Node3D
var _claw: Node3D
var _fingers: Array[Node3D] = []
var _trolley: Node3D
var _tools: Array[Dictionary] = []
var _charger: Node3D
var _gaze: MeshInstance3D
var _eye_glow: MeshInstance3D
var _shafts: Array[MeshInstance3D] = []
var _gun: Node3D

var _map: Node
var _key: DirectionalLight3D
var _env: Environment
var _key_was := 0.5
var _amb_was := 0.6
var _lights: Array = []
var _burst := 0.0
var _burst_at := Vector3.ZERO
var _burst_col := SPARK

var _cues: Array = []
var _next := 0
var _shake := 0.0
var _flash := 0.0
var _flash_col := Color.WHITE
var _sounds: Array = []
var _spark_due := 0.0
var _poses: Dictionary = {}
var _live := false

var _head := Transform3D.IDENTITY
var _look := Vector2.ZERO
var _glance := Vector2.ZERO
var _power := 0.0
var _dart := Vector3(0, 0, 1)
var _beam := Vector2.ZERO
var _x := DROP_X
var _lift := DECK
var _step := 0.0

var _ui: Control
var _logo: TextureRect
var _name: Label
var _status: Label
var _skip: Label
var _typed := ""
var _typed_at := 0.0
var _bars := 1.0
var _black := 1.0

func begin(room: Node3D, music: Node) -> void:
	_room = room
	_music = music
	_home = Factory.LINE
	_works = room.get_node("EnvFactory")
	global_position = _home
	_player = room.get_node("Player")
	_body = _player.get_node("Body")
	_cam = room.get_node("Camera")
	_fov = _cam.fov
	_near = _cam.near
	_cyan = Color(str(Parts.tones("eyes", "frame").cyan[0]))
	_player.process_mode = Node.PROCESS_MODE_DISABLED
	_player.global_position = _home
	(_player.get("_floor_glow") as Node3D).visible = false
	(_body.call("held") as Node3D).visible = false
	_body.get("_hold").release()
	_body.set("_yaw", 0.0)
	_body.set("_target_yaw", 0.0)
	_body.transform = Transform3D.IDENTITY
	_me = Pose.new(_body.get("_skeleton"), _body.get("rig"))
	_make_poses()
	for id: String in _me.mounts:
		_me.lamps(id, 0.0)
		_me.show(id, id == "head" or id == "eyes")
	_map = room.get_node_or_null("EnvLights/LampMap")
	if _map != null:
		_map.call("hold", true)
	_key = room.get_node("KeyLight")
	_key_was = _key.light_energy
	_env = (room.get_node("WorldEnvironment") as WorldEnvironment).environment
	_amb_was = _env.ambient_light_energy
	_cam.call("cinema", true)
	_cam.near = 0.05
	_build_set()
	_build_ui()
	_script_cues()
	_frame(0.0)

func _process(delta: float) -> void:
	if _done or _me == null:
		return
	advance(delta)
	if t >= T_END:
		finish_now()
		finished.emit()

func advance(delta: float) -> void:
	t += delta
	while _next < _cues.size() and _cues[_next][0] <= t:
		(_cues[_next][1] as Callable).call()
		_next += 1
	_frame(delta)

func _input(event: InputEvent) -> void:
	if _done or _me == null:
		return
	var skip := event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel")
	if event is InputEventScreenTouch and event.pressed and t > 0.5 and _skip.get_global_rect().grow(24.0).has_point(event.position):
		skip = true
	if skip:
		get_viewport().set_input_as_handled()
		for s in _sounds:
			if is_instance_valid(s):
				s.queue_free()
		finish_now()
		finished.emit()

## Leaves the finished frame standing where the tutorial starts.
func finish_now() -> void:
	if _done or _me == null:
		return
	_done = true
	_me.restore()
	_body.transform = Transform3D.IDENTITY
	_body.set("_yaw", 0.0)
	_body.set("_target_yaw", 0.0)
	var hold = _body.get("_hold")
	hold._clean.clear()
	hold._hang.clear()
	hold._aim_left = 0.0
	hold._aim_weight = 0.0
	var anim: AnimationPlayer = _body.get("_anim")
	anim.stop()
	anim.play("idle")
	_player.global_position = Factory.start()
	_body.call("animate", 0.0, Vector2.ZERO, false)
	(_body.call("held") as Node3D).visible = true
	_player.process_mode = Node.PROCESS_MODE_INHERIT
	(_player.get("_floor_glow") as Node3D).visible = true
	RenderingServer.global_shader_parameter_set("room_light", EnvLights.shown)
	_key.light_energy = _key_was
	_env.ambient_light_energy = _amb_was
	if is_instance_valid(_works):
		_works.call("park")
		_works.call("dim", 1.0, 1.0, 1.0)
	if is_instance_valid(_map):
		_map.call("hold", false)
	_cam.fov = _fov
	_cam.near = _near
	_cam.call("cinema", false)
	visible = false
	for c in get_children():
		if c is CanvasLayer:
			c.visible = false
	queue_free()

# --- helpers ---

func _k(a: float, b: float) -> float:
	return clampf((t - a) / (b - a), 0.0, 1.0)

func _s(a: float, b: float) -> float:
	return smoothstep(a, b, t)

func _out(k: float) -> float:
	return 1.0 - pow(1.0 - k, 3.0)

func _in(k: float) -> float:
	return k * k * k

## Eases through a list of (time, value) keys.
func _curve(keys: Array[Vector2], u: float) -> float:
	if u <= keys[0].x:
		return keys[0].y
	for i in range(1, keys.size()):
		if u < keys[i].x:
			return lerpf(keys[i - 1].y, keys[i].y, smoothstep(keys[i - 1].x, keys[i].x, u))
	return keys[-1].y

func _w(p: Vector3) -> Vector3:
	return _home + p

func _cue(at: float, f: Callable) -> void:
	_cues.append([at, f])

func _snd(id: String, db := -6.0, pitch := 1.0) -> void:
	var s := Sfx.cue(_room, id, db, pitch, 0.03, 0.03)
	if s != null:
		_sounds.append(s)
		if _sounds.size() > 40:
			_sounds = _sounds.filter(func(o): return is_instance_valid(o))

func _say(at: float, id: String, db := -6.0, pitch := 1.0) -> void:
	_cue(at, _snd.bind(id, db, pitch))

func _knock(size: float) -> void:
	if Graphics.shake:
		_shake = maxf(_shake, size)

func _flare(c: Color, a: float) -> void:
	_flash_col = c
	_flash = a

func _light(at: Vector3, c: Color, energy: float, reach: float) -> void:
	if energy > 0.01 and _lights.size() < 6:
		_lights.append([_w(at), c.srgb_to_linear() * energy, reach])

func _pop(at: Vector3, c: Color, k := 1.0) -> void:
	_burst = k
	_burst_at = at
	_burst_col = c

func _sparks(at: Vector3, n: int, speed := 4.0, dir := Vector3.ZERO, c := SPARK) -> void:
	var p = Bits.pool(_fx)
	for i in Bits.count(n):
		var v := (Vector3(randf_range(-1, 1), randf_range(-0.2, 1.2), randf_range(-1, 1)) + dir * 1.5).normalized()
		p.emit(Bits.SPARK, _w(at), v * speed * randf_range(0.4, 1.3), randf_range(0.3, 0.8), randf_range(0.018, 0.035), c if randf() < 0.7 else Color(1, 0.95, 0.8), 9.0, 1.2)

## Sparks leave the missing-arm socket sideways, close to level.
func _socket_sparks(at: Vector3, out: Vector3) -> void:
	var way := Vector3(out.x, 0.0, out.z)
	if way.length_squared() < 0.0001:
		way = Vector3.RIGHT
	way = way.normalized()
	var p = Bits.pool(_fx)
	for i in Bits.count(26):
		var v := (way + Vector3(randf_range(-0.18, 0.18), randf_range(-0.05, 0.05), randf_range(-0.18, 0.18))).normalized()
		p.emit(Bits.SPARK, _w(at), v * 3.8 * randf_range(0.5, 1.15), randf_range(0.28, 0.5), randf_range(0.018, 0.035), SPARK if randf() < 0.7 else Color(1, 0.95, 0.8), 1.6, 1.2)

## A soft cloud of steam.
func _steam(at: Vector3, v: Vector3, size := 0.6, n := 4) -> void:
	for i in Bits.count(n):
		var j := Vector3(randf_range(-0.5, 0.5), randf_range(-0.2, 0.4), randf_range(-0.5, 0.5))
		var life := randf_range(0.6, 1.0)
		var m := Fx.glow(_fx, Fx.CLOUD, Color(0.7, 0.72, 0.78), size, at + j * 0.4, false, 0.5)
		var paint := m.material_override as ShaderMaterial
		var tw := m.create_tween().set_parallel()
		tw.tween_property(m, "position", m.position + (v + j) * life * 0.6, life).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		tw.tween_property(m, "scale", Vector3.ONE * size * 2.4, life).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		tw.tween_method(func(k: float) -> void: paint.set_shader_parameter("power", k), 0.5, 0.0, life)
		tw.chain().tween_callback(m.queue_free)

func _station_x(i: int) -> float:
	return -8.0 + i * 3.2

## A point on the robot, from rest space, in set space.
func _on(id: String, p: Vector3) -> Vector3:
	return _me.sk.global_transform * _me.carried(id, p) - _home

# --- the set ---

func _shaft(parent: Node, c: Color, r0: float, r1: float) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 24:
		for q: Vector2 in [Vector2(i, 0), Vector2(i + 1, 0), Vector2(i + 1, 1), Vector2(i, 0), Vector2(i + 1, 1), Vector2(i, 1)]:
			var a := TAU * q.x / 24.0
			var r := lerpf(r0, r1, q.y)
			var d := Vector3(cos(a), sin(a), 0)
			st.set_normal((d - Vector3(0, 0, (r1 - r0) * 0.3)).normalized())
			st.set_uv(Vector2(q.x / 24.0, q.y))
			st.add_vertex(d * r + Vector3(0, 0, q.y))
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	var paint := ShaderMaterial.new()
	paint.shader = SHAFT
	paint.set_shader_parameter("colour", c)
	paint.set_shader_parameter("power", 0.0)
	m.material_override = paint
	m.layers = 2
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	return m

func _aim_shaft(m: MeshInstance3D, from: Vector3, dir: Vector3, length: float, power: float) -> void:
	m.visible = power > 0.005
	if not m.visible:
		return
	var up := Vector3.UP if absf(dir.normalized().y) < 0.98 else Vector3.BACK
	m.transform = Transform3D(Basis.looking_at(-dir, up).scaled_local(Vector3(1, 1, length)), from)
	(m.material_override as ShaderMaterial).set_shader_parameter("power", power)

func _build_set() -> void:
	_set = Node3D.new()
	add_child(_set)
	_sky = Node3D.new()
	add_child(_sky)
	_fx = Node3D.new()
	add_child(_fx)
	var ride := Node3D.new()
	_set.add_child(ride)
	_ride = ride
	_mast = Kit.make(ride, "mast")
	_cradle = Kit.make(ride, "cradle")
	_clamp = Kit.make(ride, "clamp", Vector3(0, 0.92, -0.14))

	for i in 5:
		Kit.make(_sky, "gantry", Vector3(-12 + i * 3, 0, 0))
		var sh := _shaft(_sky, AMBER, 0.4, 1.7)
		_shafts.append(sh)
		_aim_shaft(sh, Vector3(-10.5 + i * 3, 3.95, -2.0), Vector3(0, -1, 0.45), 4.6, 0.0)

	_trolley = Node3D.new()
	_sky.add_child(_trolley)
	Kit.make(_trolley, "trolley")
	for side in [1.0, -1.0]:
		var root := Vector3(side * 1.3, -1.1, -0.7)
		var hanger := Kit.make(_sky, "hanger", root)
		hanger.scale.y = 0.9
		var tool := {"hanger": hanger, "root": root, "a": Kit.make(_sky, "link_a"), "b": Kit.make(_sky, "link_b"), "grip": Kit.make(_sky, "grip"), "torch": Kit.make(_sky, "torch"), "side": side}
		tool.glow = Fx.glow(_sky, Fx.FLARE, SPARK, 0.3, Vector3.ZERO, false)
		tool.halo = Fx.glow(_sky, Fx.HALO, WELD, 1.0, Vector3.ZERO, false, 0.8)
		tool.glow.visible = false
		tool.halo.visible = false
		_tools.append(tool)

	_charger = Kit.make(_sky, "charger")
	_charger.visible = false

	_claw = Node3D.new()
	_sky.add_child(_claw)
	var hub := Kit.make(_claw, "claw")
	var own := Kit.paint().duplicate() as ShaderMaterial
	own.set_shader_parameter("lamps_on", 1.0)
	hub.set_surface_override_material(0, own)
	_claw.scale = Vector3.ONE * 0.8
	for i in 4:
		var a := TAU * i / 4.0 + PI / 4.0
		var hinge := Node3D.new()
		hinge.position = Vector3(cos(a), 0, sin(a)) * 0.3 + Vector3(0, -0.1, 0)
		hinge.rotation.y = -a
		_claw.add_child(hinge)
		_fingers.append(Kit.make(hinge, "finger"))
	Fx.glow(_claw, Fx.HALO, Color(1, 0.2, 0.15), 0.9, Vector3(0, -0.3, 0), false, 0.5)

	_gaze = _shaft(self, _cyan, 0.08, 1.1)
	_eye_glow = Fx.glow(self, Fx.HALO, _cyan, 0.6, Vector3.ZERO, false)

	_gun = preload("res://scripts/render/test_weapon_models.gd").build_held("pistol")
	add_child(_gun)
	_gun.visible = false

func _make_poses() -> void:
	# Held open for fitting.
	_me.rest()
	for s in ["L", "R"]:
		_me.arm(s, Vector3(1, -0.45, 0), Vector3(1, -0.35, 0.12))
		_me.leg(s, Vector3(0.1, -1, 0), Vector3(0.06, -1, -0.03))
		_me.flat_foot(s)
	_poses.fit = _me.grab_pose()
	# Limp, before power.
	_me.rest()
	_me.drop(Vector3(0, -0.06, 0))
	_me.turn("spine", Vector3(0.12, 0, 0))
	_me.turn("chest", Vector3(0.15, 0, 0))
	_me.turn("head", Vector3(0.55, 0, 0.1))
	for s in ["L", "R"]:
		_me.arm(s, Vector3(0.2, -1, 0.15), Vector3(0.1, -1, 0.35))
		_me.leg(s, Vector3(0.12, -1, 0.3), Vector3(0.05, -1, -0.25))
		_me.flat_foot(s)
	_poses.limp = _me.grab_pose()
	# Thrown open by the surge.
	_me.rest()
	_me.turn("spine", Vector3(-0.1, 0, 0))
	_me.turn("chest", Vector3(-0.15, 0, 0))
	_me.turn("head", Vector3(-0.3, 0, 0))
	for s in ["L", "R"]:
		_me.arm(s, Vector3(0.8, -0.6, -0.25), Vector3(0.7, -0.5, 0.3))
		_me.fist(s, 1.0)
		_me.leg(s, Vector3(0.22, -1, 0), Vector3(0.12, -1, 0))
		_me.flat_foot(s)
	_poses.surge = _me.grab_pose()
	# Crouched, gathering.
	_me.rest()
	_me.drop(Vector3(0, -0.22, -0.04))
	_me.turn("spine", Vector3(0.35, 0, 0))
	_me.turn("chest", Vector3(0.2, 0, 0))
	_me.turn("head", Vector3(-0.35, 0, 0))
	for s in ["L", "R"]:
		_me.arm(s, Vector3(0.45, -1, 0.3), Vector3(0.1, -0.5, 1))
		_me.leg(s, Vector3(0.35, -0.75, 0.75), Vector3(0.1, -1, -0.45))
		_me.flat_foot(s)
		_me.fist(s, 1.0)
	_poses.crouch = _me.grab_pose()
	# Reaching for the gun.
	_me.rest()
	_me.turn("chest", Vector3(0, -0.25, 0))
	_me.turn("head", Vector3(0, -0.5, 0))
	_me.arm("R", Vector3(1, 0.1, 0.3), Vector3(1, 0.25, 0.35))
	_me.arm("L", Vector3(0.3, -1, 0), Vector3(0.2, -1, 0.3))
	_me.fist("R", 0.92)
	_me.fist("L", 0.8)
	for s in ["L", "R"]:
		_me.leg(s, Vector3(0.15, -1, 0), Vector3(0.08, -1, 0))
		_me.flat_foot(s)
	_poses.reach = _me.grab_pose()
	_me.blend(_poses.fit, _poses.fit, 0.0)

# --- cues ---

func _script_cues() -> void:
	_say(0.2, "channel", -18.0, 0.5)
	_say(T_ON, "rl-energy-in", -10.0, 0.8)
	_say(T_ON + 0.6, "pulse-ready", -12.0, 0.8)
	_cue(T_ON + 0.6, func(): _flare(_cyan, 0.12); _status.text = "OPTICS ONLINE")
	_cue(4.9, func(): _status.text = "NO SIGNAL")
	_say(6.3, "chain", -12.0, 0.7)
	_cue(6.5, func(): _status.text = "")
	_say(T_CLAW, "crusher-lift", -10.0, 0.8)
	_cue(T_GRAB, func():
		_snd("grab", -7.0, 0.8); _snd("slam-light", -9.0, 0.9)
		_knock(0.06); _sparks(_head.origin + Vector3(0, 0.1, 0), 14, 2.5))
	_say(T_GRAB + 0.25, "crusher-lift", -11.0, 1.0)
	_cue(T_LAND, func():
		_snd("slam", -8.0, 1.1); _snd("install", -10.0)
		_knock(0.1); _sparks(_head.origin - Vector3(0, 0.15, 0), 24, 4.0)
		_steam(_head.origin - Vector3(0, 0.3, 0), Vector3(0, 0.5, 0.5), 0.5, 5))
	_cue(T_BAY, func():
		_snd("crusher-clang", -13.0, 0.6)
		_snd("zap", -18.0, 0.7))
	_cue(T_LAND + 0.3, func(): _music.call("play_track", "forge-fight", 1.2))
	_say(T_BAY + 0.3, "spin-up", -11.0, 0.6)
	for i in STATIONS.size():
		var a := T_BUILD + i * STEP
		var st: Dictionary = STATIONS[i]
		_cue(a, func(): _status.text = "FITTING  " + str(st.name))
		for j in 2:
			var part: Array = st.parts[j]
			_cue(a + SEAT + part[3], func():
				if j == 0 or part[3] != st.parts[0][3]:
					_snd("install", -9.0, 0.9 + i * 0.05)
					_snd("slam-light" if i % 2 else "slam", -9.0 if i % 2 else -13.0, 1.2)
					_knock(0.06)
				var p := _on("core", Vector3(0.15, 0.8, 0.1)) if i == 0 and j == 0 else _joint(i, j)
				_sparks(p, 18, 4.5)
				Fx.flash(_fx, _w(p), SPARK, 0.5, 0.18)
				_pop(p + Vector3(0, 0.3, 0.8), SPARK, 0.7)
				_me.mounts[part[0]].heat = 1.0)
		_say(a + WELD_A, "sizzle", -10.0)
		_say(a + WELD_A + 0.4, "zap", -14.0, 1.1)
		_cue(a + WELD_B, func(): _steam(_joint(i, 0), Vector3(0.6, 0.8, 0.2), 0.3, 3))
	_cue(T_FLEX, func(): _status.text = "TESTING GRIP")
	_cue(T_CHARGE, func(): _status.text = "CHARGING CORE")
	_say(T_CHARGE + 0.9, "install", -10.0, 0.7)
	_say(T_CHARGE + 1.0, "beam-long", -12.0, 0.8)
	_say(T_CHARGE + 1.9, "rail-charge", -8.0)
	for i in 8:
		_cue(T_CHARGE + 1.0 + i * 0.2, func():
			if i % 3 == 1:
				_snd("zap", -14.0, 0.8 + i * 0.07)
			_knock(0.02 + i * 0.006))
	_cue(T_WAKE, func():
		_status.text = ""
		_snd("shockwave", -6.0); _snd("pulse", -8.0, 0.8)
		_knock(0.2); _flare(_cyan.lerp(Color.WHITE, 0.6), 0.7)
		var c := Vector3(_x, DECK + 1.3, 0)
		_pop(c + Vector3(0, 0.3, 0.8), _cyan, 2.5)
		Fx.shock(_fx, _w(c), _cyan, 7.0, 0.7)
		Fx.shock(_fx, _w(c), Color.WHITE, 4.5, 0.5, {"delay": 0.1})
		Fx.flash(_fx, _w(c), _cyan, 2.6, 0.3)
		for i in 7:
			var to := Vector3(_x, 0.1, 0) + Fx.way(1.4 + i * 0.58) * randf_range(3.0, 5.0)
			Fx.cut(_fx, _w(c), _w(to), _cyan, 0.8, 0.35, Fx.BOLT, false)
		_sparks(c, 60, 9.0, Vector3.ZERO, _cyan)
		for i in 8:
			var d := Fx.way(i * TAU / 8.0)
			_steam(Vector3(_x, 0.5, 0) + d, d * 6.0 + Vector3.UP * 0.5, 1.0, 1))
	_say(T_WAKE + 0.7, "slam-light", -10.0, 0.8)
	# One burst sideways out of the reject's missing-arm socket, once that corner is on camera.
	_cue(3.88, func():
		var at: Vector3 = _works.get("_reject_spark")
		var out: Vector3 = _works.get("_reject_out")
		if at != Vector3.ZERO:
			_socket_sparks(at, out)
			_snd("zap", -8.0, 1.05)
			_knock(0.03))
	_cue(T_GUN, func():
		_snd("catch", -7.0)
		_knock(0.04))
	_cue(T_CATCH, func():
		_snd("reload-in", -10.0)
		_knock(0.05)
		_go_live())
	_cue(T_TITLE, func():
		_snd("reveal", -8.0); _snd("slam", -11.0, 0.8)
		_flare(Art.PINK, 0.2); _knock(0.08))
	_cue(T_OUT, func():
		_snd("hatch-open", -11.0, 0.7)
		_music.call("play_floor", "forge", false))
	_cue(T_HOP - 0.05, func():
		var anim: AnimationPlayer = _body.get("_anim")
		anim.speed_scale = 1.0
		anim.play("dash", 0.05))
	_cue(T_DOWN, func():
		_snd("slam-light", -10.0, 0.9)
		_knock(0.05)
		for i in 6:
			var d := Fx.way(i * TAU / 6.0)
			_steam(Vector3(0, 0.2, LAND.z - 1.2) + d * 0.4, d * 3.0, 0.5, 1))
	_cues.sort_custom(func(a, b): return a[0] < b[0])

func _joint(i: int, j: int) -> Vector3:
	var st: Dictionary = STATIONS[i]
	return _on("chest" if i == 0 else st.parts[j][0], st.weld[j])

## From here the game's own animation drives the body.
func _go_live() -> void:
	_live = true
	_me.rest()
	var anim: AnimationPlayer = _body.get("_anim")
	anim.stop()
	anim.play("idle")
	(_body.call("held") as Node3D).visible = true
	_gun.visible = false

# --- every frame ---

func _frame(delta: float) -> void:
	_lights.clear()
	_shake = move_toward(_shake, 0.0, delta * maxf(0.25, _shake * 5.0))
	_flash = move_toward(_flash, 0.0, delta * 2.2)
	_burst = move_toward(_burst, 0.0, delta * 3.0)
	_move_line()
	_move_body(delta)
	_move_claw()
	_move_parts(delta)
	_move_tools(delta)
	_move_eyes()
	_move_camera()
	_reject_lamps()
	_light_up()
	_draw_ui()

## The reject's lamps come on with the spark, flicker, and go out after about a second.
func _reject_lamps() -> void:
	if _works == null or not _works.has_method("reject_lamps"):
		return
	var age := t - 3.88
	var on := 0.0
	if age >= 0.0 and age < 1.0:
		var dip := (age > 0.16 and age < 0.24) or (age > 0.42 and age < 0.50)
		on = 0.0 if dip else 1.0
	_works.call("reject_lamps", on)

func _move_line() -> void:
	var x := DROP_X
	for i in STATIONS.size():
		var a := T_BUILD + i * STEP
		var from := DROP_X if i == 0 else _station_x(i - 1)
		if i == 0:
			x = lerpf(DROP_X, _station_x(0), _s(T_LAND + 0.7, a + 0.4))
		elif t >= a:
			x = lerpf(from, _station_x(i), _s(a, a + 0.6))
	if t >= T_CHARGE:
		x = lerpf(_station_x(2), 0.0, _s(T_CHARGE, T_CHARGE + 0.8))
	_x = x
	_sky.position.y = _in(_k(T_OUT, T_OUT + 2.0)) * 16.0
	_sky.visible = t < T_OUT + 2.0
	# Hop off the belt, then walk on to where the lessons start.
	var hop := _k(T_HOP, T_DOWN)
	_lift = DECK * (1.0 - hop) + sin(hop * PI) * 0.7
	_step = hop * (LAND.z - 1.2) + _s(T_DOWN, T_DOWN + 0.7) * 1.2
	_works.call("run", x, x - DROP_X)
	_ride.position = Vector3(x, DECK, 0)
	_trolley.position = Vector3(x, 4.3, 0)
	# The mast folds away once the frame stands.
	var fold := _s(T_WAKE - 0.1, T_WAKE + 0.5)
	_mast.position = Vector3(0, -fold * 2.4, -fold * 0.3)
	_mast.visible = fold < 1.0
	_clamp.visible = t > T_BUILD + 0.8 and fold < 0.5
	_clamp.position.z = -0.14 - (1.0 - _s(T_BUILD + 0.8, T_BUILD + 1.0)) * 0.3 - fold * 0.6

func _move_body(delta: float) -> void:
	_body.position = Vector3(_x, _lift, _step)
	if _live:
		var yaw := lerpf(0.0, 0.35, _s(T_GUN, T_TITLE)) * (1.0 - _s(T_OUT + 0.1, T_HOP))
		_body.set("_yaw", yaw)
		_body.set("_target_yaw", yaw)
		if t > T_GUN + 0.15 and t < T_OUT + 0.2:
			_body.get("_hold").steady(0.35)
		var moving := t > T_DOWN - 0.1 and t < T_DOWN + 0.6
		_body.call("animate", delta, Vector2(0, 3.5) if moving else Vector2.ZERO, false)
		# The live idle plants the feet on y = 0. Keep him on the deck until the hop lands.
		_body.position = Vector3(_x, _lift, _step)
		return
	var P := _poses
	if t < T_CHARGE:
		_me.blend(P.fit, P.fit, 0.0)
		# Recoil as each part lands, and a look at the work.
		var i := clampi(int((t - T_BUILD) / STEP), 0, 2)
		var a := T_BUILD + i * STEP
		var u := t - a
		if t >= T_BUILD:
			var hit := exp(-maxf(u - SEAT, 0.0) * 9.0) if u > SEAT else 0.0
			_me.drop(Vector3(0, -0.03 * hit, 0))
			_me.turn("chest", Vector3(-0.08 * hit, 0.06 * hit * (1 if i % 2 else -1), 0))
			var watch := _s(a + 0.5, a + 0.9) * (1.0 - _s(a + 2.1, a + 2.5))
			var looks := [Vector2(-0.3, 0.4), Vector2(0.25, 0.5), Vector2(0.9, 0.15)]
			var l: Vector2 = looks[i] * watch
			if t >= T_FLEX:
				var show := _s(T_FLEX, T_FLEX + 0.25) * (1.0 - _s(T_CHARGE - 0.2, T_CHARGE))
				l = Vector2(-0.8, 0.2) * show
				for s in ["L", "R"]:
					_me.arm(s, Vector3(1, -0.45, 0).lerp(Vector3(0.8, -0.5, 0.4), show), Vector3(1, -0.35, 0.12).lerp(Vector3(0.1, 0.8, 0.6), show))
					_me.fist(s, absf(sin(_k(T_FLEX + 0.15, T_CHARGE - 0.1) * PI * 2.0)))
			_me.turn("chest", Vector3(l.y * 0.25, l.x * 0.2, 0))
			_me.turn("head", Vector3(l.y, l.x * 0.8, 0))
	elif t < T_WAKE:
		_me.blend(P.fit, P.limp, _s(T_CHARGE + 0.2, T_CHARGE + 0.9))
		var buzz := _k(T_CHARGE + 1.0, T_WAKE)
		_me.turn("chest", Vector3(sin(t * 70.0) * 0.03 * buzz, 0, sin(t * 53.0) * 0.03 * buzz))
		_me.turn("head", Vector3(-0.3 * buzz * buzz, sin(t * 61.0) * 0.05 * buzz, 0))
	elif t < T_WAKE + 0.6:
		_me.blend(P.limp, P.surge, _out(_k(T_WAKE, T_WAKE + 0.15)))
	elif t < T_WAKE + 1.05:
		_me.blend(P.surge, P.crouch, _s(T_WAKE + 0.6, T_WAKE + 0.8))
	else:
		_me.blend(P.crouch, P.reach, _s(T_WAKE + 1.05, T_GUN - 0.1))
		_catch_hand()
	# Crouch and limp drop the soles through the belt. Stand him back on the deck.
	_plant_on_deck()
	# The pistol comes in handle-first. The hand is already turned to the grip.
	var g := _k(T_GUN - 0.45, T_GUN)
	_gun.visible = g > 0.0 and t < T_CATCH
	if _gun.visible:
		var held := _held_gun()
		var from := held.origin + Vector3(-3.5, 1.15, 0.45)
		_gun.global_transform = Transform3D(Basis.from_euler(Vector3(g * TAU * 2.0, PI / 2.0, 0.0)), from.lerp(held.origin, g) + Vector3.UP * sin(g * PI) * 0.45)
		_gun.scale = Vector3.ONE * SIZE
		var settle := _s(T_GUN - 0.18, T_GUN)
		if settle > 0.0:
			_gun.global_transform = _gun.global_transform.interpolate_with(held, settle)
		if t >= T_GUN:
			_gun.global_transform = held

## Opens the hand, turns it onto the grip, then closes as the gun arrives.
func _catch_hand() -> void:
	# The raised hand is out and open at 25.67. Start closing on that pose, and finish when the gun stops.
	var close_from := 25.65
	var shut := 0.92
	if t >= T_GUN - 0.55:
		shut = lerpf(0.92, 0.0, _s(T_GUN - 0.55, close_from))
	var curl := 0.0
	if t >= close_from:
		# Fingers bend on the raised-hand frame, then keep closing until the gun stops.
		curl = lerpf(0.52, 1.0, _k(close_from, T_GUN))
	_pistol_fingers(curl)
	if curl <= 0.0:
		_me.fist("R", shut)
	var turn := _s(T_GUN - 0.5, T_GUN - 0.12)
	if t >= T_GUN - 0.12:
		turn = 1.0
	_face_grip(turn)

## Raises the body so the lowest sole stays on the belt.
func _plant_on_deck() -> void:
	var sk: Skeleton3D = _body.get("_skeleton")
	sk.force_update_all_bone_transforms()
	var low := minf(_sole_y("feet.L"), _sole_y("feet.R"))
	if low < DECK:
		_body.position.y += DECK - low

## Lowest skinned point of one of J4ck's feet, in world height.
func _sole_y(id: String) -> float:
	var sk: Skeleton3D = _body.get("_skeleton")
	var rig = _body.get("rig")
	var mesh: MeshInstance3D = rig._mounts[id].meshes[0]
	var skin: Skin = mesh.skin
	var arrays := mesh.mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var stride := 4 if bones.size() < verts.size() * 8 else 8
	var low := 999.0
	for i in verts.size():
		var posed := Vector3.ZERO
		var total := 0.0
		for k in stride:
			var w: float = weights[i * stride + k]
			if w <= 0.0:
				continue
			var bind := bones[i * stride + k]
			var bone := skin.get_bind_bone(bind)
			if bone < 0:
				bone = sk.find_bone(skin.get_bind_name(bind))
			posed += ((sk.get_bone_global_pose(bone) * skin.get_bind_pose(bind)) * verts[i]) * w
			total += w
		if total > 0.0:
			posed /= total
		low = minf(low, (sk.global_transform * posed).y)
	return low

## Finger curl of the live pistol hold: the handle sits in the fist, the index stays on the trigger.
func _pistol_fingers(k: float) -> void:
	if k <= 0.0:
		return
	var o := -1.0
	for i in 4:
		var first := 8.0 if i == 0 else 30.0
		var second := 6.0 if i == 0 else 62.0
		_me._curl("f%da.R" % i, Vector3.BACK, -o * first * k)
		_me._curl("f%db.R" % i, Vector3.BACK, -o * second * k)
	_me._curl("tha.R", Vector3.RIGHT, 40.0 * k)
	_me._curl("thb.R", Vector3.BACK, -o * 20.0 * k)

## Turns the right hand so the pistol grip sits where the live hold puts it.
func _face_grip(weight: float) -> void:
	if weight <= 0.0:
		return
	var bone := _me.bone("hand.R")
	var posed := _me.sk.get_bone_global_pose(bone)
	var want := (_grip_gun_basis() * HOLD_GUN.basis.inverse()).orthonormalized()
	var spun := posed.basis.orthonormalized().slerp(want, weight)
	_me._set_basis(bone, spun)

## Barrel toward the throw, top of the pistol up, in skeleton space.
func _grip_gun_basis() -> Basis:
	var barrel := Vector3(-0.9, 0.06, 0.32).normalized()
	var z := -barrel
	var x := Vector3.UP.cross(z).normalized()
	var y := z.cross(x).normalized()
	var world := Basis(x, y, z)
	return (_me.sk.global_transform.basis.inverse() * world).orthonormalized()

## The thrown pistol seated in the right hand, same offset as the live hold.
func _held_gun() -> Transform3D:
	var hand := _me.sk.get_bone_global_pose(_me.bone("hand.R"))
	var held := _me.sk.global_transform * hand * HOLD_GUN
	held.basis = held.basis.orthonormalized()
	return held

func _claw_at() -> Vector3:
	var hold := REST + Vector3(0, GRIP, 0)
	var over := Vector3(DROP_X, DECK + LOW + 1.5, 0)
	if t < T_GRAB:
		var k := _k(T_CLAW - 0.4, T_GRAB - 0.15)
		return hold + Vector3(0, (1.0 - _out(k)) * 6.0, 0)
	if t < T_LET:
		var k := _s(T_GRAB + 0.25, T_LET - 0.1)
		var up := _s(T_GRAB + 0.2, T_GRAB + 0.9)
		var p := hold.lerp(over, k)
		p.y = lerpf(hold.y, over.y, up) + sin(k * PI) * 0.7
		return p
	return over + Vector3(0, _in(_k(T_LET + 0.2, T_LET + 1.4)) * 8.0, 0)

func _move_claw() -> void:
	_claw.visible = t > T_CLAW - 0.5 and t < T_LET + 1.4
	_claw.position = _claw_at()
	var open := 0.6
	if t > T_GRAB - 0.15:
		open = lerpf(0.6, 0.0, _out(_k(T_GRAB - 0.12, T_GRAB)))
	if t > T_LET - 0.05:
		open = lerpf(0.0, 0.8, _out(_k(T_LET - 0.05, T_LET + 0.1)))
	for f in _fingers:
		f.rotation.z = open
	_claw.rotation.y = sin(t * 2.0) * 0.1 * (1.0 - _k(T_GRAB - 0.5, T_GRAB))

## Where the loose head is, and how it is turned.
func _loose_head() -> Transform3D:
	# Each turn starts from wherever the last one had got to.
	var pose := Vector3(GLANCES[0][1], GLANCES[0][2], GLANCES[0][3])
	var from := pose
	var to := pose
	var began := 0.0
	var took := 1.0
	for g: Array in GLANCES.slice(1):
		if t < g[0]:
			break
		from = from.lerp(to, smoothstep(0.0, took, g[0] - began))
		to = Vector3(g[1], g[2], g[3])
		began = g[0]
		took = g[4]
	var k := clampf((t - began) / took, 0.0, 1.0)
	pose = from.lerp(to, smoothstep(0.0, 1.0, k))
	# A little overshoot as it stops.
	var settle := maxf(t - began - took * 0.6, 0.0)
	pose += (to - from) * 0.07 * sin(settle * 22.0) * exp(-settle * 9.0)
	_look = Vector2(pose.x, pose.y)
	var was := Vector3(0, 0, 1)
	_dart = was
	var darted := 0.0
	for d: Array in DARTS:
		if t >= d[0]:
			was = _dart
			_dart = Vector3(d[1], d[2], d[3])
			darted = t - d[0]
	_dart = was.lerp(_dart, _out(clampf(darted / 0.16, 0.0, 1.0)))
	_glance = _look + Vector2(_dart.x, -_dart.y) * 0.5
	# The beam swings after the eyes without whipping about.
	_beam = _look + Vector2(_dart.x, -_dart.y) * 0.25
	var at := REST
	var roll := pose.z
	var seat_y := DECK + HEAD.y * SIZE
	if t >= T_GRAB and t < T_LET:
		at = _claw_at() - Vector3(0, GRIP, 0)
		var sw := sin((t - T_GRAB) * 7.0) * 0.12 * exp(-(t - T_GRAB))
		roll = sw
		_glance = Vector2(sin(t * 9.0) * 0.8, 0.2)
		_look = Vector2(0, -0.2 * (1.0 - _k(T_GRAB, T_GRAB + 0.2)))
	elif t >= T_LET:
		var low := DECK + LOW
		roll = 0.0
		at = Vector3(_x, lerpf(low + 1.5 - GRIP, low, pow(_k(T_LET, T_LAND), 2.0)), HEAD.z * SIZE * _k(T_LET, T_LAND))
		if t >= T_LAND:
			var b := t - T_LAND
			at.y = low + absf(sin(b * 14.0)) * 0.06 * exp(-b * 8.0)
			roll = sin(b * 20.0) * 0.1 * exp(-b * 7.0)
			# Looks down the line, then at us.
			var g2 := Vector2(1.1, 0.0) if t < T_BUILD - 0.7 else Vector2(0.2, 0.0)
			var g1 := Vector2(0, 0) if t < T_BUILD - 0.7 else Vector2(1.1, 0.0)
			var s2 := t - (T_LAND + 0.4) if t < T_BUILD - 0.7 else t - (T_BUILD - 0.7)
			_glance = g1.lerp(g2, _out(clampf(s2 / 0.12, 0, 1)))
			_look = g1.lerp(g2, smoothstep(0.1, 0.6, s2))
			# Up out of the way, then down onto the neck.
			var rise := _s(T_BUILD - 0.2, T_BUILD + 0.4)
			var fall := _in(_k(T_BUILD + 0.95, T_BUILD + SEAT))
			at.y = lerpf(lerpf(at.y, seat_y + 0.4, rise), seat_y, fall)
			_look = _look.lerp(Vector2(0, 0.4 * rise), rise)
			_glance = _glance.lerp(Vector2(0, 0.6), rise)
	return Transform3D(Basis.from_euler(Vector3(_look.y, _look.x, roll)), at)

func _move_parts(delta: float) -> void:
	var inv := _me.sk.global_transform.affine_inverse()
	var loose := t < T_BUILD + SEAT
	var head_shift := Transform3D.IDENTITY
	var hb := _me.bone("head")
	var now := _me.sk.get_bone_global_pose(hb) * _me.sk.get_bone_global_rest(hb).affine_inverse()
	if loose:
		_head = _loose_head()
		var want := inv * Transform3D(_head.basis.scaled(Vector3.ONE * SIZE), _w(_head.origin))
		head_shift = want * (now * Transform3D(Basis(), HEAD)).affine_inverse()
		_me.shift("head", head_shift)
		_cradle.visible = true
		_cradle.position = Vector3(0, (maxf(_head.origin.y, DECK + LOW) if t > T_LAND else DECK + LOW) - DECK - 0.16, 0)
	else:
		_me.seat("head")
		var g := _me.sk.global_transform * now
		_head = Transform3D(g.basis.orthonormalized(), g * HEAD - _home)
		_glance = Vector2.ZERO
		_look = Vector2.ZERO
		var back := _s(T_BUILD + SEAT, T_BUILD + SEAT + 0.3)
		_cradle.position = Vector3(0, HEAD.y * SIZE - 0.16 - back * 0.3, -back * 0.45)
		_cradle.visible = back < 1.0
	_head_shift = head_shift

	for i in STATIONS.size():
		var a := T_BUILD + i * STEP
		var st: Dictionary = STATIONS[i]
		for j in 2:
			var part: Array = st.parts[j]
			var id: String = part[0]
			var e: Dictionary = _me.mounts[id]
			var land: float = a + SEAT + part[3]
			var on := t >= land - 0.75
			var worn: String = part[4] if part.size() > 4 else ""
			_me.show(id, on)
			_me.show(worn, on)
			if not on:
				continue
			var k := _k(land - 0.75, land)
			if k < 1.0:
				var c := _me.centre(id)
				var way: Vector3 = part[1]
				var side := 1.0 if j == 0 else -1.0
				var src := _source(side) - c
				var off: Vector3
				var spin := 0.0
				if k < 0.62:
					var q := _out(k / 0.62)
					off = src.lerp(way, q) + Vector3(0, sin(q * PI) * 0.4, 0)
					spin = 1.0 - q * 0.85
				else:
					var q := _in((k - 0.62) / 0.38)
					off = way * (1.0 - q)
					spin = 0.15 * (1.0 - q)
				var r := Basis.from_euler((part[2] as Vector3) * spin)
				var moved := Transform3D(r, c + off - r * c)
				_me.shift(id, moved)
				if worn != "":
					_me.shift(worn, moved)
				e.off = off
			elif e.has("off"):
				e.erase("off")
				_me.seat(id)
				if worn != "":
					_me.seat(worn)
			e.heat = move_toward(e.heat, 0.0, delta * 2.0)
			_me.set_one(id, "heat", Vector3(1.0, 0.45, 0.12) * e.heat * 0.6)
			# Lamps stay dark until the core charges, apart from a test flicker.
			var test := _s(a + WELD_B, a + WELD_B + 0.08) * (1.0 - _s(a + WELD_B + 0.15, a + WELD_B + 0.35))
			var lit := maxf(test, _s(T_CHARGE + 1.0 + i * 0.4, T_CHARGE + 1.3 + i * 0.4))
			_me.lamps(id, lit)
			_me.lamps(worn, lit)

var _head_shift := Transform3D.IDENTITY

## Where parts are picked up, in skeleton space.
func _source(side: float) -> Vector3:
	return Vector3(side * 1.3, 0.9, -0.8)

func _move_tools(delta: float) -> void:
	var i := clampi(int((t - T_BUILD) / STEP), 0, 2)
	var a := T_BUILD + i * STEP
	var u := t - a
	var st: Dictionary = STATIONS[i]
	var busy := t >= T_BUILD - 0.2 and t < T_FLEX
	if t < T_BUILD:
		u = t - T_BUILD
	_spark_due -= delta
	var emit := _spark_due <= 0.0
	if emit:
		_spark_due = 0.03
	for n in _tools.size():
		var tool: Dictionary = _tools[n]
		var side: float = tool.side
		var root: Vector3 = _trolley.position + (tool.root as Vector3)
		var idle := root + Vector3(side * 0.5, -1.0, -0.2 + sin(t * 1.5 + n) * 0.05)
		if t > T_FLEX:
			var up := _s(T_FLEX, T_FLEX + 0.8)
			root += Vector3(side * 0.4, 3.0, -1.0) * up
			idle = idle.lerp(root + Vector3(side * 0.6, -0.8, -0.8), up)
		tool.hanger.position = root
		var goal := idle
		var welding := false
		var torch := false
		if busy:
			var part: Array = st.parts[n]
			var id: String = part[0]
			var land: float = SEAT + part[3]
			var e: Dictionary = _me.mounts[id]
			var c: Vector3 = _me.sk.global_transform * (_me.centre(id) + (e.get("off", Vector3.ZERO) as Vector3)) - _home
			if u < land - 0.75:
				c = _me.sk.global_transform * _source(side) - _home
			var held := c + Vector3(side * 0.12, 0.05, -0.05)
			var p := _joint(i, n) + Vector3(0, sin(u * 9.0) * 0.05, cos(u * 7.0) * 0.04)
			var away := held + Vector3(side * 0.45, 0.3, -0.1)
			if u < land:
				goal = idle.lerp(held, smoothstep(land - 1.0, land - 0.75, u))
			elif u < WELD_A:
				var q := clampf((u - land) / (WELD_A - land), 0, 1)
				goal = held.lerp(away, smoothstep(0, 0.5, q)).lerp(p, smoothstep(0.5, 1.0, q))
				torch = q > 0.5
			else:
				torch = true
				welding = u < WELD_B
				goal = p.lerp(idle, smoothstep(WELD_B, STEP, u))
		var glow: MeshInstance3D = tool.glow
		glow.visible = welding
		tool.halo.visible = welding
		tool.torch.visible = torch
		tool.grip.visible = not torch
		if welding:
			glow.position = goal
			glow.scale = Vector3.ONE * randf_range(0.22, 0.4)
			tool.halo.position = goal
			tool.halo.scale = Vector3.ONE * randf_range(0.8, 1.3)
			if emit:
				_sparks(goal, 3, 3.2, Vector3(side * 0.8, 0.3, 0.6))
			if n == 0:
				_light(goal + Vector3(-0.3, 0.3, 0.9), WELD, randf_range(1.5, 3.5), 6.0)
		_reach(tool, root, goal, torch)
	# Charger.
	_charger.visible = t > T_CHARGE + 0.2 and t < T_WAKE + 0.8
	if _charger.visible:
		var down := _out(_k(T_CHARGE + 0.3, T_CHARGE + 0.95)) * (1.0 - _in(_k(T_WAKE, T_WAKE + 0.7)))
		_charger.position = Vector3(_x, DECK + 1.5 + (1.0 - down) * 4.0, 0)
		if t > T_CHARGE + 1.0 and t < T_WAKE:
			var k := _k(T_CHARGE + 1.0, T_WAKE)
			_light(Vector3(_x, DECK + 1.6, 1.0), _cyan, (1.5 + k * 3.0) * randf_range(0.6, 1.2), 7.0)
			if emit:
				var p = Bits.pool(_fx)
				var c := Vector3(_x, DECK + 1.3, 0.1)
				for m in 2:
					var d := Vector3(randf_range(-1, 1), randf_range(-0.6, 1), randf_range(-1, 1)).normalized()
					p.emit(Bits.SPARK, _w(c + d * 2.2), -d * 2.2 / 0.35, 0.35, 0.03, _cyan, 0.0, 0.0)
				if randf() < 0.3:
					var s := 1.0 if randf() < 0.5 else -1.0
					var from := _charger.position + Vector3(s * 0.5, 0.05, 0)
					Fx.cut(_fx, _w(from), _w(Vector3(_x + s * randf_range(0.15, 0.35), DECK + randf_range(0.5, 1.35), 0.1)), _cyan, 0.45, 0.12, Fx.BOLT, false)

## Bends a two-link tool so its tip meets `goal`.
func _reach(tool: Dictionary, root: Vector3, goal: Vector3, torch: bool) -> void:
	var side: float = tool.side
	var dir := (goal - (root + Vector3(side * 0.8, -0.8, -0.2))).normalized()
	Factory.reach(tool.a, tool.b, tool.torch if torch else tool.grip, root, goal, Vector3(side, 0.8, -0.6), dir, torch)

func _move_eyes() -> void:
	var p := _curve(WAKE_EYES, t - T_ON)
	if t > T_CHARGE + 0.3 and t < T_WAKE:
		p = lerpf(1.0, 0.15, _s(T_CHARGE + 0.3, T_CHARGE + 0.8))
		if t > T_WAKE - 0.5:
			p = maxf(p, _curve(STRIKE, t - (T_WAKE - 0.5)))
	_power = p
	_me.lamps("eyes", p)
	# Blink now and then; wide when startled, narrow when set.
	var open := 1.0
	for b in [2.22, 3.72, 4.68, 6.02, T_LAND + 0.3, T_BUILD + 2.7, T_FLEX + 0.1]:
		open = minf(open, clampf(absf(t - b) / 0.08, 0.1, 1.0))
	if t < T_GRAB:
		open *= _dart.z
	elif t < T_LAND:
		open = 1.35
	if t > T_GUN and t < T_OUT:
		open = 0.75
	open *= lerpf(0.4, 1.0, _s(T_ON + 0.4, T_ON + 0.85))
	var lead := (_glance - _look)
	var o := Vector3(clampf(lead.x * 0.05, -0.028, 0.028), clampf(-lead.y * 0.04, -0.015, 0.015), 0.004)
	var sq := Basis.from_scale(Vector3(1.0 - absf(o.x) * 4.0, open, 1.0))
	if t < T_GRAB:
		# Narrower eyes have room to dart about the visor.
		var awake := _s(T_ON + 0.6, T_ON + 1.0)
		o = Vector3(_dart.x * 0.03, _dart.y * 0.009, 0.004)
		sq = Basis.from_scale(Vector3(lerpf(1.0, 0.72, awake) - absf(_dart.x) * 0.08, open, 1.0))
	var local := Transform3D(sq, EYES + o - sq * EYES)
	if t < T_BUILD + SEAT:
		var hb := _me.bone("head")
		var now := _me.sk.get_bone_global_pose(hb) * _me.sk.get_bone_global_rest(hb).affine_inverse()
		_me.shift("eyes", _head_shift * now * local * now.affine_inverse())
	elif t < T_END - 0.5:
		_me.nudge("eyes", local)
	else:
		_me.seat("eyes")
	var face := _head * Vector3(o.x, o.y, 0.2)
	var dark := 1.0 - _s(T_BAY, T_BAY + 1.2)
	var gaze := Basis.from_euler(Vector3(maxf(_beam.y * 0.8, -0.3) + 0.12, _beam.x, 0)) * Vector3.BACK
	if t >= T_GRAB:
		gaze = _head.basis * Vector3(0, -0.2, 1)
	_aim_shaft(_gaze, face, gaze, 3.6, 0.3 * p * dark * (1.0 - 0.7 * _s(6.5, 7.0)))
	var flare := 1.0 - _k(T_WAKE, T_WAKE + 1.2) if t >= T_WAKE else 0.0
	_eye_glow.visible = p > 0.01
	_eye_glow.position = face
	_eye_glow.scale = Vector3.ONE * (0.55 + flare * 1.2)
	(_eye_glow.material_override as ShaderMaterial).set_shader_parameter("power", p * (0.35 + 0.4 * dark + flare))
	if dark > 0.0:
		_light(face + gaze.normalized() * 1.2 + Vector3(0, 0.35, 0), _cyan, 2.4 * p * dark, 4.0)
		_light(face + gaze.normalized() * 0.6 + Vector3(0, 0.2, 0), _cyan, 0.35 * p * dark, 1.8)

func _light_up() -> void:
	var bay := _curve(WARM, t - T_BAY)
	for i in 5:
		# Each tube strikes in turn down the line.
		var on := _curve(STRIKE, t - (T_BAY + i * 0.16))
		var sh := _shafts[i]
		sh.visible = on > 0.005
		(sh.material_override as ShaderMaterial).set_shader_parameter("power", 0.16 * on * (1.0 - _k(T_OUT, T_OUT + 0.6)))
	var home := _s(T_OUT, T_OUT + 2.0)
	var dim := 1.0 - 0.55 * _s(T_CHARGE + 0.3, T_CHARGE + 1.0) * (1.0 - _k(T_WAKE, T_WAKE + 0.05))
	var flick := EnvLights.falter(EnvLights.clock) if bay > 0.85 or home > 0.2 else 1.0
	var level := lerpf(0.03 + 0.6 * bay * dim, 1.0, home) * flick
	var was := EnvLights.shown
	var cool := Vector3(0.8, 0.9, 1.15).lerp(Vector3.ONE, maxf(bay, home))
	RenderingServer.global_shader_parameter_set("room_light", Vector4(was.x * level * cool.x, was.y * level * cool.y, was.z * level * cool.z, was.w))
	_key.light_energy = _key_was * lerpf(0.8 * bay * dim, 1.0, home) * lerpf(1.0, flick, 0.55)
	_env.ambient_light_energy = _amb_was * lerpf(0.05 + 0.7 * bay * dim, 1.0, home) * lerpf(1.0, flick, 0.4)
	_me.set_all("dusk", lerpf(0.04 + 0.9 * bay * lerpf(dim, 1.0, 0.5), 1.0, home))
	_works.call("dim", lerpf(0.03 + 0.5 * bay * dim, 1.0, home) * flick, lerpf(1.2, 1.0, bay), bay)
	if _claw.visible and t < T_BAY + 0.3:
		_light(_claw.position + Vector3(0.3, 0.5, 0.8), Color(1, 0.3, 0.2), _k(T_CLAW - 0.5, T_CLAW) * (1.0 - _s(T_BAY - 0.2, T_BAY + 0.3)), 3.5)
	if _burst > 0.0:
		_light(_burst_at, _burst_col, 5.0 * _burst, 7.0)
	var stage := bay * (1.0 - home)
	if stage > 0.0:
		var c := Vector3(_x, DECK, 0)
		_light(c + Vector3(1.8, 3.0, 2.6), Color(1.0, 0.88, 0.78), 2.4 * stage * dim, 7.0)
		_light(c + Vector3(-1.6, 2.4, -1.2), Color(1.0, 0.5, 0.2), 3.0 * stage, 5.0)
		_light(c + Vector3(-2.2, 1.4, 2.0), _cyan, 1.6 * stage, 6.0)
		# Gives way to the eye lights while they fade, so it never pops in.
		_light(Vector3(-4, 3.5, -3.5), AMBER, 3.5 * stage * dim * _s(T_BAY + 1.2, T_BAY + 2.0), 12.0)
	var off := 1.0 - bay
	if _lights.is_empty():
		RenderingServer.global_shader_parameter_set("live_col0", Vector4(0, 0, 0, off))
	for i in _lights.size():
		var l: Array = _lights[i]
		var at: Vector3 = l[0]
		var c: Color = l[1]
		RenderingServer.global_shader_parameter_set("live_at%d" % i, Vector4(at.x, at.y, at.z, l[2]))
		RenderingServer.global_shader_parameter_set("live_col%d" % i, Vector4(c.r, c.g, c.b, off if i == 0 else 0.0))
	RenderingServer.global_shader_parameter_set("lamp_live", _lights.size())

# --- camera ---

func _orbit(c: Vector3, yaw: float, pitch: float, dist: float) -> Vector3:
	return c + Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * dist

func _move_camera() -> void:
	var h := _head.origin
	var c := Vector3(_x, DECK + 1.0, 0)
	var at := h
	var eye := h
	var fov := 38.0
	var roll := 0.0
	if t < 3.8:
		# Slow push toward the waking face.
		var k := _s(0.0, 3.8)
		eye = _orbit(REST, 0.25 - k * 0.2, 0.08, lerpf(2.3, 1.4, k))
		at = REST
	elif t < 5.40:
		# Hold the reject in view until its lamps go out.
		var k := _k(3.8, 4.7)
		eye = REST + Vector3(0.4 - k * 0.15, 0.3, 1.5)
		at = REST + Vector3(-0.9, -0.05, -0.4)
		fov = 45.0
	elif t < 5.5:
		var k := _k(5.40, 5.5)
		eye = REST + Vector3(-0.5 + k * 0.15, 0.6, 1.6)
		at = REST + Vector3(0.9, -0.25, -0.7)
		fov = 45.0
	elif t < T_CLAW + 0.3:
		var k := _s(5.5, T_CLAW + 0.3)
		eye = _orbit(REST, -0.2 + k * 0.2, lerpf(0.05, -0.12, k), lerpf(1.45, 1.9, k))
		at = REST + Vector3(0, 0.25 * _s(6.5, T_CLAW + 0.3), 0)
	elif t < T_GRAB + 0.3:
		# Low and wide as the claw comes down.
		var k := _k(T_CLAW + 0.3, T_GRAB + 0.3)
		eye = REST + Vector3(1.2 - k * 0.4, -0.2, 2.8 - k * 0.5)
		at = REST + Vector3(0, lerpf(0.9, 0.35, _out(k)), 0)
		fov = 45.0
		roll = -0.08
	elif t < T_LAND + 0.5:
		var k := _s(T_GRAB + 0.3, T_LAND + 0.3)
		at = h + Vector3(0, 0.15, 0)
		eye = _orbit(at, lerpf(0.5, 0.6, k), lerpf(0.05, 0.3, k), lerpf(3.0, 2.8, k))
		fov = 42.0
		roll = 0.06 * sin(k * PI)
	elif t < T_BUILD:
		# Wide reveal of the line waking up.
		var k := _s(T_LAND + 0.5, T_BUILD)
		at = Vector3(_x + lerpf(3.0, 1.0, k), 1.8, -0.5)
		eye = Vector3(_x + lerpf(7.5, 4.0, k), lerpf(1.3, 2.2, k), lerpf(5.5, 4.5, k))
		fov = 50.0
	elif t < T_FLEX:
		var i := clampi(int((t - T_BUILD) / STEP), 0, 2)
		var k := _k(T_BUILD + i * STEP, T_BUILD + (i + 1) * STEP)
		var punch := 1.0 - 0.07 * exp(-maxf(k * STEP - SEAT, 0.0) * 6.0) * float(k * STEP > SEAT)
		match i:
			0:
				at = c.lerp(h, 0.45) + Vector3(0, 0.1, 0)
				eye = _orbit(at, lerpf(0.6, 0.2, k), 0.08, 3.5 * punch)
			1:
				at = c + Vector3(0, lerpf(-0.3, -0.1, k), 0)
				eye = _orbit(at, lerpf(-0.6, -0.15, k), 0.02, 3.8 * punch)
				fov = 44.0
				roll = 0.05
			2:
				at = c + Vector3(0, 0.3, 0)
				eye = _orbit(at, lerpf(-0.3, 0.25, k), 0.18, 4.2 * punch)
				fov = 42.0
	elif t < T_CHARGE:
		# Close on one hand as it flexes.
		var k := _k(T_FLEX, T_CHARGE)
		at = c + Vector3(-0.3, 0.42, 0.2)
		eye = _orbit(at, lerpf(-0.3, -0.5, k), 0.1, lerpf(2.1, 1.85, k))
		roll = 0.04
	elif t < T_WAKE:
		var k := _k(T_CHARGE, T_WAKE)
		at = (c + Vector3(0, 0.4, 0)).lerp(h, k * 0.7)
		eye = _orbit(at, lerpf(0.6, 0.1, k), lerpf(0.0, 0.05, k), lerpf(5.0, 2.4, k * k))
		fov = lerpf(40.0, 46.0, k)
	elif t < T_WAKE + 1.05:
		var k := _out(_k(T_WAKE, T_WAKE + 1.05))
		at = c
		eye = _orbit(at, lerpf(0.1, 0.35, k), -0.1, lerpf(2.2, 5.0, k))
		fov = 45.0
	elif t < T_TITLE:
		var k := _k(T_WAKE + 1.05, T_TITLE)
		at = c + Vector3(-0.5, 0.25, 0)
		eye = _orbit(at, lerpf(0.1, -0.2, k), 0.0, 3.8)
		fov = 40.0
	else:
		# Hero shot, then up and back to the game's own view.
		var k := _k(T_TITLE, T_OUT)
		var hero_at := Vector3(_x, lerpf(DECK, 0.0, _s(T_HOP, T_DOWN)) + 1.0, _step)
		var yaw := lerpf(-0.7, -0.4, _out(k))
		var pitch := lerpf(-0.1, -0.03, k)
		var dist := lerpf(3.7, 4.1, k)
		var side := Vector3(cos(yaw), 0, -sin(yaw))
		var o := _k(T_OUT, T_END)
		var e := o * o * (3.0 - 2.0 * o)
		e = e * e * (3.0 - 2.0 * e) * 0.5 + e * 0.5
		var game: Vector3 = _cam.get("follow_offset")
		var g_off := game - Vector3(0, 1.15, 0)
		var g_aim := LAND + Vector3(0, 1.15, 0)
		var g_pitch := asin(g_off.y / g_off.length())
		at = (hero_at + side * 1.0).lerp(g_aim, e)
		eye = _orbit(at, lerpf(yaw, 0.0, e), lerpf(pitch, g_pitch, e), lerpf(dist, g_off.length(), e * e * (1.5 - 0.5 * e)))
		fov = lerpf(40.0, _fov, e)
		roll = 0.04 * (1.0 - e)
	eye.y = maxf(eye.y, 0.25)
	var b := Basis.looking_at(at - eye, Vector3.UP) * Basis(Vector3.BACK, roll)
	if _shake > 0.0:
		eye += (b.x * sin(t * 83.0) + b.y * sin(t * 71.0 + 1.0)) * _shake
		b = b * Basis(Vector3.BACK, sin(t * 57.0) * _shake * 0.15)
	_cam.global_transform = Transform3D(b, _w(eye))
	_cam.fov = fov

# --- overlay ---

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 30
	add_child(layer)
	_ui = Control.new()
	_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.draw.connect(_paint_ui)
	layer.add_child(_ui)
	_logo = Art.icon(Art.LOGO, 0)
	_logo.size = Vector2(560, 229)
	_logo.pivot_offset = _logo.size * 0.5
	_logo.modulate.a = 0.0
	_ui.add_child(_logo)
	_name = Art.title("J4CK ONLINE", 34, Art.PALE)
	_name.size = Vector2(560, 50)
	_name.modulate.a = 0.0
	_ui.add_child(_name)
	_status = Art.slant("", 20, Art.CYAN)
	_status.visible = false
	_ui.add_child(_status)
	_skip = Art.label("TAP TO SKIP" if HudKey.touch else "", 15, Art.DIM, true)
	_skip.visible = HudKey.touch
	_skip.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_skip.size = Vector2(200, 24)
	_ui.add_child(_skip)

func _draw_ui() -> void:
	var v := _ui.size
	var bar := v.y * 0.09
	_black = 1.0 - _s(0.3, T_ON)
	_bars = 1.0 - _s(T_OUT + 0.8, T_END - 0.3)
	_status.position = Vector2(48, v.y - bar - 44)
	if _status.text != _typed:
		_typed = _status.text
		_typed_at = t
	_status.visible_ratio = clampf((t - _typed_at) / 0.3, 0.0, 1.0)
	_skip.position = Vector2(v.x - 232, v.y - bar * 0.5 - 12)
	_skip.modulate.a = 0.7 * _s(1.0, 2.0) * _bars
	var k := _k(T_TITLE, T_TITLE + 0.35)
	var gone := _s(T_OUT + 0.2, T_OUT + 0.9)
	var mid := Vector2(v.x * 0.71, v.y * 0.45)
	_logo.position = mid - _logo.size * 0.5 + Vector2(gone * 80.0, 0)
	_logo.scale = Vector2.ONE * lerpf(1.8, 1.0, _out(k)) * (1.0 + 0.04 * _k(T_TITLE, T_OUT))
	_logo.modulate.a = k * (1.0 - gone)
	_name.position = mid + Vector2(-280 - 40.0 * (1.0 - _out(_k(T_TITLE + 0.3, T_TITLE + 0.7))), 110)
	_name.modulate.a = _k(T_TITLE + 0.3, T_TITLE + 0.6) * (1.0 - gone)
	_ui.queue_redraw()

func _paint_ui() -> void:
	var v := _ui.size
	var bar := v.y * 0.09 * _bars
	var shade := _logo.modulate.a
	if shade > 0.0:
		Art.fade(_ui, Vector2(v.x, 0), Vector2(-v.x * 0.6, v.y), Color(Art.INK, 0.6 * shade))
	if _flash > 0.0:
		_ui.draw_rect(Rect2(Vector2.ZERO, v), Color(_flash_col, _flash))
	if _black > 0.0:
		_ui.draw_rect(Rect2(Vector2.ZERO, v), Color(0, 0, 0, _black))
	_ui.draw_rect(Rect2(0, 0, v.x, bar), Color.BLACK)
	_ui.draw_rect(Rect2(0, v.y - bar, v.x, bar), Color.BLACK)
