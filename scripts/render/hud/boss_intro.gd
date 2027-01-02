extends CanvasLayer
## The full-screen showcase that opens a boss fight. The game waits behind it.
## Every boss follows the same beats and length, each with its own entrance, backdrop, title and exit.

signal closed

const Art := preload("res://scripts/render/hud/hud_art.gd")
const Sfx := preload("res://scripts/render/test_sfx.gd")
const Rig := preload("res://scripts/render/foes/foe_rig.gd")
const Graphics := preload("res://scripts/autoload/graphics.gd")
const BACK: Shader = preload("res://scripts/render/hud/boss_intro_back.gdshader")
const BODY: Shader = preload("res://scripts/render/hud/boss_intro_body.gdshader")
const HELD: Array[String] = ["shoot", "reload", "dodge", "interact", "ability", "shove"]

## Seconds from the start: the boss lands and its name arrives, the line under it, the exit, the end.
const HIT := 0.8
const LINE := 1.3
const LEAVE := 3.6
const LENGTH := 4.1
const FOV := 28.0

## `style` picks the animation. `body` is where the boss stands and `text` where its name sits, both as
## shares of the screen. `align` runs from 0 (left) to 1 (right). `cues` are [time, sound, dB, pitch].
const SHOWS: Dictionary = {
	"forge-titan": {"style": 0, "line": "Has never once let anything cool before touching it.",
		"tint": "ff7a1a", "second": "ffc040", "body": Rect2(0.07, 0.16, 0.47, 0.8), "yaw": 0.55, "pitch": 0.42,
		"text": Vector2(0.55, 0.45), "align": 0.0, "wide": 0.42, "split": true, "tilt": -0.06,
		"cues": [[0.15, "fall", -8.0, 0.7], [HIT, "slam", -3.0, 0.8], [HIT, "quake", -8.0, 1.0], [2.3, "crusher-clang", -10.0, 0.8]]},
	"market-kingpin": {"style": 1, "line": "Owns every stall in the market. Still haggles.",
		"tint": "ff3aa8", "second": "30d8ff", "body": Rect2(0.5, 0.08, 0.46, 0.84), "yaw": -0.5, "pitch": 0.2,
		"text": Vector2(0.06, 0.48), "align": 0.0, "wide": 0.42, "split": false, "tilt": 0.04,
		"cues": [[0.1, "foe-fizz", -8.0, 0.8], [HIT, "zap", -8.0, 0.7], [HIT + 0.1, "break-coins", -9.0, 1.0]]},
	"vault-mainframe": {"style": 2, "line": "Have you tried turning it off and on again?",
		"tint": "30c8ff", "second": "b0f0ff", "body": Rect2(0.2, 0.04, 0.6, 0.66), "yaw": 0.35, "pitch": 0.3,
		"text": Vector2(0.5, 0.8), "align": 0.5, "wide": 0.7, "split": false, "tilt": 0.0, "upright": true,
		"cues": [[0.1, "firewall", -8.0, 1.0], [HIT, "grid", -6.0, 0.8], [HIT, "foe-bit", -8.0, 0.7]]},
	"clinic-chief": {"style": 3, "line": "Your appointment was three years ago. Now it's urgent.",
		"tint": "35d6ff", "second": "d8f8ff", "body": Rect2(0.05, 0.08, 0.44, 0.84), "yaw": 0.5, "pitch": 0.18,
		"text": Vector2(0.52, 0.42), "align": 0.0, "wide": 0.43, "split": true, "tilt": 0.0, "upright": true,
		"cues": [[0.1, "beam", -10.0, 1.3], [HIT, "zap", -6.0, 1.0], [HIT + 0.15, "foe-needle", -8.0, 0.8]]},
	"undercity-leviathan": {"style": 4, "line": "Somebody flushed something they really shouldn't have.",
		"tint": "a0e040", "second": "e8ffa0", "body": Rect2(0.48, 0.1, 0.5, 0.78), "yaw": -0.6, "pitch": 0.12,
		"text": Vector2(0.05, 0.42), "align": 0.0, "wide": 0.43, "split": true, "tilt": 0.0,
		"cues": [[0.0, "dig", -7.0, 0.7], [0.4, "splash-big", -4.0, 0.8], [HIT, "boss-rage", -9.0, 0.8]]},
	"transit-juggernaut": {"style": 5, "line": "Never on time. Always comes through the wall.",
		"tint": "ff5030", "second": "ffc030", "body": Rect2(0.53, 0.2, 0.45, 0.72), "yaw": 0.6, "pitch": 0.2,
		"text": Vector2(0.05, 0.42), "align": 0.0, "wide": 0.42, "split": false, "tilt": -0.05,
		"cues": [[0.0, "train-horn", -6.0, 1.0], [0.2, "boss-rush", -6.0, 1.0], [HIT, "slam", -5.0, 1.0], [HIT, "steam", -10.0, 1.0]]},
	"casino-house": {"style": 6, "line": "The odds are completely fair. He calculated them himself.",
		"tint": "ff4ab8", "second": "ffc840", "body": Rect2(0.2, 0.02, 0.6, 0.66), "yaw": -0.3, "pitch": 0.15,
		"text": Vector2(0.5, 0.83), "align": 0.5, "wide": 0.7, "split": false, "tilt": 0.0,
		"cues": [[0.1, "slots", -7.0, 1.0], [HIT, "jackpot", -6.0, 1.0], [HIT + 0.6, "ding", -9.0, 1.0]]},
	"station-overseer": {"style": 7, "line": "Sees everything. Yes, even your search history.",
		"tint": "ff4030", "second": "60b0ff", "body": Rect2(0.42, 0.1, 0.56, 0.72), "yaw": -0.45, "pitch": 0.3,
		"text": Vector2(0.05, 0.62), "align": 0.0, "wide": 0.4, "split": false, "tilt": 0.0, "upright": true,
		"cues": [[0.05, "warp", -6.0, 0.8], [0.4, "lock-on", -7.0, 1.0], [HIT, "mark", -7.0, 0.8], [HIT, "slam-light", -6.0, 0.7]]},
	"dojo-shogun": {"style": 8, "line": "Always bows before a duel. Then stabs you mid-bow.",
		"tint": "ff4a30", "second": "ffd0a0", "body": Rect2(0.04, 0.08, 0.44, 0.84), "yaw": 0.55, "pitch": 0.15,
		"text": Vector2(0.94, 0.5), "align": 1.0, "wide": 0.46, "split": false, "tilt": -0.04,
		"cues": [[0.1, "stance", -6.0, 0.8], [HIT - 0.08, "boss-slash", -4.0, 1.0], [HIT, "swing-katana", -6.0, 0.8]]},
	"plant-heap": {"style": 7, "line": "Every spare head on the line. None of them signed off.",
		"tint": "35d6ff", "second": "ffb040", "body": Rect2(0.06, 0.06, 0.5, 0.86), "yaw": 0.5, "pitch": 0.28,
		"text": Vector2(0.56, 0.46), "align": 0.0, "wide": 0.4, "split": true, "tilt": -0.03,
		"cues": [[0.1, "servo", -7.0, 0.8], [HIT, "crusher-clang", -5.0, 0.85], [HIT, "slam", -6.0, 0.9], [2.2, "foe-rivet", -9.0, 1.0]]},
}
const GLYPHS := "#%&@$?01<>/X"
const REEL := "7$XQ#A"

