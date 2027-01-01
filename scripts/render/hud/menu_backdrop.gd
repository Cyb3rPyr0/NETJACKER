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
const EnvBiome := preload("res://scripts/render/env/env_biome.gd")
## Same pink as the NETJACKER logo type.
const LOGO_PINK := Color(239.0 / 255.0, 0.0, 145.0 / 255.0)
## Floors a run can visit. The menu before any run uses the assembly plant.
const FLOORS: Array[String] = ["plant", "forge", "undercity", "clinic", "vault", "market", "transit", "casino", "station", "dojo"]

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
## Floor id whose walls and floor the menu is showing.
var theme_id := "plant"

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

## Shows the menu for one floor. Unknown ids fall back to the assembly plant.
func set_floor_theme(id: String) -> void:
	theme_id = id if FLOORS.has(id) else "plant"
	_city.queue_redraw()
	_live.queue_redraw()
	_front.queue_redraw()

## Assembly plant before any run, and again after a completed run.
## A death keeps the floor that run ended on.
static func theme_from_records() -> String:
	var latest: Dictionary = Run.records.latest()
	if latest.is_empty() or Records.won(latest):
		return "plant"
	var title := Records.last_floor(latest)
	for id in FLOORS:
		if EnvBiome.title(id) == title:
			return id
	return "plant"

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

