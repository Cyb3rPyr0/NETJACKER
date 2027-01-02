extends CanvasLayer
## Shows a weapon or cybernetic large when it is picked up. The game waits until any button is pressed.

signal closed

const Graphics := preload("res://scripts/autoload/graphics.gd")
const Art := preload("res://scripts/render/hud/hud_art.gd")
const ItemView := preload("res://scripts/render/hud/item_view.gd")
const Sfx := preload("res://scripts/render/test_sfx.gd")
const STAGE := Vector2(1280, 720)
const FOCUS := Vector2(640, 250)
const VIEW := Vector2(760, 400)
## Presses before this are ignored, so a double tap does not skip the reveal.
const GUARD := 0.5
const LAND := 0.22
const LEAVE := 0.16
const SHADE := Color(0.02, 0.025, 0.04, 0.5)
## Actions the dismissing press must not also set off.
const HELD: Array[String] = ["shoot", "reload", "dodge", "interact", "ability", "shove"]

var touch := false
var _root := Control.new()
var _stage := Control.new()
var _back := Control.new()
var _front := Control.new()
var _view: ItemView
var _tag: Label
var _title: Label
var _text: Label
var _stats: Label
var _hint: Label
var _accent := Art.CYAN
var _time := 0.0
var _leaving := -1.0
var _landed := false
var _sparks: Array[Vector3] = []
var _glow: GradientTexture2D
var _weapon := false
var _guard := GUARD
var _focus := FOCUS
## How far the words move up to make room for a longer text.
var _lift := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 30
	visible = false
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 1))
	ramp.set_color(1, Color(1, 1, 1, 0))
	_glow = GradientTexture2D.new()
	_glow.gradient = ramp
	_glow.fill = GradientTexture2D.FILL_RADIAL
	_glow.fill_from = Vector2(0.5, 0.5)
	_glow.fill_to = Vector2(1.0, 0.5)
	_glow.width = 128
	_glow.height = 128
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.draw.connect(_draw_shade)
	add_child(_root)
	_stage.size = STAGE
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_stage)
	_back.draw.connect(_draw_back)
	_stage.add_child(_back)
	_view = ItemView.new(Vector2i(VIEW))
	_view.size = VIEW
	_view.pivot_offset = VIEW * 0.5
	_stage.add_child(_view)
	_front.draw.connect(_draw_front)
	_stage.add_child(_front)
	_tag = _line(22, 60, Art.CYAN, true)
	_tag.add_theme_font_override("font", Art.FONT_SLANT)
	_tag.draw.connect(func() -> void:
		var half := Art.FONT_SLANT.get_string_size(_tag.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x * 0.5
		Art.slashes(_tag, Vector2(640 - half - 56, 7), 14, 3, _accent, 2.0)
		Art.slashes(_tag, Vector2(640 + half + 16, 7), 14, 3, _accent, 2.0))
	_title = _line(60, 438, Art.PALE, true)
	_title.add_theme_font_override("font", Art.FONT_SLANT)
	_title.add_theme_constant_override("outline_size", 12)
	_text = _line(22, 522, Art.PALE, false)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.size.x = 720
	_text.position.x = 280
	_stats = _line(17, 566, Art.DIM, true)
	_hint = _line(15, 668, Art.DIM, true)

func _line(size: int, y: float, colour: Color, bold: bool) -> Label:
	var label := Art.label("", size, colour, bold)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.size = Vector2(STAGE.x, size * 1.4)
	label.position = Vector2(0, y)
	label.pivot_offset = label.size * 0.5
	label.set_meta("y", y)
	_stage.add_child(label)
	return label

func is_open() -> bool:
	return visible

func open(item: Dictionary) -> void:
	var data := item.get("data") as Resource
	if data == null:
		return
	_arrange(0.0, 720.0, GUARD)
	_weapon = data is WeaponData
	_accent = Art.GOLD if _weapon else Art.CYAN
	_view.show_item(data)
	_title.text = str(item.get("display_name", data.get("display_name"))).to_upper()
	_text.text = str(item.get("description", ""))
	_stats.text = ""
	if _weapon:
		var gun := data as WeaponData
		_tag.text = "NEW WEAPON ACQUIRED"
		if gun.description != "":
			_text.text = gun.description
		_stats.text = stats_line(gun)
	else:
		_tag.text = "CYBERNETIC INSTALLED"
		if data is ChipData and (data as ChipData).is_body_mod():
			_tag.text = "BODY MOD INSTALLED"
		elif data is ChipData:
			_tag.text = "CHIP INSTALLED"
		if _text.text == "":
			_text.text = str(data.get("description"))
	_stats.add_theme_color_override("font_color", _accent)
	_begin()

## Shows data each time any is picked up.
func open_data(amount: int, first := true) -> void:
	_weapon = false
	_accent = Art.VIOLET
	# Longer words need more room, and more time before a stray press skips them.
	_arrange(50.0, 900.0, 1.2 if first else GUARD)
	_view.show_pickup("data")
	_tag.text = "NEW CURRENCY FOUND" if first else "DATA ACQUIRED"
	_title.text = "%d DATA" % amount
	_text.text = "Spend Data in the workshop to buy body mods.\nTake the workshop portal to keep it. This ends your current run."
	_stats.text = "DYING BEFORE YOU RETURN TO THE WORKSHOP LOSES IT"
	_stats.add_theme_color_override("font_color", Art.PINK)
	_begin()

## Shows netcoin each time any is picked up.
func open_netcoin(amount: int, first := true) -> void:
	_weapon = false
	_accent = Art.MINT
	_arrange(50.0, 900.0, 1.2 if first else GUARD)
	_view.show_pickup("netcoin")
	_tag.text = "NEW CURRENCY FOUND" if first else "NETCOIN ACQUIRED"
	_title.text = "%d NETCOIN" % amount
	_text.text = "Earned in challenge rooms. Spend Netcoin at the weapons bench to buy weapons.\nTake the workshop portal to keep it. This ends your current run."
	_stats.text = "DYING BEFORE YOU RETURN TO THE WORKSHOP LOSES IT"
	_stats.add_theme_color_override("font_color", Art.PINK)
	_begin()

func _arrange(lift: float, wide: float, guard: float) -> void:
	_lift = lift
	_guard = guard
	_focus = FOCUS - Vector2(0, lift * 0.6)
	_title.set_meta("y", 438.0 - lift)
	_title.position.y = 438.0 - lift
	_text.set_meta("y", 522.0 - lift)
	_text.size.x = wide
	_text.position.x = (STAGE.x - wide) * 0.5

func _begin() -> void:
	_tag.add_theme_color_override("font_color", _accent)
	_tag.queue_redraw()
	Art.shadow(_title, 5.0, Art.PINK)
	_hint.text = "TAP TO CONTINUE" if touch else "PRESS ANY BUTTON TO CONTINUE"
	_sparks.clear()
	for i in 36:
		_sparks.append(Vector3(randf() * TAU, randf_range(260, 720), randf_range(10, 34)))
	_time = 0.0
	_leaving = -1.0
	_landed = false
	visible = true
	get_tree().paused = true
	Sfx.cue(self, "reveal-in", -6.0, 1.0, 0.0)
	_animate()

static func stats_line(gun: WeaponData) -> String:
	var rate := "%.1f/S" % (1.0 / maxf(gun.fire_interval, 0.01))
	if gun.melee:
		return "DAMAGE %s    SWINGS %s    MELEE" % [String.num(gun.damage, 2), rate]
	var damage := String.num(gun.damage, 2) + (" x %d" % gun.pellets if gun.pellets > 1 else "")
	return "DAMAGE %s    FIRE RATE %s    MAGAZINE %d    RELOAD %.1fS" % [damage, rate, gun.magazine_size, gun.reload_time]

func _input(event: InputEvent) -> void:
	if not visible:
		return
	var pressed := false
	if event is InputEventKey:
		pressed = event.pressed and not event.echo
	elif event is InputEventMouseButton:
		var button := (event as InputEventMouseButton).button_index
		pressed = event.pressed and button in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE]
	elif event is InputEventJoypadButton or event is InputEventScreenTouch:
		pressed = event.pressed
	# Fingers still reach the touch controls, so they never lose track of one.
	if event is InputEventKey or event is InputEventJoypadButton:
		get_viewport().set_input_as_handled()
	if pressed and _time >= _guard and _leaving < 0.0:
		_leaving = 0.0
		Sfx.cue(self, "ui-close", -6.0, 1.0, 0.0)