var _show: Dictionary = {}
var _style := 0
var _tint := Color.WHITE
var _second := Color.WHITE
var _t := 0.0
var _travel := 0.0
var _cues: Array = []
## Frames left of the warm-up draw.
var _warming := 0
static var _warmed := false

var _root := Control.new()
var _back := ColorRect.new()
var _body := TextureRect.new()
var _front := Control.new()
var _back_paint := ShaderMaterial.new()
var _body_paint := ShaderMaterial.new()
var _view := SubViewport.new()
var _camera := Camera3D.new()
var _holder := Node3D.new()
var _spin := Node3D.new()
var _rig: Rig
var _segs: Array[Node3D] = []
var _gap := 1.6
var _neck := 1.2
## Where the body stands at rest, and how tall it is in metres.
var _home := Vector3.ZERO
var _tall := 5.0
## The body's box on screen at rest, in pixels.
var _box := Rect2()
var _foot := Vector2.ZERO

var _font: Font = Art.FONT_SLANT
var _px := 100
## Each glyph of the name: [char, offset from the block's top left, width].
var _glyphs: Array = []
var _block := Vector2.ZERO
var _lines: PackedStringArray = []
var _line_px := 28
var _origin := Vector2.ZERO
var _jolt := Vector2.ZERO

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 50
	visible = false
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_back_paint.shader = BACK
	_body_paint.shader = BODY
	_back.material = _back_paint
	_body.material = _body_paint
	_body.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_body.stretch_mode = TextureRect.STRETCH_SCALE
	for c: Control in [_back, _body, _front]:
		c.set_anchors_preset(Control.PRESET_FULL_RECT)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_root.add_child(c)
	_front.draw.connect(_draw_front)
	_view.own_world_3d = true
	_view.transparent_bg = true
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	Graphics.follow(_view, Graphics.VIEW_GROUP)
	add_child(_view)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 0.7
	var world := WorldEnvironment.new()
	world.environment = env
	_view.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.9, 0.5, 0)
	sun.light_energy = 0.7
	_view.add_child(sun)
	_camera.fov = FOV
	_camera.near = 0.5
	_camera.far = 400.0
	_view.add_child(_camera)
	_camera.current = true
	_view.add_child(_holder)
	_holder.add_child(_spin)
	_body.texture = _view.get_texture()
	_body_paint.set_shader_parameter("body", _body.texture)

func is_open() -> bool:
	return visible and _warming == 0

func open(id: String, title: String) -> void:
	if not SHOWS.has(id):
		return
	_build(id, title)
	_warming = 0
	_warmed = true
	_root.modulate.a = 1.0
	visible = true
	get_tree().paused = true
	Sfx.cue(self, "boss-intro", -4.0, 1.0, 0.0)

## Draws the intro once behind the loading screen, so its shaders are ready before the fight.
func warm(id: String) -> void:
	if _warmed or not SHOWS.has(id) or is_open():
		return
	_warmed = true
	_build(id, "WARM UP")
	_warming = 4
	_cues.clear()
	_root.modulate.a = 0.01
	visible = true
	_t = HIT * 0.8
	_step(0.0)

func close() -> void:
	if not visible:
		return
	visible = false
	_clear()
	if _warming > 0:
		_warming = 0
		return
	for action in HELD:
		Input.action_release(action)
	get_tree().paused = false
	closed.emit()

func _clear() -> void:
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if _rig != null:
		_spin.remove_child(_rig)
		_rig.queue_free()
		_rig = null
	_segs.clear()

func _input(event: InputEvent) -> void:
	# Fingers still reach the touch controls, so they never lose track of one.
	if is_open() and not (event is InputEventScreenTouch or event is InputEventScreenDrag):
		get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	if _warming > 1:
		_warming -= 1
	elif _warming == 1:
		close()
	if not is_open():
		return
	# A slow first frame must not eat the entrance.
	_step(minf(delta, 0.05))
	if _t >= LENGTH:
		close()

func _build(id: String, title: String) -> void:
	_clear()
	_show = SHOWS[id]
	_style = _show.style
	_tint = Color(_show.tint)
	_second = Color(_show.second)
	_cues = (_show.cues as Array).duplicate()
	_t = 0.0
	_travel = 0.0
	var s := get_viewport().get_visible_rect().size
	var k := minf(1.0, (720.0 if Graphics.full_effects else 540.0) / s.y)
	_view.size = Vector2i(s * k)
	_rig = Rig.build(id)
	_rig._shade("room_lit", false)
	_rig.turn_rate = 1000.0
	_rig.floats = id == "casino-house"
	(_rig._paints[0].next_pass as ShaderMaterial).set_shader_parameter("width", 0.03)
	_spin.add_child(_rig)
	while _rig.part("seg%d" % _segs.size()) != null:
		_segs.append(_rig.part("seg%d" % _segs.size()))
	if _segs.size() > 1:
		_gap = absf(_rig._rest["seg1"].z - _rig._rest["seg0"].z)
		_neck = _rig._rest["seg0"].y
	_frame(s)
	_lay_text(title, s)
	var focus := _box.get_center() / s
	for paint: ShaderMaterial in [_back_paint, _body_paint]:
		paint.set_shader_parameter("style", _style)
		paint.set_shader_parameter("aspect", s.x / s.y)
		paint.set_shader_parameter("focus", focus)
		paint.set_shader_parameter("tint", _tint)
	_back_paint.set_shader_parameter("second", _second)
	_back_paint.set_shader_parameter("calm", (_origin + Vector2(_block.x * 0.5, _block.y * 0.6)) / s)
	_body_paint.set_shader_parameter("span", Vector2(_box.position.y / s.y, _box.end.y / s.y))
	_body_paint.set_shader_parameter("water", _foot.y / s.y if _style == 4 else 2.0)
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_step(0.0)