func _look() -> Dictionary:
	match theme_id:
		"forge":
			return {"wall": Color(0.10, 0.07, 0.05), "plate": Color(0.18, 0.12, 0.08), "inner": Color(0.12, 0.08, 0.05), "edge": Color(0.42, 0.28, 0.16), "trim": Color(0.28, 0.18, 0.10), "accent": Color(0.95, 0.42, 0.12), "bolt": Color(0.55, 0.38, 0.22), "floor_a": Color(0.16, 0.11, 0.07), "floor_b": Color(0.12, 0.08, 0.05), "deck": Color(0.08, 0.05, 0.03), "beam": Color(0.07, 0.04, 0.03)}
		"undercity":
			return {"wall": Color(0.09, 0.08, 0.06), "plate": Color(0.20, 0.17, 0.13), "inner": Color(0.14, 0.12, 0.09), "edge": Color(0.38, 0.32, 0.24), "trim": Color(0.26, 0.22, 0.16), "accent": Color(0.72, 0.62, 0.28), "bolt": Color(0.40, 0.34, 0.24), "floor_a": Color(0.16, 0.14, 0.10), "floor_b": Color(0.12, 0.11, 0.08), "deck": Color(0.07, 0.08, 0.06), "beam": Color(0.05, 0.05, 0.04)}
		"clinic":
			return {"wall": Color(0.62, 0.68, 0.70), "plate": Color(0.78, 0.82, 0.84), "inner": Color(0.70, 0.76, 0.78), "edge": Color(0.46, 0.54, 0.56), "trim": Color(0.52, 0.60, 0.62), "accent": Color(0.12, 0.62, 0.78), "bolt": Color(0.40, 0.48, 0.50), "floor_a": Color(0.72, 0.78, 0.80), "floor_b": Color(0.64, 0.70, 0.72), "deck": Color(0.50, 0.58, 0.60), "beam": Color(0.42, 0.50, 0.52)}
		"vault":
			return {"wall": Color(0.03, 0.04, 0.06), "plate": Color(0.07, 0.09, 0.13), "inner": Color(0.04, 0.06, 0.09), "edge": Color(0.18, 0.28, 0.38), "trim": Color(0.12, 0.18, 0.26), "accent": Color(0.20, 0.78, 0.95), "bolt": Color(0.22, 0.32, 0.42), "floor_a": Color(0.06, 0.08, 0.12), "floor_b": Color(0.04, 0.05, 0.08), "deck": Color(0.02, 0.03, 0.05), "beam": Color(0.02, 0.03, 0.04)}
		"market":
			return {"wall": Color(0.08, 0.07, 0.12), "plate": Color(0.16, 0.14, 0.22), "inner": Color(0.10, 0.09, 0.15), "edge": Color(0.36, 0.28, 0.48), "trim": Color(0.24, 0.18, 0.32), "accent": Color(1.0, 0.28, 0.62), "bolt": Color(0.30, 0.72, 0.82), "floor_a": Color(0.14, 0.12, 0.18), "floor_b": Color(0.10, 0.09, 0.14), "deck": Color(0.06, 0.05, 0.09), "beam": Color(0.05, 0.04, 0.08)}
		"transit":
			return {"wall": Color(0.16, 0.20, 0.24), "plate": Color(0.28, 0.32, 0.36), "inner": Color(0.22, 0.26, 0.30), "edge": Color(0.48, 0.54, 0.58), "trim": Color(0.36, 0.42, 0.46), "accent": Color(0.95, 0.72, 0.18), "bolt": Color(0.55, 0.60, 0.64), "floor_a": Color(0.30, 0.34, 0.38), "floor_b": Color(0.24, 0.28, 0.32), "deck": Color(0.14, 0.17, 0.20), "beam": Color(0.12, 0.15, 0.18)}
		"casino":
			return {"wall": Color(0.12, 0.06, 0.10), "plate": Color(0.28, 0.10, 0.16), "inner": Color(0.18, 0.07, 0.12), "edge": Color(0.72, 0.56, 0.24), "trim": Color(0.48, 0.32, 0.14), "accent": Color(0.95, 0.72, 0.28), "bolt": Color(0.82, 0.64, 0.28), "floor_a": Color(0.32, 0.08, 0.14), "floor_b": Color(0.22, 0.06, 0.10), "deck": Color(0.10, 0.04, 0.07), "beam": Color(0.08, 0.03, 0.06)}
		"station":
			return {"wall": Color(0.12, 0.13, 0.14), "plate": Color(0.22, 0.23, 0.24), "inner": Color(0.16, 0.17, 0.18), "edge": Color(0.42, 0.44, 0.46), "trim": Color(0.30, 0.32, 0.34), "accent": Color(0.35, 0.78, 0.95), "bolt": Color(0.50, 0.52, 0.54), "floor_a": Color(0.20, 0.21, 0.22), "floor_b": Color(0.15, 0.16, 0.17), "deck": Color(0.08, 0.09, 0.10), "beam": Color(0.07, 0.08, 0.09)}
		"dojo":
			return {"wall": Color(0.16, 0.10, 0.08), "plate": Color(0.32, 0.20, 0.14), "inner": Color(0.62, 0.56, 0.44), "edge": Color(0.42, 0.26, 0.16), "trim": Color(0.48, 0.22, 0.16), "accent": Color(0.78, 0.16, 0.14), "bolt": Color(0.55, 0.40, 0.22), "floor_a": Color(0.55, 0.48, 0.32), "floor_b": Color(0.46, 0.40, 0.26), "deck": Color(0.22, 0.16, 0.10), "beam": Color(0.12, 0.08, 0.06)}
		_:
			return {"wall": Color(0.28, 0.32, 0.36), "plate": Color(0.46, 0.50, 0.54), "inner": Color(0.38, 0.43, 0.47), "edge": Color(0.62, 0.68, 0.72), "trim": Color(0.30, 0.46, 0.46), "accent": Color(0.78, 0.62, 0.16), "bolt": Color(0.22, 0.28, 0.32), "floor_a": Color(0.40, 0.44, 0.48), "floor_b": Color(0.34, 0.38, 0.42), "deck": Color(0.22, 0.26, 0.28), "beam": Color(0.18, 0.22, 0.24)}

func _draw_bay() -> void:
	var w := size.x
	var h := size.y
	var hub := _socket()
	var k := h / 720.0 * _scale
	var seat := hub + Vector2(0, 86 * k)
	var look := _look()
	_city.draw_rect(Rect2(Vector2.ZERO, size), look.deck)
	_draw_walls(seat, k, look)
	_draw_sides(look)
	_draw_floor(seat, k, look)
	_halo(_city, size * spot_at, Vector2(180, 70) * k, Color(look.accent, 0.16))

