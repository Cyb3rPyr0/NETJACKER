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
const STEEL := Color(0.07, 0.11, 0.20)
const WELL := Color(0.03, 0.05, 0.10)
const COPPER := Color(0.78, 0.48, 0.22)
const AMBER := Color(0.95, 0.74, 0.34)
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
	var hub := _socket()
	var k := h / 720.0 * _scale
	var seat := hub + Vector2(0, 86 * k)
	_city.draw_rect(Rect2(Vector2.ZERO, size), Color(0.015, 0.025, 0.06))
	_draw_walls(seat, k)
	_draw_looms()
	_draw_floor(seat, k)
	_halo(_city, size * spot_at, Vector2(180, 70) * k, Color(LOGO_PINK, 0.18))

func _draw_walls(seat: Vector2, k: float) -> void:
	var w := size.x
	var h := size.y
	# Deep blue vault, darker at the edges so the jack stays the bright point.
	_city.draw_rect(Rect2(0, 0, w, h * 0.78), Color(0.025, 0.045, 0.10))
	_halo(_city, seat, Vector2(w * 0.42, h * 0.55), Color(0.06, 0.10, 0.22, 0.9))
	# One plate per cell. Gaps between plates are the only seams, so no line is drawn twice.
	var cols := 8
	var rows := 4
	var left := 36.0
	var top := 42.0
	var gap := 10.0
	var cell_w := (w - left * 2.0) / float(cols)
	var cell_h := (h * 0.68 - top) / float(rows)
	for col in cols:
		for row in rows:
			var plate := Rect2(left + col * cell_w + gap * 0.5, top + row * cell_h + gap * 0.5, cell_w - gap, cell_h - gap)
			_draw_wall_plate(plate, (col + row) % 2 == 0)
	# Ceiling beam. The hanging lights are gone.
	_city.draw_rect(Rect2(0, 0, w, 28), Color(0.02, 0.035, 0.08))
	_city.draw_rect(Rect2(0, 26, w, 3), Color(LOGO_PINK, 0.4))
	for i in 16:
		var x := 40.0 + i * (w - 80.0) / 15.0
		_city.draw_circle(Vector2(x, 14), 1.6, Color(0.10, 0.16, 0.28))

## A wall plate with an inset frame, corner bolts, and either vents or a slit lamp.
func _draw_wall_plate(plate: Rect2, vented: bool) -> void:
	_city.draw_rect(plate, Color(0.04, 0.07, 0.14))
	_city.draw_rect(plate, Color(0.13, 0.19, 0.32), false, 1.5)
	var inner := plate.grow(-8)
	_city.draw_rect(inner, Color(0.03, 0.055, 0.12))
	_city.draw_rect(inner, Color(0.09, 0.14, 0.26), false, 1.0)
	for corner in [Vector2(6, 6), Vector2(plate.size.x - 6, 6), Vector2(6, plate.size.y - 6), Vector2(plate.size.x - 6, plate.size.y - 6)]:
		_city.draw_circle(plate.position + corner, 1.8, Color(0.16, 0.22, 0.34))
		_city.draw_circle(plate.position + corner, 0.8, Color(LOGO_PINK, 0.75))
	if vented:
		for i in 3:
			var slot := Rect2(inner.position.x + 10, inner.position.y + 12 + i * 14, inner.size.x - 20, 5)
			_city.draw_rect(slot, Color(0.015, 0.03, 0.07))
			_city.draw_rect(Rect2(slot.position.x, slot.position.y + 1.5, slot.size.x, 1.5), Color(LOGO_PINK, 0.55))
	else:
		var seam_y := inner.position.y + inner.size.y * 0.5
		_city.draw_line(Vector2(inner.position.x + 8, seam_y), Vector2(inner.end.x - 8, seam_y), Color(0.08, 0.13, 0.24), 1.0)

