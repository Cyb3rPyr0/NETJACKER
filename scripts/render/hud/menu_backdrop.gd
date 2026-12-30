extends Control
## Behind the main menu: a night skyline, a running grid floor and the robot on a lit pad.

const Art := preload("res://scripts/render/hud/hud_art.gd")
const Graphics := preload("res://scripts/autoload/graphics.gd")
const Body := preload("res://scripts/render/test_player_body.gd")
const Toon := preload("res://scripts/render/test_toon.gd")
const HORIZON := 0.64
## Where the robot stands, as a share of the screen.
const SPOT := Vector2(0.73, 0.86)
const VIEW := Vector2(520, 620)
## With a run to show beside it, the robot steps left and shrinks a little.
const ASIDE := Vector2(0.62, 0.88)
const ASIDE_SIZE := 0.84
const Records := preload("res://scripts/autoload/run_records.gd")
const Parts := preload("res://scripts/render/robot/robot_parts.gd")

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
	for pair in [[_city, _draw_city], [_live, _draw_live], [_front, _draw_front]]:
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
	_body.set_tint(Color(1.15, 1.15, 1.2) if Body.ROBOT else Color(1.7, 1.7, 1.8))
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

func _draw_city() -> void:
	var w := size.x
	var h := size.y
	var line := h * HORIZON
	var top := Color(0.02, 0.015, 0.07)
	var low := Color(0.24, 0.04, 0.26)
	_city.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(w, 0), Vector2(w, line), Vector2(0, line)]), PackedColorArray([top, top, low, Color(0.1, 0.03, 0.18)]))
	_halo(_city, Vector2(w * spot_at.x, line), Vector2(w * 0.5, h * 0.6), Color(Art.PINK, 0.45))
	# A sliced sun behind the robot.
	var sun := Vector2(w * spot_at.x, line - h * 0.2)
	var r := h * 0.3
	var y := -r
	var band := 0
	while y < r and sun.y + y < line:
		var tall := maxf(r * 0.2 - band * 5.0, 6.0) if y > -r * 0.2 else r * 0.8
		var y2 := minf(y + tall, line - sun.y)
		var shape := PackedVector2Array()
		var cols := PackedColorArray()
		for i in 13:
			var yy := lerpf(y, y2, i / 12.0)
			shape.append(sun + Vector2(sqrt(maxf(r * r - yy * yy, 0.0)), yy))
			cols.append(Color(Color(1.0, 0.55, 0.3).lerp(Art.PINK, clampf(yy / r + 0.6, 0, 1)), 0.55))
		for i in 13:
			var yy := lerpf(y2, y, i / 12.0)
			shape.append(sun + Vector2(-sqrt(maxf(r * r - yy * yy, 0.0)) - 0.5, yy))
			cols.append(Color(Color(1.0, 0.55, 0.3).lerp(Art.PINK, clampf(yy / r + 0.6, 0, 1)), 0.55))
		if y2 - y > 1.0:
			_city.draw_polygon(shape, cols)
		y = y2 + 6.0 + band * 2.0
		band += 1
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for depth in 3:
		var tone := Color(0.2, 0.07, 0.3).lerp(Color(0.04, 0.03, 0.1), depth / 2.0)
		var x := -20.0
		while x < w:
			var wide := rng.randf_range(40, 110) * (0.7 + depth * 0.3)
			var tall := rng.randf_range(60, 300) * (1.0 - depth * 0.25) * h / 720.0
			# Keep the skyline low around the robot.
			tall *= lerpf(0.35, 1.0, clampf(absf(x + wide * 0.5 - sun.x) / (r * 1.3), 0, 1))
			var block := Rect2(x, line - tall, wide, tall)
			_city.draw_rect(block, tone)
			if rng.randf() < 0.4:
				_city.draw_rect(Rect2(x + wide * 0.25, block.position.y - 18, wide * 0.5, 18), tone)
				_city.draw_rect(Rect2(x + wide * 0.5, block.position.y - 50, 2, 34), tone)
				_city.draw_circle(Vector2(x + wide * 0.5 + 1, block.position.y - 50), 2.5, Color(Art.PINK, 0.9))
			if depth > 0:
				var neon := Art.CYAN if rng.randf() < 0.5 else Art.PINK
				if rng.randf() < 0.45:
					_city.draw_rect(Rect2(x + 6, block.position.y + 10, 3, tall * 0.5), Color(neon, 0.7))
				if rng.randf() < 0.3:
					_city.draw_rect(Rect2(x, block.position.y, wide, 2), Color(neon, 0.6))
				for wy in range(int(block.position.y) + 14, int(line) - 8, 14):
					for wx in range(int(x) + 16, int(x + wide) - 10, 12):
						if rng.randf() < 0.16:
							_city.draw_rect(Rect2(wx, wy, 5, 6), Color([Art.CYAN, Art.PINK, Art.GOLD][rng.randi() % 3], rng.randf_range(0.15, 0.5)))
			x += wide + rng.randf_range(-10, 14)
	var ground := Color(0.03, 0.02, 0.08)
	_city.draw_polygon(PackedVector2Array([Vector2(0, line), Vector2(w, line), Vector2(w, h), Vector2(0, h)]), PackedColorArray([Color(0.16, 0.04, 0.22), Color(0.16, 0.04, 0.22), ground, ground]))
	var vanish := Vector2(w * spot_at.x, line)
	for i in range(-24, 14):
		_city.draw_polyline_colors(PackedVector2Array([vanish + Vector2(i * 18, 0), Vector2(vanish.x + i * 190, h)]), PackedColorArray([Color(Art.PINK, 0.1), Color(Art.PINK, 0.45)]), 2.0, true)
	_city.draw_rect(Rect2(0, line - 1, w, 2), Color(Art.PINK, 0.8))

