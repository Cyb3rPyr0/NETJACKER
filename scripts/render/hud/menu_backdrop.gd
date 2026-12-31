extends Control
## Behind the main menu: the inside of a network jack, with the robot seated in the socket.

const Art := preload("res://scripts/render/hud/hud_art.gd")
const Graphics := preload("res://scripts/autoload/graphics.gd")
const Body := preload("res://scripts/render/test_player_body.gd")
const Toon := preload("res://scripts/render/test_toon.gd")
## Where the robot stands, as a share of the screen.
const SPOT := Vector2(0.73, 0.86)
const VIEW := Vector2(520, 620)
## With a run to show beside it, the robot steps left and shrinks a little.
const ASIDE := Vector2(0.62, 0.88)
const ASIDE_SIZE := 0.84
const Records := preload("res://scripts/autoload/run_records.gd")
const Parts := preload("res://scripts/render/robot/robot_parts.gd")
## Same pink as the NETJACKER logo type.
const LOGO_PINK := Color(239.0 / 255.0, 0.0, 145.0 / 255.0)
const STEEL := Color(0.16, 0.04, 0.12)
const WELL := Color(0.07, 0.015, 0.05)
const COPPER := Color(0.78, 0.48, 0.22)
const AMBER := Color(0.95, 0.74, 0.34)
const MINT := Color(0.42, 0.90, 0.74)
const RIM := Color(0.42, 0.10, 0.28)

## Dims the scene while a sub page is open.
var dim := false:
	set(v):
		dim = v
		if _front != null:
			_front.queue_redraw()

var _city := Control.new()
var _live := Control.new()
var _front := Control.new()
var _view: SubViewport
var _body: Node3D
var _hero: TextureRect
var _glow: GradientTexture2D
var _time := 0.0
var _aim_in := 2.5
var spot_at := SPOT
var _scale := 1.0
var _camera := Camera3D.new()
var _worn := ""
var _drop := 0.905

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 1))
	ramp.set_color(1, Color(1, 1, 1, 0))
	_glow = GradientTexture2D.new()
	_glow.gradient = ramp
	_glow.fill = GradientTexture2D.FILL_RADIAL
	_glow.fill_from = Vector2(0.5, 0.5)
	_glow.fill_to = Vector2(1.0, 0.5)
	for pair in [[_city, _draw_bay], [_live, _draw_live], [_front, _draw_front]]:
		var layer: Control = pair[0]
		layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.draw.connect(pair[1])
		add_child(layer)
	resized.connect(_place)
	set_process(false)

func wake(on: bool) -> void:
	if on and _view == null:
		_build_hero()
	if _view != null:
		_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
	set_process(on)

func _build_hero() -> void:
	_view = SubViewport.new()
	_view.size = Vector2i(VIEW)
	_view.own_world_3d = true
	_view.transparent_bg = true
	Graphics.follow(_view, Graphics.VIEW_GROUP)
	add_child(_view)
	var camera := _camera
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 2.7
	camera.position = Vector3(0, 1.6, 8)
	camera.rotation.x = -0.06
	_view.add_child(camera)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.7, -0.5, 0)
	_view.add_child(sun)
	_body = Body.new()
	_view.add_child(_body)
	_body.set_tint(Color(1.15, 1.15, 1.2))
	_body.face(Vector2(-0.6, 1.0))
	_body.set("_yaw", _body.get("_target_yaw"))
	_body.equip("pistol")
	Toon.unlit(_body)
	for i in 20:
		_body.animate(0.05, Vector2.ZERO, false)
	_hero = Art.icon(_view.get_texture(), 0)
	add_child(_hero)
	move_child(_hero, _front.get_index())
	_place()

## Dresses the robot in a finished run's build, or the plain one for an empty record.
func dress(record: Dictionary) -> void:
	var aside := not record.is_empty()
	spot_at = ASIDE if aside else SPOT
	_scale = ASIDE_SIZE if aside else 1.0
	var gun := Records.weapon_id(record)
	var worn := Parts.worn(Records.items(record, "chips"))
	var key := gun + str(worn) + str(Parts.Paint.stamp)
	if _body != null and key != _worn:
		_worn = key
		for slot in Parts.SLOTS:
			_body.fit_part(slot, str(worn.get(slot, "")))
		_body.equip(gun)
		_body.repaint()
		Toon.unlit(_body)
		_camera.size = 2.7
		_camera.transform = Transform3D(Basis(Vector3.RIGHT, -0.06), Vector3(0, 1.6, 8))
		_drop = 0.905
		if _body.get("spider") != null:
			# Look down a little so all six legs show.
			var tilt := Basis(Vector3.RIGHT, -0.35)
			_camera.size = 4.4
			_camera.transform = Transform3D(tilt, Vector3(0, 0.95, 0) + tilt * Vector3(0, 0, 10))
			_drop = 0.5 + 0.95 * cos(0.35) / 4.4
			_body.get("spider").reset()
		elif _body.get("cabinet") != null:
			_camera.size = 3.5
			_camera.position.y = 1.9
			_drop = 0.5 + (1.9 - 0.5) / 3.5
		for i in 20:
			_body.animate(0.05, Vector2.ZERO, false)
	_place()