## Shuts at once and hands the game back.
func close() -> void:
	if not visible:
		return
	visible = false
	_view.clear()
	for action in HELD:
		Input.action_release(action)
	get_tree().paused = false
	closed.emit()

func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	if not _landed and _time >= LAND:
		_landed = true
		Sfx.cue(self, "reveal", -5.0, 1.0 if _weapon else 1.12, 0.0)
	if _leaving >= 0.0:
		_leaving += delta
		if _leaving >= LEAVE:
			close()
			return
	_animate()

static func _span(t: float, from: float, to: float) -> float:
	return clampf((t - from) / (to - from), 0.0, 1.0)

static func _out(x: float) -> float:
	return 1.0 - pow(1.0 - x, 3.0)

static func _pop(x: float) -> float:
	var k := x - 1.0
	return 1.0 + 2.9 * k * k * k + 1.9 * k * k

func _animate() -> void:
	var t := _time
	var gone := _span(_leaving, 0.0, LEAVE) if _leaving >= 0.0 else 0.0
	_root.modulate.a = 1.0 - gone
	var shake := (1.0 - _span(t, LAND, LAND + 0.35)) * (1.0 if t >= LAND and Graphics.shake else 0.0)
	_stage.position = (_root.size - STAGE) * 0.5 + Vector2(sin(t * 95.0), cos(t * 80.0)) * 9.0 * shake * shake
	# The item spins up from below, overshoots and settles.
	var rise := _span(t, 0.0, 0.5)
	var grow := _pop(rise)
	_view.scale = Vector2.ONE * maxf(grow, 0.01) * (1.0 - gone * 0.3) * (0.9 if _lift > 0.0 else 1.0)
	_view.position = _focus - VIEW * 0.5 + Vector2(0, (1.0 - _out(rise)) * 160.0 + sin(t * 2.2) * 6.0)
	var spin := (1.0 - _out(_span(t, 0.0, 0.6))) * TAU * 1.5
	_view.turn.rotation = Vector3(0.12 + sin(t * 1.3) * 0.06, spin + sin(t * 1.1) * 0.45, (0.14 if _weapon else 0.0) + (1.0 - _out(rise)) * 0.8)
	var flash := 1.0 - _span(t, LAND, LAND + 0.3)
	_view.modulate = Color(1, 1, 1).lerp(Color(3, 3, 3), flash if t >= LAND else 0.0)
	_slide(_tag, _span(t, 0.15, 0.4), -30.0)
	var slam := _span(t, 0.25, 0.5)
	_title.scale = Vector2.ONE * lerpf(2.4, 1.0, _out(slam))
	_title.modulate.a = minf(slam * 2.0, 1.0)
	_slide(_text, _span(t, 0.45, 0.7), 24.0)
	_text.visible_ratio = _span(t, 0.45, 0.9)
	_stats.position.y = 522 - _lift + maxf(_text.get_line_count(), 1) * 32 + 14
	_stats.set_meta("y", _stats.position.y)
	_slide(_stats, _span(t, 0.6, 0.85), 20.0)
	_hint.modulate.a = _span(t, maxf(0.9, _guard), maxf(0.9, _guard) + 0.3) * (0.65 + 0.35 * sin(t * 4.0))
	_root.queue_redraw()
	_back.queue_redraw()
	_front.queue_redraw()