func _face(yaw: float) -> void:
	_rig.face = Vector2(sin(yaw), cos(yaw))
	_rig.snap()

## Stands the body inside its share of the screen.
func _frame(s: Vector2) -> void:
	_holder.transform = Transform3D()
	_spin.transform = Transform3D()
	_rig.position = Vector3.ZERO
	_face(_show.yaw)
	var points := PackedVector3Array()
	if _segs.is_empty():
		for p: MeshInstance3D in _rig._parts.values():
			if p.is_visible_in_tree():
				var b := p.get_aabb()
				for i in 8:
					points.append(p.global_transform * b.get_endpoint(i))
	else:
		_coil(0.0, 1.0)
		for i in 8:
			points.append(AABB(Vector3(-4.2, 0.0, -2.0), Vector3(8.4, 8.0, 4.0)).get_endpoint(i))
	var pitch: float = _show.pitch
	var basis_c := Basis(Vector3.RIGHT, -pitch)
	var inv := basis_c.inverse()
	var lo := Vector3.INF
	var hi := -Vector3.INF
	for i in points.size():
		points[i] = inv * points[i]
		lo = lo.min(points[i])
		hi = hi.max(points[i])
	var want: Rect2 = _show.body
	var tan_y := tan(deg_to_rad(FOV) * 0.5)
	var tan_x := tan_y * s.x / s.y
	var eye := (lo + hi) * 0.5
	eye.z = hi.z + (hi - lo).length() * 2.0
	var seen := Rect2()
	for n in 8:
		seen = _seen(points, eye, tan_x, tan_y)
		var depth := eye.z - (lo.z + hi.z) * 0.5
		var off := seen.get_center() - want.get_center()
		eye.x += off.x * 2.0 * tan_x * depth
		eye.y -= off.y * 2.0 * tan_y * depth
		eye.z += depth * (maxf(seen.size.x / want.size.x, seen.size.y / want.size.y) - 1.0)
	seen = _seen(points, eye, tan_x, tan_y)
	_camera.transform = Transform3D(basis_c, basis_c * eye)
	_box = Rect2(seen.position * s, seen.size * s)
	_home = Vector3.ZERO
	_tall = hi.y - lo.y
	_foot = _camera.unproject_position(Vector3.ZERO) / Vector2(_view.size) * s
	if _segs.is_empty():
		_foot = Vector2(_box.get_center().x, _box.end.y - _box.size.y * 0.08)

func _seen(points: PackedVector3Array, eye: Vector3, tan_x: float, tan_y: float) -> Rect2:
	var lo := Vector2.INF
	var hi := -Vector2.INF
	for p in points:
		var d := maxf(eye.z - p.z, 0.1)
		var at := Vector2(0.5 + (p.x - eye.x) / (d * tan_x) * 0.5, 0.5 - (p.y - eye.y) / (d * tan_y) * 0.5)
		lo = lo.min(at)
		hi = hi.max(at)
	return Rect2(lo, hi - lo)

## The leviathan rears out of the water. `up` runs from 0 (under) to 1 (reared).
func _coil(t: float, up: float) -> void:
	var sway := sin(t * 2.6) * 0.5
	var head := Vector3(-1.6 + sway * 0.4, lerpf(-3.0, 6.2, up) + sin(t * 3.1) * 0.2, 0.8)
	var yaw: float = _show.yaw + sin(t * 2.0) * 0.12
	var lean := lerpf(-0.9, 0.12, clampf(up, 0.0, 1.0))
	var b := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, lean)
	_rig.basis = b
	_rig.position = head - b * Vector3(0, _neck, 0)
	var into := _rig.transform.affine_inverse()
	var back := -b.z
	var at := head
	var way := back
	for i in _segs.size():
		var k := float(i) / 5.0
		# Back from the head, then down in an S into the water.
		var want := Vector3(lerpf(1.0, -0.6, smoothstep(0.2, 0.9, k)) + sin(t * 3.0 - i * 0.7) * 0.25, lerpf(-0.2, -1.6, smoothstep(0.0, 0.5, k)), -0.35)
		way = way.lerp(want.normalized(), 0.55 if i > 0 else 0.35).normalized()
		at += way * (_gap * (1.15 if i == 0 else 0.95))
		var fwd := -way
		var side := Vector3.UP.cross(fwd)
		side = side.normalized() if side.length() > 0.05 else Vector3.RIGHT
		var seg_b := Basis(side, fwd.cross(side), fwd)
		_segs[i].transform = into * Transform3D(seg_b, at)
		_segs[i].visible = at.y > -2.5

func _lay_text(title: String, s: Vector2) -> void:
	_font = Art.FONT_BOLD if _show.get("upright", false) else Art.FONT_SLANT
	var rows: PackedStringArray = title.split(" ") if _show.split else PackedStringArray([title])
	var room: float = _show.wide * s.x
	_px = 132 if rows.size() > 1 else (100 if _show.align == 0.5 else 124)
	var widest := 0.0
	for r in rows:
		widest = maxf(widest, _font.get_string_size(r, HORIZONTAL_ALIGNMENT_LEFT, -1, _px).x)
	if widest > room:
		_px = int(_px * room / widest)
		widest = room
	var align: float = _show.align
	var step := _px * 0.98
	_glyphs.clear()
	for r in rows.size():
		var row := rows[r]
		var w := _font.get_string_size(row, HORIZONTAL_ALIGNMENT_LEFT, -1, _px).x
		var x0 := (widest - w) * align
		for i in row.length():
			if row[i] == " ":
				continue
			var x := _font.get_string_size(row.substr(0, i), HORIZONTAL_ALIGNMENT_LEFT, -1, _px).x
			var cw := _font.get_string_size(row[i], HORIZONTAL_ALIGNMENT_LEFT, -1, _px).x
			_glyphs.append([row[i], Vector2(x0 + x, r * step + _px * 0.82), cw])
	_block = Vector2(widest, step * rows.size())
	_line_px = 28
	var wrap := maxf(widest, 380.0) if align != 0.5 else 900.0
	wrap = minf(wrap, maxf(room, 420.0))
	_lines.clear()
	var now := ""
	for word in (_show.line as String).split(" "):
		var next := word if now == "" else now + " " + word
		if now != "" and _line_w(next) > wrap:
			_lines.append(now)
			now = word
		else:
			now = next
	_lines.append(now)
	var high := _block.y + 30.0 + _lines.size() * _line_px * 1.3
	_origin = (_show.text as Vector2) * s - Vector2(_block.x * align, high * 0.5)