func _place() -> void:
	if _hero != null:
		var k := size.y / 720.0 * _scale
		_hero.size = VIEW * k
		# The feet sit about 90% down the view.
		_hero.position = size * spot_at - Vector2(_hero.size.x * 0.5, _hero.size.y * _drop)
	_city.queue_redraw()
	_front.queue_redraw()

func _process(delta: float) -> void:
	_time += delta
	_body.animate(delta, Vector2.ZERO, false)
	_aim_in -= delta
	if _aim_in <= 0.0:
		_aim_in = randf_range(5.0, 8.0)
		_body.aim_weapon(Vector2(-1.0, 0.45))
	_live.queue_redraw()

func _halo(on: Control, at: Vector2, r: Vector2, color: Color) -> void:
	on.draw_texture_rect(_glow, Rect2(at - r, r * 2.0), false, color)

func _socket() -> Vector2:
	return size * spot_at + Vector2(0, -size.y * 0.18 * _scale)

func _draw_bay() -> void:
	var w := size.x
	var h := size.y
	_city.draw_rect(Rect2(Vector2.ZERO, size), WELL)
	_draw_walls()
	_draw_looms()
	var hub := _socket()
	var k := h / 720.0 * _scale
	# Recessed well the robot stands in.
	_city.draw_circle(hub + Vector2(0, 86 * k), 210 * k, Color(0.05, 0.01, 0.035))
	_city.draw_arc(hub + Vector2(0, 86 * k), 210 * k, 0, TAU, 72, Color(LOGO_PINK, 0.7), 10.0, true)
	_city.draw_arc(hub + Vector2(0, 86 * k), 188 * k, 0, TAU, 72, Color(COPPER, 0.55), 4.0, true)
	# Floor grating under the collar.
	var floor_y := h * 0.78
	_city.draw_rect(Rect2(0, floor_y, w, h - floor_y), Color(0.08, 0.02, 0.055))
	for i in 18:
		var y := floor_y + i * 10.0
		_city.draw_line(Vector2(0, y), Vector2(w, y), Color(LOGO_PINK, 0.18), 1.0)
	for x in range(0, int(w), 28):
		_city.draw_line(Vector2(x, floor_y), Vector2(x, h), Color(0.04, 0.01, 0.03, 0.55), 2.0)
	_halo(_city, hub, Vector2(280, 240) * k, Color(LOGO_PINK, 0.16))

func _draw_walls() -> void:
	var w := size.x
	var h := size.y
	var cols := 8
	var rows := 6
	var pw := w / float(cols)
	var ph := h / float(rows)
	for row in rows:
		for col in cols:
			var plate := Rect2(col * pw + 3.0, row * ph + 3.0, pw - 6.0, ph - 6.0)
			var lift := 0.04 if (row + col) % 2 == 0 else 0.0
			_city.draw_rect(plate, STEEL.lerp(LOGO_PINK, 0.10 + lift))
			_city.draw_rect(plate, Color(LOGO_PINK, 0.28), false, 1.5)
			_city.draw_rect(plate.grow(-5.0), Color(WELL, 0.35), false, 1.0)
			for corner: Vector2 in [plate.position + Vector2(7, 7), Vector2(plate.end.x - 7, plate.position.y + 7), Vector2(plate.position.x + 7, plate.end.y - 7), plate.end - Vector2(7, 7)]:
				_city.draw_circle(corner, 2.2, Color(LOGO_PINK, 0.7))
			# Alternate plates carry a vent, a conduit stub, or a status lamp.
			var kind := (row * 3 + col) % 4
			if kind == 0:
				for i in 5:
					var vy := plate.position.y + 16.0 + i * 7.0
					_city.draw_line(Vector2(plate.position.x + 16, vy), Vector2(plate.end.x - 16, vy), Color(LOGO_PINK, 0.22), 2.0)
			elif kind == 1:
				_city.draw_rect(Rect2(plate.position.x + 14, plate.position.y + plate.size.y * 0.42, plate.size.x - 28, 8), Color(0.05, 0.01, 0.04))
				_city.draw_rect(Rect2(plate.position.x + 14, plate.position.y + plate.size.y * 0.42, plate.size.x - 28, 2), Color(LOGO_PINK, 0.55))
			elif kind == 2:
				_city.draw_circle(plate.get_center(), 7.0, Color(0.04, 0.01, 0.03))
				_city.draw_arc(plate.get_center(), 7.0, 0, TAU, 16, Color(LOGO_PINK, 0.65), 1.5, true)
				_city.draw_circle(plate.get_center(), 2.4, Color(LOGO_PINK, 0.9))
	# Horizontal cable trays across the housing.
	for y in [h * 0.18, h * 0.46, h * 0.72]:
		_city.draw_rect(Rect2(0, y, w, 7), Color(0.06, 0.015, 0.045))
		_city.draw_rect(Rect2(0, y + 2, w, 2), Color(LOGO_PINK, 0.45))