func _draw_live() -> void:
	var w := size.x
	var h := size.y
	var line := h * HORIZON
	var t := _time
	for i in 9:
		var k := fmod(i + t * 0.8, 9.0) / 9.0
		var y := line + (h - line) * k * k
		_live.draw_line(Vector2(0, y), Vector2(w, y), Color(Art.PINK, 0.1 + k * 0.4), 1.0 + k * 2.0)
	# Traffic streaking between the towers.
	for i in 7:
		var way := 1.0 if i % 2 == 0 else -1.0
		var k := fmod(t * (0.04 + i * 0.011) + i * 0.37, 1.3) - 0.15
		var at := Vector2(w * (k if way > 0 else 1.0 - k), line * (0.3 + i * 0.09))
		var color := Art.CYAN if i % 3 else Art.GOLD
		Art.fade(_live, at, Vector2(-90.0 * way, 2.0), Color(color, 0.7))
		_live.draw_rect(Rect2(at - Vector2(2, 1), Vector2(4, 4)), color)
	var spot := size * spot_at
	var k2 := h / 720.0 * _scale
	# Turning rings behind the robot.
	var hub := spot - Vector2(0, 250 * k2)
	for i in 3:
		var a := i * TAU / 3.0 + t * 0.3
		_live.draw_arc(hub, 250 * k2, a, a + 1.4, 40, Color(Art.CYAN, 0.5), 3.0, true)
		_live.draw_arc(hub, 268 * k2, -a * 0.8, -a * 0.8 + 0.5, 16, Color(Art.PINK, 0.6), 6.0, true)
	_halo(_live, hub, Vector2(260, 300) * k2, Color(Art.CYAN, 0.22))
	_live.draw_set_transform(spot, 0.0, Vector2(1, 0.22) * k2)
	_live.draw_circle(Vector2(0, 60), 190, Color(0.05, 0.04, 0.12))
	_live.draw_circle(Vector2.ZERO, 190, Color(0.1, 0.1, 0.22))
	_live.draw_arc(Vector2.ZERO, 190, 0, TAU, 64, Art.CYAN, 8.0, true)
	_live.draw_circle(Vector2.ZERO, 150, Color(Art.CYAN, 0.18 + sin(t * 2.0) * 0.05))
	for i in 8:
		var a := i * TAU / 8.0 + t * 0.6
		_live.draw_arc(Vector2.ZERO, 165, a, a + 0.45, 8, Art.PINK, 14.0, true)
	var pulse := fmod(t * 0.5, 1.0)
	_live.draw_arc(Vector2.ZERO, 190 + pulse * 140, 0, TAU, 64, Color(Art.CYAN, (1.0 - pulse) * 0.6), 6.0, true)
	_live.draw_set_transform(Vector2.ZERO)
	for i in 18:
		var life := fmod(t * 0.25 + i * 0.173, 1.0)
		var x := sin(i * 12.9898) * 170.0 * k2
		_live.draw_rect(Rect2(spot + Vector2(x, -life * 380 * k2), Vector2(3, 3)), Color(Art.CYAN, sin(life * PI) * 0.8))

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