func _line_w(text: String) -> float:
	return Art.FONT_BOLD.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, _line_px).x

# --- timing ---

static func _k(t: float, from: float, span: float) -> float:
	return clampf((t - from) / span, 0.0, 1.0)

static func _out(k: float) -> float:
	return 1.0 - pow(1.0 - k, 3.0)

static func _over(k: float) -> float:
	var m := k - 1.0
	return 1.0 + 2.7 * m * m * m + 1.7 * m * m

static func _rnd(i: int, salt: float = 0.0) -> float:
	return fposmod(sin(i * 12.9898 + salt * 78.233) * 43758.5453, 1.0)

func _step(delta: float) -> void:
	var was := _t
	_t += delta
	while not _cues.is_empty() and _t >= float(_cues[0][0]):
		var c: Array = _cues.pop_front()
		Sfx.cue(self, c[1], c[2], c[3], 0.0)
	var t := _t
	var pre := _k(t, 0.0, HIT)
	var post := maxf(t - HIT, 0.0)
	var hit := exp(-post * 6.0) if t >= HIT else 0.0
	var landed := was < HIT and t >= HIT
	var leave := _k(t, LEAVE, LENGTH - LEAVE)
	var yaw: float = _show.yaw
	# A slow turn toward the viewer while the name is read.
	var drift := _k(t, HIT, LEAVE - HIT)
	var move := Vector3.ZERO
	var size := 1.0 + drift * 0.05
	var squash := 1.0
	var roll := 0.0
	var show := 1.0
	var glitch := 0.0
	var shade := 0.0
	var flash := hit * 0.5
	var smear := 0.0
	var rush := 0.0
	var knock := 0.0
	_rig.speed = 0.0
	_rig.charge = 0.0
	match _style:
		0:
			# Drops out of the dark and slams down, then hammers once more.
			var fall := _k(t, 0.3, HIT - 0.3)
			move.y = (1.0 - fall * fall) * 1.6
			squash = 1.0 - hit * 0.12
			yaw += drift * -0.25
			_rig.charge = 1.0 if t < HIT else (0.6 if t > 1.9 and t < 2.3 else 0.0)
			if landed or (was < 2.3 and t >= 2.3):
				_rig.kick()
			knock = hit * 22.0 + (exp(-(t - 2.3) * 8.0) * 8.0 if t >= 2.3 else 0.0)
		1:
			# Struts in from the wings; the neon catches as he stops.
			var walk := _k(t, 0.0, HIT)
			move.x = (1.0 - _out(walk)) * 1.1
			yaw = lerpf(-1.3, yaw, _out(_k(t, HIT - 0.3, 0.5))) + drift * 0.2
			_rig.speed = 5.0 if t < HIT - 0.1 else 0.0
			shade = 0.85 * (1.0 - _flicker(t))
			flash = 0.0
			_rig.charge = 0.8 if t > HIT and t < HIT + 0.5 else 0.0
			if was < HIT + 0.5 and t >= HIT + 0.5:
				_rig.kick()
		2:
			# Assembles out of broken data.
			show = _k(t, 0.15, HIT - 0.15)
			glitch = maxf(1.0 - _k(t, 0.2, HIT), 0.0)
			for g: float in [1.9, 2.9]:
				if t > g and t < g + 0.14:
					glitch = 0.5
			yaw += sin(t * 1.3) * 0.25
			_rig.charge = 0.7 if t > HIT and t < HIT + 0.4 else 0.0
			_rig.speed = 2.0 if t > HIT and t < HIT + 0.6 else 0.0
			knock = hit * 6.0
		3:
			# Scanned in from the top, then jolted awake.
			show = _k(t, 0.1, HIT - 0.15)
			shade = 0.6 if t < HIT else 0.0
			flash = hit * 0.8
			move.x = sin(t * 90.0) * 0.012 * hit
			yaw -= drift * 0.3
			_rig.charge = 1.0 if t > HIT and t < HIT + 0.45 else 0.0
			if was < HIT + 0.45 and t >= HIT + 0.45:
				_rig.kick()
			knock = hit * 8.0
		4:
			# Rumbles below, then bursts out of the sludge.
			var up := _over(_k(t, 0.35, HIT - 0.35 + 0.1))
			_coil(t, up)
			_rig.charge = 1.0 if t > 0.5 and t < 1.6 else 0.25
			flash = hit * 0.25
			knock = (4.0 if t < 0.4 else 0.0) + (exp(-(t - 0.4) * 4.0) * 14.0 if t > 0.4 else 0.0)
		5:
			# Charges in from the left and brakes hard.
			var run := _k(t, 0.15, HIT - 0.15)
			move.x = -(1.0 - _out(run)) * 2.6 + hit * 0.04
			roll = -hit * 0.14 + (0.0 if t >= HIT else -0.08)
			yaw = lerpf(1.35, yaw, _out(_k(t, HIT - 0.15, 0.45))) - drift * 0.25
			_rig.speed = 8.0 if t < HIT else 0.0
			smear = 1.0 - _k(t, HIT - 0.3, 0.35)
			rush = 1.0 - _out(_k(t, HIT - 0.2, 0.8)) * 0.85
			_travel += delta * (0.15 + rush * 3.0)
			_rig.charge = 0.8 if t > HIT + 0.2 and t < HIT + 0.7 else 0.0
			if was < HIT + 0.7 and t >= HIT + 0.7:
				_rig.kick()
			knock = hit * 16.0
		6:
			# Spins up out of the wheel.
			var grow := _k(t, 0.1, HIT - 0.1)
			size *= maxf(_over(grow), 0.01)
			yaw += (1.0 - _out(grow)) * TAU * 2.0 + drift * 0.3
			move.y = (1.0 - size) * 0.5
			_rig.whirl = 1.0 + (1.0 - _k(t, HIT, 1.0)) * 5.0
			_travel += delta * (0.4 + (1.0 - _k(t, HIT, 1.2)) * 4.0)
			_rig.charge = 0.8 if t > HIT + 0.5 and t < HIT + 0.9 else 0.0
			if was < HIT + 0.9 and t >= HIT + 0.9:
				_rig.kick()
			knock = hit * 8.0
		7:
			# Warps in out of deep space.
			var come := _k(t, 0.1, HIT - 0.1)
			move.z = -(1.0 - come * come) * 14.0
			move.y = (1.0 - come) * 1.5 + sin(t * 1.8) * 0.015
			yaw += (1.0 - _out(come)) * -2.5 + drift * 0.3
			rush = 1.0 - _k(t, HIT - 0.1, 0.5)
			_travel += delta * (0.2 + rush * 2.5)
			_rig.whirl = 1.0 + rush * 4.0
			_rig.charge = 0.8 if t > HIT and t < HIT + 0.5 else 0.0
			if landed:
				_rig.kick()
			knock = hit * 8.0
		8:
			# Waits as a shadow before the sun until one stroke lights him.
			show = _k(t, HIT - 0.02, 0.3)
			flash = hit * 0.6
			move.x = -hit * 0.08
			yaw -= drift * 0.3
			size += (1.0 - pre) * -0.06
			_rig.charge = 1.0 if t < HIT else 0.0
			if landed:
				_rig.kick()
			knock = hit * 12.0
	if _segs.is_empty():
		_face(yaw)
	var b := _camera.basis
	_holder.position = _home + (b.x * move.x + b.y * move.y + b.z * move.z) * _tall
	_spin.basis = Basis(Vector3.BACK, roll).scaled(Vector3(size * (2.0 - squash), size * squash, size))
	if not Graphics.shake:
		knock = 0.0
	_jolt = Vector2(sin(t * 83.0), cos(t * 71.0)) * knock
	_body.position = _jolt
	for paint: ShaderMaterial in [_back_paint, _body_paint]:
		paint.set_shader_parameter("t", t)
		paint.set_shader_parameter("leave", leave)
	_back_paint.set_shader_parameter("hit", hit)
	_back_paint.set_shader_parameter("lit", _k(t, HIT - 0.05, 0.2))
	_back_paint.set_shader_parameter("rush", rush)
	_back_paint.set_shader_parameter("travel", _travel)
	_back_paint.set_shader_parameter("jolt", _jolt / _root.size * 0.5)
	_body_paint.set_shader_parameter("show", show)
	_body_paint.set_shader_parameter("glitch", glitch)
	_body_paint.set_shader_parameter("shade", shade)
	_body_paint.set_shader_parameter("flash", flash)
	_body_paint.set_shader_parameter("smear", smear)
	_front.modulate.a = 1.0 - _k(t, LEAVE, 0.15)
	_front.queue_redraw()