func _draw_walls(seat: Vector2, _k: float, look: Dictionary) -> void:
	var w := size.x
	var h := size.y
	_city.draw_rect(Rect2(0, 0, w, h * 0.78), look.wall)
	_halo(_city, seat, Vector2(w * 0.42, h * 0.55), Color(look.plate, 0.55))
	# One plate per cell. The gap is the only seam, so no line is drawn twice.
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
			_draw_wall_plate(plate, (col + row) % 2 == 0, look)
	_city.draw_rect(Rect2(0, 0, w, 28), look.beam)
	_city.draw_rect(Rect2(0, 26, w, 3), Color(look.accent, 0.7))
	for i in 16:
		var x := 40.0 + i * (w - 80.0) / 15.0
		_city.draw_circle(Vector2(x, 14), 1.6, Color(look.bolt, 0.8))

## A wall plate with an inset frame, corner bolts, and a detail that stays inside the frame.
func _draw_wall_plate(plate: Rect2, marked: bool, look: Dictionary) -> void:
	_city.draw_rect(plate, look.plate)
	_city.draw_rect(plate, look.edge, false, 1.5)
	var inner := plate.grow(-8)
	if inner.size.x < 16.0 or inner.size.y < 16.0:
		return
	_city.draw_rect(inner, look.inner)
	_city.draw_rect(inner, look.trim, false, 1.0)
	for corner in [Vector2(6, 6), Vector2(plate.size.x - 6, 6), Vector2(6, plate.size.y - 6), Vector2(plate.size.x - 6, plate.size.y - 6)]:
		_city.draw_circle(plate.position + corner, 1.8, look.bolt)
		_city.draw_circle(plate.position + corner, 0.8, Color(look.accent, 0.85))
	var pad := inner.grow(-8)
	if pad.size.x < 10.0 or pad.size.y < 10.0:
		return
	match theme_id:
		"clinic":
			var mark := minf(pad.size.x, pad.size.y) * 0.22
			_city.draw_rect(Rect2(pad.get_center() - Vector2(mark, mark) * 0.5, Vector2(mark, mark)), Color(look.accent, 0.85))
			_city.draw_rect(Rect2(pad.get_center() - Vector2(mark, mark) * 0.5, Vector2(mark, mark)), Color(look.edge, 0.9), false, 1.0)
		"vault":
			for i in 4:
				var slot := Rect2(pad.position.x, pad.position.y + 2.0 + i * (pad.size.y - 4.0) / 4.0, pad.size.x, 3.0)
				_city.draw_rect(slot, Color(look.accent, 0.35 if marked else 0.18))
		"casino":
			var mid := pad.get_center()
			var rw := pad.size.x * 0.22
			var rh := pad.size.y * 0.28
			_city.draw_colored_polygon(PackedVector2Array([
				mid + Vector2(0, -rh), mid + Vector2(rw, 0), mid + Vector2(0, rh), mid + Vector2(-rw, 0)
			]), Color(look.accent, 0.8))
		"station":
			var radius := minf(pad.size.x, pad.size.y) * 0.28
			_city.draw_circle(pad.get_center(), radius, Color(0.04, 0.06, 0.10))
			_city.draw_arc(pad.get_center(), radius, 0, TAU, 24, look.accent, 1.5, true)
		"dojo":
			_city.draw_rect(Rect2(pad.position.x, pad.position.y + 3.0, pad.size.x, 4.0), look.accent)
			_city.draw_rect(Rect2(pad.position.x, pad.end.y - 7.0, pad.size.x, 4.0), Color(look.trim, 0.95))
		"market":
			_city.draw_rect(Rect2(pad.position.x, pad.position.y + 4.0, pad.size.x, 6.0), Color(look.accent if marked else look.bolt, 0.9))
			_city.draw_rect(Rect2(pad.position.x, pad.end.y - 10.0, pad.size.x, 4.0), Color(look.bolt, 0.7))
		"transit":
			_city.draw_rect(Rect2(pad.position.x, pad.position.y + 3.0, pad.size.x, 8.0), Color(0.08, 0.10, 0.12))
			_city.draw_rect(Rect2(pad.position.x + 4.0, pad.position.y + 5.0, pad.size.x * 0.45, 4.0), Color(look.accent, 0.9))
		"undercity":
			if marked:
				_city.draw_rect(Rect2(pad.position.x + 4.0, pad.get_center().y - 3.0, pad.size.x - 8.0, 6.0), Color(look.bolt, 0.85))
			else:
				_city.draw_circle(pad.get_center(), 4.0, look.bolt)
		"forge":
			if marked:
				for i in 3:
					var vent := Rect2(pad.position.x, pad.position.y + 2.0 + i * 10.0, pad.size.x, 4.0)
					if vent.end.y <= pad.end.y:
						_city.draw_rect(vent, Color(look.accent, 0.55))
			else:
				_city.draw_rect(Rect2(pad.position.x, pad.get_center().y - 2.0, pad.size.x, 4.0), Color(look.accent, 0.7))
		_:
			if marked:
				for i in 3:
					var slot := Rect2(pad.position.x, pad.position.y + 2.0 + i * 10.0, pad.size.x, 4.0)
					if slot.end.y <= pad.end.y:
						_city.draw_rect(slot, Color(look.trim, 0.9))
						_city.draw_rect(Rect2(slot.position.x, slot.position.y + 1.0, slot.size.x, 1.5), Color(look.accent, 0.8))
			else:
				_city.draw_rect(Rect2(pad.position.x, pad.get_center().y - 2.0, pad.size.x, 4.0), Color(look.accent, 0.75))