func _slide(label: Label, x: float, from: float) -> void:
	label.position.y = float(label.get_meta("y")) + from * (1.0 - _out(x))
	label.modulate.a = x

func _draw_shade() -> void:
	_root.draw_rect(Rect2(Vector2.ZERO, _root.size), Color(SHADE, SHADE.a * _span(_time, 0.0, 0.15)))

func _draw_back() -> void:
	var t := _time
	var open_up := _out(_span(t, 0.1, 0.6))
	# Turning rays.
	for i in 14:
		var a := i * TAU / 14.0 + t * 0.25
		var reach := (520.0 if i % 2 == 0 else 380.0) * open_up
		var w := 0.09 if i % 2 == 0 else 0.05
		_back.draw_polygon(PackedVector2Array([_focus, _focus + Vector2.from_angle(a - w) * reach, _focus + Vector2.from_angle(a + w) * reach]),
			PackedColorArray([Color(_accent, 0.3), Color(_accent, 0.0), Color(_accent, 0.0)]))
	var r := 300.0 * open_up * (1.0 + sin(t * 3.0) * 0.04)
	_back.draw_texture_rect(_glow, Rect2(_focus - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(_accent, 0.45))
	# Broken rings turning against each other.
	for i in 3:
		var a := i * TAU / 3.0 + t * 0.6
		_back.draw_arc(_focus, 190.0 * open_up + 1.0, a, a + 1.5, 32, Color(_accent, 0.55), 3.0, true)
		_back.draw_arc(_focus, 208.0 * open_up + 1.0, -a * 0.7, -a * 0.7 + 0.6, 16, Color(_accent, 0.35), 6.0, true)
	# Band behind the words.
	var band := _out(_span(t, 0.2, 0.5))
	var half := 520.0 * band
	var top := 432.0 - _lift
	var bottom := (628.0 if _weapon or _lift > 0.0 else 600.0) - _lift
	var dark := Color(0.02, 0.025, 0.04, 0.6)
	for s in [-1.0, 1.0]:
		var mid := Vector2(640, top)
		var edge := Vector2(640 + s * half, top)
		var down := Vector2(0, bottom - top)
		var knee := mid.lerp(edge, 0.6)
		_back.draw_rect(Rect2(Vector2(minf(mid.x, knee.x), top), Vector2(absf(knee.x - mid.x), down.y)), dark)
		_back.draw_polygon(PackedVector2Array([knee, edge, edge + down, knee + down]), PackedColorArray([dark, Color(dark, 0), Color(dark, 0), dark]))
		for y in [0.0, down.y]:
			_back.draw_polyline_colors(PackedVector2Array([mid + Vector2(0, y), edge + Vector2(0, y)]), PackedColorArray([_accent, Color(_accent, 0)]), 3.0)
		Art.slab(_back, Rect2(640 + s * 200 * band - 60, top - 4, 120, 8), Color(Art.PINK, band))
		Art.slab(_back, Rect2(640 + s * 120 * band - 40, bottom - 3, 80, 6), Color(Art.PINK, band))

func _draw_front() -> void:
	var t := _time - LAND
	if t < 0.0:
		return
	for i in 2:
		var k := _span(t, i * 0.1, 0.55 + i * 0.15)
		if k > 0.0 and k < 1.0:
			_front.draw_arc(_focus, 60.0 + _out(k) * (520.0 - i * 160.0), 0, TAU, 64, Color(_accent.lerp(Color.WHITE, 0.4), 1.0 - k), 14.0 * (1.0 - k) + 1.0, true)
	var burst := _span(t, 0.0, 0.8)
	if burst < 1.0:
		for s in _sparks:
			var dir := Vector2.from_angle(s.x)
			var at := _focus + dir * (80.0 + _out(burst) * s.y)
			_front.draw_line(at, at - dir * s.z * (1.5 - burst), Color(_accent.lerp(Color.WHITE, 0.5 * (1.0 - burst)), 1.0 - burst), 4.0 * (1.0 - burst) + 1.0)
	var flash := 1.0 - _span(t, 0.0, 0.25)
	if flash > 0.0:
		_front.draw_rect(Rect2(-_stage.position, _root.size), Color(1, 1, 1, 0.35 * flash))
	# Embers drifting up.
	for i in 16:
		var s := _sparks[i]
		var life := fmod(t * 0.35 + i * 0.137, 1.0)
		var at := _focus + Vector2(cos(s.x) * 300.0, 160.0 - life * 340.0)
		_front.draw_circle(at, 2.5, Color(_accent, sin(life * PI) * 0.8))