## Neon catching: a few stutters, then steady.
func _flicker(t: float) -> float:
	var f := t - (HIT - 0.35)
	if f < 0.0:
		return 0.0
	if f > 0.45:
		return 1.0
	return 1.0 if int(f * 22.0) in [0, 1, 4, 6, 7, 9] else 0.15

# --- drawing ---

func _count(n: int) -> int:
	return n if Graphics.full_effects else n / 2

func _draw_front() -> void:
	var s := _front.size
	var post := _t - HIT
	_front.draw_set_transform(_jolt)
	match _style:
		0: _fx_forge(s, post)
		1: _fx_market(s, post)
		2: _fx_vault(s, post)
		3: _fx_clinic(s, post)
		4: _fx_sewer(s, post)
		5: _fx_transit(s, post)
		6: _fx_casino(s, post)
		7: _fx_station(s, post)
		8: _fx_dojo(s, post)
	_front.draw_set_transform(_origin + _jolt, _show.tilt)
	_draw_title(post)
	_draw_line(_t - LINE)
	_front.draw_set_transform(Vector2.ZERO)

func _ring(at: Vector2, r: float, flat: float, c: Color, w: float) -> void:
	var pts := PackedVector2Array()
	for i in 49:
		var a := i / 48.0 * TAU
		pts.append(at + Vector2(cos(a) * r, sin(a) * r * flat))
	_front.draw_polyline(pts, c, w, true)

## Bits thrown out from a point, falling under `g`.
func _burst(at: Vector2, age: float, n: int, power: float, g: float, c: Color, spread: float = PI, aim: float = -PI * 0.5, big: float = 5.0) -> void:
	if age < 0.0 or age > 1.2:
		return
	for i in _count(n):
		var a := aim + (_rnd(i, 1.0) - 0.5) * spread
		var v := Vector2.from_angle(a) * power * (0.4 + _rnd(i, 2.0) * 0.8)
		var life := 0.5 + _rnd(i, 3.0) * 0.7
		if age > life:
			continue
		var p := at + v * age + Vector2(0, g * age * age * 0.5)
		var tail := (v + Vector2(0, g * age)) * 0.04
		_front.draw_line(p, p - tail, Color(c.lerp(_second, _rnd(i, 4.0)), 1.0 - age / life), big * (0.5 + _rnd(i, 5.0)))

func _fx_forge(s: Vector2, post: float) -> void:
	for i in _count(50):
		var y := 1.0 - fposmod(_rnd(i) + _t * (0.15 + _rnd(i, 1.0) * 0.3), 1.0)
		var x := _rnd(i, 2.0) * s.x + sin(_t * 2.0 + i) * 20.0
		var r := 2.0 + _rnd(i, 3.0) * 4.0
		_front.draw_rect(Rect2(x, y * s.y, r, r), Color(_tint.lerp(_second, _rnd(i, 4.0)), y))
	if post < 0.0:
		var k := _k(_t, 0.0, HIT)
		_ring(_foot, 260.0 - k * 120.0, 0.22, Color(_tint, k), 4.0)
		return
	for i in 2:
		var k := _k(post, i * 0.1, 0.6)
		if k < 1.0:
			_ring(_foot, 100.0 + _out(k) * 700.0, 0.22, Color(_second, 1.0 - k), 14.0 * (1.0 - k) + 1.0)
	_burst(_foot, post, 50, 900.0, 1400.0, _tint, 2.6)

func _fx_market(s: Vector2, post: float) -> void:
	for i in _count(70):
		var y := fposmod(_rnd(i) + _t * (1.6 + _rnd(i, 1.0)), 1.0) * s.y
		var x := _rnd(i, 2.0) * (s.x + 200.0) - y * 0.2
		_front.draw_line(Vector2(x, y), Vector2(x - 6, y + 30), Color(_second.lerp(Color.WHITE, 0.5), 0.22), 1.5)
	# Coins tossed up as he arrives.
	if post > 0.0 and post < 1.4:
		for i in _count(22):
			var v := Vector2((_rnd(i) - 0.5) * 900.0, -500.0 - _rnd(i, 1.0) * 500.0)
			var p := _box.get_center() + v * post + Vector2(0, 700.0 * post * post)
			_coin(p, 11.0, _t * 12.0 + i)