func _draw_floor(seat: Vector2, k: float) -> void:
	var w := size.x
	var h := size.y
	var horizon := h * 0.70
	# Dark blue deck falling away from the jack.
	_city.draw_polygon(
		PackedVector2Array([Vector2(0, horizon), Vector2(w, horizon), Vector2(w, h), Vector2(0, h)]),
		PackedColorArray([Color(0.03, 0.055, 0.12), Color(0.03, 0.055, 0.12), Color(0.012, 0.022, 0.05), Color(0.012, 0.022, 0.05)]))
	_city.draw_rect(Rect2(0, horizon - 2, w, 3), Color(LOGO_PINK, 0.55))
	# Floor plates use the same inset frame as the walls. Seams are the gaps, drawn once by the plate edges.
	for row in 6:
		var t0 := float(row) / 6.0
		var t1 := float(row + 1) / 6.0
		var y0 := horizon + (h - horizon) * t0 * t0
		var y1 := horizon + (h - horizon) * t1 * t1
		var spread0 := 18.0 + t0 * 74.0
		var spread1 := 18.0 + t1 * 74.0
		var gap0 := 3.0 + t0 * 5.0
		var gap1 := 3.0 + t1 * 5.0
		for col in range(-8, 8):
			var shade := Color(0.04, 0.07, 0.14) if (col + row) % 2 == 0 else Color(0.03, 0.055, 0.12)
			var tile := PackedVector2Array([
				Vector2(seat.x + col * spread0 + gap0, y0 + 2.0),
				Vector2(seat.x + (col + 1) * spread0 - gap0, y0 + 2.0),
				Vector2(seat.x + (col + 1) * spread1 - gap1, y1 - 2.0),
				Vector2(seat.x + col * spread1 + gap1, y1 - 2.0),
			])
			if tile[1].x - tile[0].x < 8.0 or tile[2].y - tile[0].y < 6.0:
				continue
			_city.draw_colored_polygon(tile, shade)
			_city.draw_polyline(PackedVector2Array([tile[0], tile[1], tile[2], tile[3], tile[0]]), Color(0.12, 0.18, 0.32), 1.0, true)
			if row >= 2:
				var inset := PackedVector2Array([
					tile[0].lerp(tile[1], 0.16).lerp(tile[3].lerp(tile[2], 0.16), 0.18),
					tile[1].lerp(tile[0], 0.16).lerp(tile[2].lerp(tile[3], 0.16), 0.18),
					tile[2].lerp(tile[3], 0.16).lerp(tile[1].lerp(tile[0], 0.16), 0.18),
					tile[3].lerp(tile[2], 0.16).lerp(tile[0].lerp(tile[1], 0.16), 0.18),
				])
				_city.draw_polyline(PackedVector2Array([inset[0], inset[1], inset[2], inset[3], inset[0]]), Color(0.09, 0.14, 0.26), 1.0, true)
				if row >= 4:
					_city.draw_circle(inset[0], 1.3, Color(LOGO_PINK, 0.65))
					_city.draw_circle(inset[1], 1.3, Color(LOGO_PINK, 0.65))
	# Lit channels either side of the pad.
	_city.draw_line(Vector2(seat.x - 150 * k, horizon + 8), Vector2(seat.x - 280 * k, h), Color(LOGO_PINK, 0.45), 2.0)
	_city.draw_line(Vector2(seat.x + 150 * k, horizon + 8), Vector2(seat.x + 280 * k, h), Color(LOGO_PINK, 0.45), 2.0)
	# Raised pad the robot stands on.
	_city.draw_set_transform(size * spot_at, 0.0, Vector2(1.0, 0.32))
	_city.draw_circle(Vector2(0, 8), 168 * k, Color(0.02, 0.04, 0.09))
	_city.draw_arc(Vector2.ZERO, 156 * k, 0, TAU, 56, Color(0.10, 0.16, 0.28), 10.0, true)
	_city.draw_arc(Vector2.ZERO, 146 * k, 0, TAU, 56, Color(LOGO_PINK, 0.75), 3.0, true)
	_city.draw_set_transform(Vector2.ZERO)

func _draw_looms() -> void:
	var w := size.x
	var h := size.y
	# Cable trunks bolted to the housing, left and right of the jack.
	for side in [0, 1]:
		var x := 14.0 if side == 0 else w - 28.0
		_city.draw_rect(Rect2(x, 28, 14, h * 0.70), Color(0.02, 0.04, 0.09))
		_city.draw_rect(Rect2(x + 3, 28, 2, h * 0.70), Color(COPPER, 0.45))
		_city.draw_rect(Rect2(x + 8, 28, 2, h * 0.70), Color(LOGO_PINK, 0.4))
		for y in range(48, int(h * 0.72), 64):
			_city.draw_rect(Rect2(x - 3, y, 20, 7), Color(0.07, 0.11, 0.20))
			_city.draw_circle(Vector2(x + 7, y + 3.5), 2.0, Color(LOGO_PINK, 0.9))

func _draw_live() -> void:
	var h := size.y
	var t := _time
	var hub := _socket()
	var k := h / 720.0 * _scale
	var seat := hub + Vector2(0, 86 * k)
	# Contact ring under the robot's feet.
	_live.draw_set_transform(size * spot_at, 0.0, Vector2(1.0, 0.28) * k)
	_live.draw_circle(Vector2.ZERO, 118, Color(0.02, 0.04, 0.09))
	_live.draw_arc(Vector2.ZERO, 118, 0, TAU, 48, Color(LOGO_PINK, 0.9), 5.0, true)
	_live.draw_arc(Vector2.ZERO, 96, 0, TAU, 48, Color(LOGO_PINK, 0.28 + sin(t * 2.2) * 0.10), 3.0, true)
	var pulse := fmod(t * 0.55, 1.0)
	_live.draw_arc(Vector2.ZERO, 118 + pulse * 70, 0, TAU, 48, Color(LOGO_PINK, (1.0 - pulse) * 0.5), 3.0, true)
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