func _draw_floor(seat: Vector2, k: float, look: Dictionary) -> void:
	var w := size.x
	var h := size.y
	var horizon := h * 0.70
	_city.draw_polygon(
		PackedVector2Array([Vector2(0, horizon), Vector2(w, horizon), Vector2(w, h), Vector2(0, h)]),
		PackedColorArray([look.deck, look.deck, look.beam, look.beam]))
	_city.draw_rect(Rect2(0, horizon - 2, w, 3), Color(look.accent, 0.7))
	# Floor plates match the wall plates: inset frame, bolts, and a gap as the only seam.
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
			var shade: Color = look.floor_a if (col + row) % 2 == 0 else look.floor_b
			var tile := PackedVector2Array([
				Vector2(seat.x + col * spread0 + gap0, y0 + 2.0),
				Vector2(seat.x + (col + 1) * spread0 - gap0, y0 + 2.0),
				Vector2(seat.x + (col + 1) * spread1 - gap1, y1 - 2.0),
				Vector2(seat.x + col * spread1 + gap1, y1 - 2.0),
			])
			if tile[1].x - tile[0].x < 8.0 or tile[2].y - tile[0].y < 6.0:
				continue
			_city.draw_colored_polygon(tile, shade)
			_city.draw_polyline(PackedVector2Array([tile[0], tile[1], tile[2], tile[3], tile[0]]), look.edge, 1.0, true)
			if row >= 2:
				var inset := PackedVector2Array([
					tile[0].lerp(tile[1], 0.16).lerp(tile[3].lerp(tile[2], 0.16), 0.18),
					tile[1].lerp(tile[0], 0.16).lerp(tile[2].lerp(tile[3], 0.16), 0.18),
					tile[2].lerp(tile[3], 0.16).lerp(tile[1].lerp(tile[0], 0.16), 0.18),
					tile[3].lerp(tile[2], 0.16).lerp(tile[0].lerp(tile[1], 0.16), 0.18),
				])
				_city.draw_polyline(PackedVector2Array([inset[0], inset[1], inset[2], inset[3], inset[0]]), look.trim, 1.0, true)
				if row >= 4:
					_city.draw_circle(inset[0], 1.3, Color(look.accent, 0.8))
					_city.draw_circle(inset[1], 1.3, Color(look.accent, 0.8))
					if theme_id == "clinic":
						var mid := (inset[0] + inset[2]) * 0.5
						_city.draw_rect(Rect2(mid.x - 3.0, mid.y - 3.0, 6.0, 6.0), Color(look.accent, 0.8))
					elif theme_id == "casino" and row >= 5:
						var mid2 := (inset[0] + inset[2]) * 0.5
						_city.draw_colored_polygon(PackedVector2Array([
							mid2 + Vector2(0, -4), mid2 + Vector2(5, 0), mid2 + Vector2(0, 4), mid2 + Vector2(-5, 0)
						]), Color(look.accent, 0.7))
	_city.draw_set_transform(size * spot_at, 0.0, Vector2(1.0, 0.32))
	_city.draw_circle(Vector2(0, 8), 168 * k, Color(look.deck, 0.95))
	_city.draw_arc(Vector2.ZERO, 156 * k, 0, TAU, 56, Color(look.edge, 0.9), 10.0, true)
	_city.draw_arc(Vector2.ZERO, 146 * k, 0, TAU, 56, Color(look.accent, 0.85), 3.0, true)
	_city.draw_set_transform(Vector2.ZERO)