func _coin(p: Vector2, r: float, turn: float) -> void:
	var w := maxf(absf(cos(turn)), 0.2)
	var pts := PackedVector2Array()
	for i in 12:
		var a := i / 12.0 * TAU
		pts.append(p + Vector2(cos(a) * r * w, sin(a) * r))
	_front.draw_colored_polygon(pts, Art.GOLD)
	pts.append(pts[0])
	_front.draw_polyline(pts, Color(0.5, 0.3, 0.05), 2.0)

func _fx_vault(s: Vector2, post: float) -> void:
	var busy := 1.0 - _k(_t, HIT, 0.4)
	var tick := int(_t * 20.0)
	if busy > 0.0:
		for i in _count(14):
			var y := _rnd(i + tick * 31) * s.y
			var x := _rnd(i + tick * 17, 1.0) * s.x
			_front.draw_rect(Rect2(x, y, 40.0 + _rnd(i, tick) * 300.0, 3.0 + _rnd(i, 7.0) * 14.0), Color(_tint if i % 3 else Art.PINK, 0.5 * busy))
	var k := _out(_k(_t, HIT - 0.2, 0.4))
	if k > 0.0:
		Art.brackets(_front, _box.grow(lerpf(160.0, 0.0, k)), 40.0, Color(_tint, k), 4.0)
	if post > 0.0:
		var status := "ACCESS DENIED" if int(_t * 3.0) % 2 == 0 or post > 1.0 else ""
		_text(Art.FONT_BOLD, status, Vector2(_box.end.x + 20.0, _box.position.y + 40.0), 20, _tint, 5)
		_text(Art.FONT_BOLD, "THREAT %03d%%" % int(minf(post * 120.0, 100.0)), Vector2(_box.position.x - 150.0, _box.position.y + 40.0), 20, _second, 5)

func _fx_clinic(s: Vector2, post: float) -> void:
	var scan := _k(_t, 0.1, HIT - 0.15)
	if scan > 0.0 and scan < 1.0:
		var y := _box.position.y + _box.size.y * scan
		for i in 8:
			_front.draw_rect(Rect2(_box.position.x - 40.0, y - i * 8.0 - 8.0, _box.size.x + 80.0, 8.0), Color(_tint, 0.3 * (1.0 - i / 8.0)))
		_front.draw_rect(Rect2(_box.position.x - 40.0, y - 2.0, _box.size.x + 80.0, 4.0), _second)
	# Heartbeat trace under the name.
	var base := _origin.y + _block.y + 60.0 + _lines.size() * _line_px * 1.3 + 50.0
	var x0 := _origin.x
	var w := s.x - x0 - 50.0
	var head := fposmod(_t * 0.7, 1.0)
	var pts := PackedVector2Array()
	for i in 121:
		var u := i / 120.0
		var ph := fposmod(u * 3.0, 1.0)
		var v := 0.0
		if post > -0.2:
			if ph > 0.40 and ph < 0.44: v = 0.2
			elif ph >= 0.44 and ph < 0.48: v = -1.0
			elif ph >= 0.48 and ph < 0.52: v = 0.6
			elif ph > 0.62 and ph < 0.72: v = -0.2 * sin((ph - 0.62) * 10.0 * PI)
		pts.append(Vector2(x0 + u * w, base + v * 50.0))
	for i in 120:
		var age := fposmod(head - i / 120.0, 1.0)
		_front.draw_line(pts[i], pts[i + 1], Color(_tint if post < 0.0 else Color("ff4a6a"), 1.0 - age), 3.0, true)
	# A jolt of current.
	if post > 0.0 and post < 0.35:
		var tick := int(_t * 30.0)
		for i in 6:
			var a := i * TAU / 6.0 + _rnd(i, tick)
			var p := _box.get_center() + Vector2.from_angle(a) * 80.0
			var bolt := PackedVector2Array([p])
			for j in 6:
				p += Vector2.from_angle(a + (_rnd(i * 7 + j, tick) - 0.5) * 1.6) * 45.0
				bolt.append(p)
			_front.draw_polyline(bolt, _second, 3.0)

func _fx_sewer(s: Vector2, _post: float) -> void:
	var at := Vector2(_foot.x + _box.size.x * 0.1, _foot.y)
	for i in 3:
		var k := fposmod(_t * 0.8 + i / 3.0, 1.0)
		_ring(at, 120.0 + k * 260.0, 0.16, Color(_tint, (1.0 - k) * 0.7), 3.0)
	for i in _count(18):
		var k := fposmod(_rnd(i) + _t * (0.3 + _rnd(i, 1.0) * 0.4), 1.0)
		var p := Vector2(_rnd(i, 2.0) * s.x + sin(_t * 3.0 + i) * 10.0, s.y * (1.0 - k * 0.9))
		_front.draw_arc(p, 3.0 + _rnd(i, 3.0) * 8.0, 0, TAU, 12, Color(_tint, 0.5 * (1.0 - k)), 2.0)
	var age := _t - 0.4
	if age > 0.0 and age < 1.3:
		for i in _count(46):
			var v := Vector2((_rnd(i) - 0.5) * 800.0, -500.0 - _rnd(i, 1.0) * 800.0)
			var p := at + Vector2((_rnd(i, 2.0) - 0.5) * 200.0, 0) + v * age + Vector2(0, 1100.0 * age * age)
			if p.y < at.y + 20.0:
				_front.draw_circle(p, 4.0 + _rnd(i, 3.0) * 9.0, Color(_tint.lerp(Color("3a8a80"), _rnd(i, 4.0)), 0.9))

func _fx_transit(s: Vector2, post: float) -> void:
	var rush := 1.0 - _k(_t, HIT - 0.1, 0.6)
	if rush > 0.0:
		for i in _count(24):
			var y := _rnd(i) * s.y
			var x := s.x - fposmod(_rnd(i, 1.0) * 2000.0 + _t * 3500.0, s.x + 600.0)
			_front.draw_line(Vector2(x, y), Vector2(x + 150.0 + _rnd(i, 2.0) * 300.0, y), Color(1, 1, 1, 0.35 * rush), 2.0 + _rnd(i, 3.0) * 3.0)
	# Brake sparks.
	for i in 4:
		_burst(_foot + Vector2(-120.0 + i * 60.0, 0), post + 0.25 - i * 0.08, 16, 800.0, 900.0, _tint, 0.9, -0.35, 4.0)
	# Arrows marching toward the boss.
	if post > 0.0:
		for i in 5:
			var on := fposmod(_t * 6.0 - i, 5.0) < 2.0
			Art.chevron(_front, Vector2(_origin.x + 20.0 + i * 34.0, _origin.y - 40.0), 16.0, Color(_second, 1.0 if on else 0.25), 7.0)