func _draw_looms() -> void:
	var w := size.x
	var h := size.y
	# Cable trunks bolted to the housing, left and right of the jack.
	for side in [0, 1]:
		var x := 18.0 if side == 0 else w - 34.0
		_city.draw_rect(Rect2(x, 0, 16, h), Color(0.05, 0.01, 0.035))
		_city.draw_rect(Rect2(x + 4, 0, 3, h), Color(COPPER, 0.4))
		_city.draw_rect(Rect2(x + 9, 0, 3, h), Color(LOGO_PINK, 0.45))
		for y in range(36, int(h), 70):
			_city.draw_rect(Rect2(x - 4, y, 24, 8), Color(0.18, 0.04, 0.12))
			_city.draw_circle(Vector2(x + 8, y + 4), 2.2, Color(LOGO_PINK, 0.9))

func _draw_live() -> void:
	var h := size.y
	var t := _time
	var hub := _socket()
	var k := h / 720.0 * _scale
	var seat := hub + Vector2(0, 86 * k)
	# Collar ticks turning around the socket.
	for i in 24:
		var a := i * TAU / 24.0 + t * 0.18
		var inner := 196 * k
		var outer := 214 * k if i % 3 == 0 else 206 * k
		var dir := Vector2(cos(a), sin(a))
		_live.draw_line(seat + dir * inner, seat + dir * outer, Color(AMBER if i % 3 == 0 else RIM, 0.85), 2.0)
	# Eight contacts. One lights in turn, like a handshake.
	var lit := int(t * 2.4) % 8
	for i in 8:
		var a := -PI * 0.5 + i * TAU / 8.0
		var at := seat + Vector2(cos(a), sin(a)) * 168 * k
		var on := i == lit
		_live.draw_rect(Rect2(at - Vector2(7, 4) * k, Vector2(14, 8) * k), Color(MINT if on else COPPER, 0.95 if on else 0.45))
	# Contact ring under the robot's feet.
	_live.draw_set_transform(size * spot_at, 0.0, Vector2(1.0, 0.28) * k)
	_live.draw_circle(Vector2.ZERO, 118, Color(0.04, 0.05, 0.055))
	_live.draw_arc(Vector2.ZERO, 118, 0, TAU, 48, Color(COPPER, 0.9), 6.0, true)
	_live.draw_arc(Vector2.ZERO, 96, 0, TAU, 48, Color(MINT, 0.35 + sin(t * 2.2) * 0.12), 3.0, true)
	var pulse := fmod(t * 0.55, 1.0)
	_live.draw_arc(Vector2.ZERO, 118 + pulse * 70, 0, TAU, 48, Color(MINT, (1.0 - pulse) * 0.55), 4.0, true)
	_live.draw_set_transform(Vector2.ZERO)
	# Cable leaving the bottom of the jack.
	var root := seat + Vector2(0, 198 * k)
	var sway := sin(t * 0.7) * 10.0
	var braid := PackedVector2Array([
		root,
		root + Vector2(18 + sway, 40),
		root + Vector2(-8 + sway, 90),
		root + Vector2(22, 150),
		Vector2(root.x + 10, h + 8),
	])
	_live.draw_polyline(braid, Color(0.10, 0.11, 0.12), 18.0, true)
	_live.draw_polyline(braid, Color(COPPER, 0.9), 4.0, true)
	# Machine-vision scan across the housing.
	var scan := fmod(t * 0.22, 1.0) * h
	_live.draw_rect(Rect2(0, scan, size.x, 2), Color(LOGO_PINK, 0.22))
	_live.draw_rect(Rect2(0, scan + 2, size.x, 18), Color(LOGO_PINK, 0.05))
	# A few contact sparks rising off the collar.
	for i in 10:
		var life := fmod(t * 0.35 + i * 0.17, 1.0)
		var x := sin(i * 9.7) * 150.0 * k
		_live.draw_rect(Rect2(seat + Vector2(x, -life * 220 * k), Vector2(2, 2)), Color(AMBER, sin(life * PI) * 0.7))

func _draw_front() -> void:
	var w := size.x
	var h := size.y
	# Shade behind the menu so the words stay clear.
	var dark := Color(Art.SHADE, 0.88)
	_front.draw_rect(Rect2(0, 0, w * 0.3, h), dark)
	Art.fade(_front, Vector2(w * 0.3, 0), Vector2(w * 0.25, h), dark)
	if spot_at == ASIDE:
		var edge := w - 330.0
		_front.draw_rect(Rect2(edge, 0, 330, h), Color(dark, 0.8))
		Art.fade(_front, Vector2(edge, 0), Vector2(-140, h), Color(dark, 0.8))
	Art.brackets(_front, Rect2(Vector2.ZERO, size).grow(-22), 34, Color(Art.CYAN, 0.6), 3.0)
	Art.slashes(_front, Vector2(w - 150, 40), 16, 6, Art.PINK)
	Art.slashes(_front, Vector2(48, h - 56), 16, 6, Art.CYAN)
	Art.fade(_front, Vector2(150, h - 49), Vector2(260, 2), Color(Art.CYAN, 0.6))
	if dim:
		_front.draw_rect(Rect2(Vector2.ZERO, size), Color(Art.SHADE, 0.86))