func _draw_sides(look: Dictionary) -> void:
	var w := size.x
	var h := size.y
	for side in [0, 1]:
		var x := 14.0 if side == 0 else w - 28.0
		_city.draw_rect(Rect2(x, 28, 14, h * 0.70), look.beam)
		_city.draw_rect(Rect2(x + 5, 32, 4, h * 0.70 - 8), Color(look.accent, 0.45))
		for y in range(48, int(h * 0.72), 64):
			_city.draw_rect(Rect2(x - 2, y, 18, 6), look.plate)
			_city.draw_circle(Vector2(x + 7, y + 3.0), 1.8, look.accent)

func _draw_live() -> void:
	var t := _time
	var k := size.y / 720.0 * _scale
	var look := _look()
	# Circle under the robot's feet. The outer ring stays gone.
	_live.draw_set_transform(size * spot_at, 0.0, Vector2(1.0, 0.28) * k)
	_live.draw_circle(Vector2.ZERO, 118, Color(look.deck))
	_live.draw_arc(Vector2.ZERO, 118, 0, TAU, 48, Color(look.accent, 0.95), 5.0, true)
	_live.draw_arc(Vector2.ZERO, 96, 0, TAU, 48, Color(look.accent, 0.28 + sin(t * 2.2) * 0.10), 3.0, true)
	var pulse := fmod(t * 0.55, 1.0)
	_live.draw_arc(Vector2.ZERO, 118 + pulse * 70, 0, TAU, 48, Color(look.accent, (1.0 - pulse) * 0.45), 3.0, true)
	_live.draw_set_transform(Vector2.ZERO)

func _draw_front() -> void:
	var w := size.x
	var h := size.y
	var look := _look()
	var dark := Color(Art.SHADE, 0.88)
	_front.draw_rect(Rect2(0, 0, w * 0.3, h), dark)
	Art.fade(_front, Vector2(w * 0.3, 0), Vector2(w * 0.25, h), dark)
	if spot_at == ASIDE:
		var edge := w - 330.0
		_front.draw_rect(Rect2(edge, 0, 330, h), Color(dark, 0.8))
		Art.fade(_front, Vector2(edge, 0), Vector2(-140, h), Color(dark, 0.8))
	Art.brackets(_front, Rect2(Vector2.ZERO, size).grow(-22), 34, Color(look.accent, 0.75), 3.0)
	Art.slashes(_front, Vector2(w - 150, 40), 16, 6, look.accent)
	Art.slashes(_front, Vector2(48, h - 56), 16, 6, look.bolt)
	Art.fade(_front, Vector2(150, h - 49), Vector2(260, 2), Color(look.accent, 0.6))
	if dim:
		_front.draw_rect(Rect2(Vector2.ZERO, size), Color(Art.SHADE, 0.86))