func _fx_casino(s: Vector2, post: float) -> void:
	if post < 0.0:
		return
	var colours: Array[Color] = [Color("e02040"), Color("2050d0"), Color("20a060"), Color("f0f0f0")]
	for i in _count(30):
		var age := post - _rnd(i) * 2.2
		if age < 0.0:
			continue
		var p := Vector2(_rnd(i, 1.0) * s.x, -30.0 + age * (350.0 + _rnd(i, 2.0) * 300.0))
		if p.y > s.y + 30.0:
			continue
		if i % 2 == 0:
			_coin(p, 12.0, _t * 8.0 + i)
		else:
			_front.draw_circle(p, 15.0, colours[i % 4])
			for j in 6:
				var a := j * TAU / 6.0 + _t * 4.0 + i
				_front.draw_arc(p, 12.0, a, a + 0.45, 4, Color.WHITE if i % 4 != 3 else Color.BLACK, 5.0)
			_front.draw_arc(p, 7.0, 0, TAU, 12, Color(1, 1, 1, 0.7), 2.0)
	var k := _k(post, 0.0, 0.5)
	if k < 1.0:
		_ring(_box.get_center(), 150.0 + _out(k) * 600.0, 1.0, Color(_second, 1.0 - k), 10.0 * (1.0 - k) + 1.0)

func _fx_station(_s: Vector2, post: float) -> void:
	var c := _box.get_center()
	var k := _out(_k(_t, 0.25, HIT - 0.25))
	if k <= 0.0:
		return
	var r := lerpf(600.0, _box.size.y * 0.55, k)
	var col := _second if post < 0.0 else _tint
	var turn := (1.0 - k) * 3.0 + _t * 0.4
	for i in 4:
		var a := turn + i * PI * 0.5
		_front.draw_arc(c, r, a + 0.2, a + 1.37, 16, Color(col, 0.8 * k), 4.0, true)
		var d := Vector2.from_angle(a)
		_front.draw_line(c + d * (r - 24.0), c + d * (r + 24.0), col, 4.0)
	if post > 0.0:
		var e := _k(post, 0.0, 0.5)
		if e < 1.0:
			_ring(c, r + e * 300.0, 1.0, Color(_tint, 1.0 - e), 6.0)
		if post > 1.0 or int(_t * 8.0) % 2 == 0:
			_text(Art.FONT_BOLD, "TARGET LOCKED", Vector2(_origin.x, _origin.y - 24.0), 22, _tint, 5)

func _fx_dojo(s: Vector2, post: float) -> void:
	for i in _count(36):
		var k := fposmod(_rnd(i) + _t * (0.12 + _rnd(i, 1.0) * 0.15), 1.0)
		var p := Vector2(fposmod(_rnd(i, 2.0) + k * 0.4, 1.0) * s.x, k * s.y + sin(_t * 3.0 + i) * 12.0)
		var d := Vector2.from_angle(_t * 3.0 + i) * (6.0 + _rnd(i, 3.0) * 6.0)
		var n := d.orthogonal() * (0.3 + 0.3 * absf(sin(_t * 4.0 + i)))
		_front.draw_colored_polygon(PackedVector2Array([p + d, p + n, p - d, p - n]), Color(1.0, 0.6, 0.7, 0.85))
	var age := post + 0.08
	if age > 0.0 and age < 0.5:
		var c := _box.get_center()
		var d := Vector2(1.0, -0.55).normalized()
		var n := d.orthogonal()
		var reach := _out(_k(age, 0.0, 0.1))
		var w := 26.0 * (1.0 - _k(age, 0.05, 0.45))
		var a := c - d * 900.0
		var b := a + d * 2200.0 * reach
		var m := (a + b) * 0.5
		if w > 0.5:
			_front.draw_colored_polygon(PackedVector2Array([a, m + n * w * 1.8, b, m - n * w * 1.8]), Color(_tint, 0.5))
			_front.draw_colored_polygon(PackedVector2Array([a, m + n * w, b, m - n * w]), Color.WHITE)

func _text(font: Font, text: String, at: Vector2, px: int, c: Color, rim: int = 8) -> void:
	if text == "" or c.a <= 0.0:
		return
	_front.draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, rim, Color(Art.INK, c.a))
	_front.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, c)

## One letter of the name, scaled and turned about its middle.
func _glyph(ch: String, at: Vector2, w: float, c: Color, shadow: Color, scale_by := Vector2.ONE, turn := 0.0) -> void:
	if c.a <= 0.01:
		return
	var mid := Vector2(w * 0.5, -_px * 0.35)
	var base := Transform2D(_show.tilt, _origin + _jolt)
	var local := Transform2D(turn, scale_by, 0.0, at + mid)
	_front.draw_set_transform_matrix(base * local)
	var o := -mid
	var rim := maxi(_px / 7, 8)
	if shadow.a > 0.0:
		_front.draw_string_outline(_font, o + Vector2(6, 7), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, _px, rim, Color(shadow, shadow.a * c.a))
	_front.draw_string_outline(_font, o, ch, HORIZONTAL_ALIGNMENT_LEFT, -1, _px, rim, Color(Art.INK, c.a))
	_front.draw_string(_font, o, ch, HORIZONTAL_ALIGNMENT_LEFT, -1, _px, c)
	_front.draw_set_transform_matrix(base)

func _draw_title(post: float) -> void:
	var n := _glyphs.size()
	var pale := Art.PALE
	var deep := _tint.darkened(0.25)
	# The rule between name and line.
	var rule := _out(_k(post, 0.15, 0.4))
	if rule > 0.0:
		var y := _block.y + 12.0
		var w := _block.x * rule
		var x: float = (_block.x - w) * float(_show.align)
		match _style:
			2, 3, 7:
				_front.draw_rect(Rect2(x, y, w, 4.0), _tint)
				for i in int(w / 24.0):
					_front.draw_rect(Rect2(x + i * 24.0, y + 8.0, 12.0, 3.0), Color(_tint, 0.5))
			5:
				for i in int(w / 30.0):
					Art.slab(_front, Rect2(x + i * 30.0, y - 2.0, 24.0, 12.0), _second, 0.0, 8.0)
			6:
				for i in int(w / 26.0):
					_front.draw_circle(Vector2(x + 13.0 + i * 26.0, y + 2.0), 5.0, _second if (i + int(_t * 10.0)) % 3 else Color.WHITE)
			_:
				Art.slab(_front, Rect2(x, y, w, 7.0), _tint, 2.0)
	for i in n:
		var ch: String = _glyphs[i][0]
		var at: Vector2 = _glyphs[i][1]
		var w: float = _glyphs[i][2]
		var u := float(i) / maxf(n - 1, 1.0)
		match _style:
			0:
				# Each letter drops and cools from white heat.
				var k := _k(post, u * 0.3 - 0.05, 0.16)
				if k > 0.0:
					var heat := 1.0 - _k(post, u * 0.3 + 0.1, 0.8)
					_glyph(ch, at - Vector2(0, (1.0 - k * k) * 220.0), w, Color(_second.lerp(Color.WHITE, heat * 0.8).lerp(_tint, (1.0 - heat) * 0.35), k), Color("8a1c04"))
			1:
				# Neon tubes catching one by one.
				var f := _flicker(_t - _rnd(i, 9.0) * 0.25 + 0.3)
				if _rnd(i, floorf(_t * 8.0)) > 0.99:
					f = 0.3
				if post > -0.1:
					var glow := _tint
					if f > 0.5:
						_front.draw_string_outline(_font, at, ch, HORIZONTAL_ALIGNMENT_LEFT, -1, _px, _px / 3, Color(glow, 0.3))
					_glyph(ch, at, w, Color(glow.darkened(0.7).lerp(Color("ffd0ec"), f), maxf(f, 0.5)), Color(glow, f))
			2:
				# Decrypted left to right.
				var k := post - u * 0.45
				if post > -0.1:
					if k < 0.12:
						var g := GLYPHS[int(_rnd(i, floorf(_t * 24.0)) * GLYPHS.length()) % GLYPHS.length()]
						_glyph(g, at, w, Color(_tint, 0.8), Color(0, 0, 0, 0))
					else:
						var slip := (_rnd(i, floorf(_t * 20.0)) - 0.5) * 30.0 if (_t > 1.9 and _t < 2.04) or (_t > 2.9 and _t < 3.04) else 0.0
						_front.draw_string(_font, at + Vector2(slip - 4.0, 0), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, _px, Color(Art.PINK, 0.7))
						_glyph(ch, at + Vector2(slip, 0), w, pale, deep)
			3:
				# Typed out behind a cursor.
				var k := post - u * 0.4
				if k > 0.0:
					_glyph(ch, at, w, pale.lerp(_tint, 1.0 - _k(k, 0.0, 0.3)), deep)
					if k < 0.4 / n + 0.02 or (i == n - 1 and int(_t * 3.0) % 2 == 0):
						_front.draw_rect(Rect2(at + Vector2(w + 8.0, -_px * 0.72), Vector2(_px * 0.12, _px * 0.72)), _tint)
			4:
				# Bobbing up out of the water.
				var k := _k(post, u * 0.3, 0.35)
				if k > 0.0:
					var bob := sin(_t * 4.0 - i * 0.6) * 6.0
					_glyph(ch, at + Vector2(0, (1.0 - _over(k)) * 90.0 + bob), w, Color(pale.lerp(_second, 0.5), minf(k * 2.0, 1.0)), Color("3a6a10"), Vector2.ONE, sin(_t * 3.0 - i) * 0.05)
			5:
				# Arrives at speed from the left.
				var k := _out(_k(post, (1.0 - u) * 0.12 - 0.1, 0.3))
				if k > 0.0:
					var off := Vector2(-(1.0 - k) * 900.0, 0)
					if k < 0.95:
						for j in 3:
							_front.draw_string(_font, at + off - Vector2((j + 1) * 40.0 * (1.0 - k), 0), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, _px, Color(_tint, 0.3 - j * 0.08))
					_glyph(ch, at + off, w, pale, deep)
			6:
				# Slot reels stopping one after another.
				var k := post - u * 0.6
				if post > 0.0:
					if k < 0.1:
						var spin := _t * 18.0 + i * 0.37
						var g := REEL[int(spin) % REEL.length()]
						_glyph(g, at + Vector2(0, (fposmod(spin, 1.0) - 0.5) * 30.0), w, Color(_second, 0.85), deep, Vector2(1.0, 1.15))
					else:
						var land := _k(k, 0.1, 0.2)
						_glyph(ch, at + Vector2(0, sin(land * PI) * 10.0), w, _second.lerp(Color.WHITE, 1.0 - land), Color("a01060"))
			7:
				# Scattered letters lock into place.
				var k := _out(_k(post, -0.1 + u * 0.1, 0.35))
				if k > 0.0:
					var from := Vector2((u - 0.5) * 500.0, (_rnd(i, 3.0) - 0.5) * 200.0)
					_glyph(ch, at + from * (1.0 - k), w, Color(pale.lerp(_tint, 1.0 - _k(post, 0.3, 0.4)), k), deep, Vector2.ONE * (1.0 + (1.0 - k)))
			8:
				# Sliced in along the stroke.
				var k := _out(_k(post, 0.05 + u * 0.15, 0.25))
				if k > 0.0:
					var side := 1.0 if i % 2 else -1.0
					_glyph(ch, at + Vector2(1.0, -0.55) * side * (1.0 - k) * 160.0, w, Color(pale, k), deep)
	if _style == 7 and post > 0.1:
		var k := _out(_k(post, 0.1, 0.3))
		Art.brackets(_front, Rect2(Vector2.ZERO, _block).grow(lerpf(80.0, 14.0, k)), 22.0, Color(_tint, k), 3.0)

func _draw_line(age: float) -> void:
	if age < 0.0:
		return
	var align: float = _show.align
	var typed := _style == 2 or _style == 3
	var left := int(age * 70.0)
	for i in _lines.size():
		var row := _lines[i]
		var w := _line_w(row)
		var at := Vector2((_block.x - w) * align, _block.y + 34.0 + _line_px * (1.0 + i * 1.3))
		var k := _out(_k(age, i * 0.1, 0.35))
		var c := Color(Art.PALE.lerp(_second, 0.25), k)
		match _style:
			0: at.y += (1.0 - k) * 20.0
			1: c.a = k if age > 0.3 or int(age * 25.0) % 2 == 0 else 0.2
			4: at.y += (1.0 - k) * 30.0 + sin(_t * 3.0 + i) * 2.0
			5: at.x -= (1.0 - k) * 300.0
			6: at.y -= (1.0 - k) * 16.0
			8: at.x += (1.0 - k) * 120.0
		if typed:
			row = row.substr(0, maxi(left, 0))
			left -= _lines[i].length()
			c.a = 1.0
		_text(Art.FONT_BOLD, row, at, _line_px, c, 8)
