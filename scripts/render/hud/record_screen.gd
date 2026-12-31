extends CanvasLayer
## Shared frame for the archive and armoury screens: pauses the game and builds plain controls.

signal closed

const Art := preload("res://scripts/render/hud/hud_art.gd")
const HudButton := preload("res://scripts/render/hud/hud_button.gd")
const Sfx := preload("res://scripts/render/test_sfx.gd")
const Sheet := preload("res://scripts/render/hud/character_sheet.gd")
const Records := preload("res://scripts/autoload/run_records.gd")
const Stats := preload("res://scripts/autoload/run_stats.gd")
const HELD: Array[String] = ["shoot", "reload", "dodge", "interact", "ability"]
const LEAVE := 0.12
const GOOD := Color(0.45, 0.9, 0.55)

var touch := false
var root := Control.new()
var sheet: Sheet
var page := VBoxContainer.new()
var _guard := 0.0
var _leaving := -1.0
var _pauses := true

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 45
	visible = false
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	root.draw.connect(func() -> void:
		root.draw_rect(Rect2(Vector2.ZERO, root.size), Color(Art.SHADE, 0.93))
		Art.brackets(root, Rect2(Vector2.ZERO, root.size).grow(-12), 28, Color(Art.CYAN, 0.5), 3.0))
	add_child(root)
	var frame := Control.new()
	frame.set_anchors_preset(Control.PRESET_CENTER)
	frame.offset_left = -640
	frame.offset_right = 640
	frame.offset_top = -360
	frame.offset_bottom = 360
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(frame)
	sheet = Sheet.new()
	sheet.bare = true
	sheet.color = Color(0, 0, 0, 0)
	sheet.offset_left = 14
	sheet.offset_right = 14 + Sheet.WIDTH
	sheet.offset_top = 10
	frame.add_child(sheet)
	sheet.hide_sheet()
	page.position = Vector2(446, 22)
	page.size = Vector2(800, 676)
	page.add_theme_constant_override("separation", 8)
	frame.add_child(page)

func is_open() -> bool:
	return visible

func _open(guard := 0.25, pauses := true) -> void:
	_guard = guard
	_leaving = -1.0
	_pauses = pauses
	root.modulate.a = 0.0
	visible = true
	if pauses:
		get_tree().paused = true
	Sfx.cue(self, "ui-open", -6.0, 1.0, 0.0)

func leave() -> void:
	if visible and _leaving < 0.0:
		_leaving = 0.0
		Sfx.cue(self, "ui-close", -6.0, 1.0, 0.0)

func close() -> void:
	if not visible:
		return
	visible = false
	_leaving = -1.0
	sheet.hide_sheet()
	_empty(page)
	for action in HELD:
		Input.action_release(action)
	if _pauses:
		get_tree().paused = false
	closed.emit()

func _process(delta: float) -> void:
	if not visible:
		return
	_guard -= delta
	if _leaving >= 0.0:
		_leaving += delta
		root.modulate.a = maxf(1.0 - _leaving / LEAVE, 0.0)
		if _leaving >= LEAVE:
			close()
	else:
		root.modulate.a = minf(root.modulate.a + delta / 0.18, 1.0)

func _input(event: InputEvent) -> void:
	if not visible:
		return
	var press := (event is InputEventKey or event is InputEventJoypadButton or event is InputEventMouseButton) and event.is_pressed()
	if press and (_guard > 0.0 or _leaving >= 0.0):
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_back()

func _back() -> void:
	leave()

func _empty(box: Node) -> void:
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()

func _button(text: String, callback: Callable, size_of_text := 21, wide := 0.0) -> Button:
	var b := HudButton.new(text, "sides", size_of_text)
	b.custom_minimum_size = Vector2(wide, 52 if touch else 38)
	b.add_theme_color_override("font_disabled_color", Color(Art.DIM, 0.35))
	b.pressed.connect(func() -> void: Sfx.play(self, Sfx.MENU, "MenuSfx"))
	b.pressed.connect(callback)
	return b

func _tab(text: String, on: bool, callback: Callable) -> Button:
	var b := _button(text, callback, 19)
	b.add_theme_color_override("font_color", Art.CYAN if on else Color(Art.DIM, 0.65))
	if on:
		b.draw.connect(func() -> void: Art.slab(b, Rect2(24, b.size.y - 3, b.size.x - 48, 4), Art.CYAN))
	return b

func _row(parent: Control, gap := 8, centre := false) -> HBoxContainer:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", gap)
	if centre:
		r.alignment = BoxContainer.ALIGNMENT_CENTER
	parent.add_child(r)
	return r

func _col(parent: Control, gap := 4, wide := 0.0) -> VBoxContainer:
	var c := VBoxContainer.new()
	c.add_theme_constant_override("separation", gap)
	c.custom_minimum_size.x = wide
	if wide <= 0.0:
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(c)
	return c

func _scroll(parent: Control) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var grip := StyleBoxFlat.new()
	grip.bg_color = Color(Art.CYAN, 0.6)
	grip.content_margin_left = 5
	for state in ["grabber", "grabber_highlight", "grabber_pressed"]:
		scroll.get_v_scroll_bar().add_theme_stylebox_override(state, grip)
	scroll.get_v_scroll_bar().add_theme_stylebox_override("scroll", Art.padding(2.5, 0, 0))
	parent.add_child(scroll)
	var list := _col(scroll, 2)
	return list

func _grow(parent: Control) -> void:
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(gap)

func _fact(box: Control, text: String, value: String, tint := Art.PALE, px := 15) -> void:
	var r := _row(box, 6)
	var name_label := Art.label(text, px, Art.DIM)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(name_label)
	r.add_child(Art.slant(value, px + 2, tint))
	Art.ruled(r)

func _note(box: Control, text: String, tint := Art.DIM, px := 16) -> Label:
	var l := Art.label(text, px, tint)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 200
	box.add_child(l)
	return l

func _section(box: Control, text: String) -> void:
	var l := Art.section(text, 17)
	l.custom_minimum_size.y = 28
	box.add_child(l)

## A bare button that draws itself.
func _bare(size_of: Vector2) -> Button:
	var b := Button.new()
	b.custom_minimum_size = size_of
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
		b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	b.pressed.connect(func() -> void: Sfx.play(self, Sfx.MENU, "MenuSfx"))
	return b

## One entry of a list: a heading, a line under it and a mark on the right.
func _entry(head: String, tint: Color, under: String, mark := "", mark_tint := Art.CYAN) -> Button:
	var b := _bare(Vector2(0, 60 if touch else 50))
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.draw.connect(func() -> void:
		var box := Rect2(Vector2.ZERO, b.size - Vector2(8, 0))
		var lit: bool = b.get_meta("lit", false)
		if lit:
			Art.fade(b, Vector2.ZERO, box.size, Color(Art.PINK, 0.3))
			Art.slab(b, Rect2(0, 4, 9, box.size.y - 8), Art.PINK, 0.0, 4.0)
		if b.has_focus():
			Art.brackets(b, box.grow(-1), 10, Art.PALE, 2.0)
		b.draw_rect(Rect2(0, box.size.y - 1, box.size.x, 1), Color(Art.DIM, 0.16))
		var mid := box.size.y * 0.5
		_write(b, Vector2(18, mid - 2), head, 18, tint, Art.FONT_SLANT)
		_write(b, Vector2(18, mid + 17), under, 13, Art.DIM, Art.FONT)
		if mark != "":
			var w := Art.FONT_SLANT.get_string_size(mark, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
			_write(b, Vector2(box.size.x - w - 8, mid - 3), mark, 13, mark_tint, Art.FONT_SLANT))
	return b

func _write(on: CanvasItem, at: Vector2, text: String, px: int, tint: Color, font: Font) -> void:
	on.draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 6, Art.INK)
	on.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, tint)

static func tint_of(record: Dictionary) -> Color:
	return Art.GOLD if Records.won(record) else (Art.CYAN if Records.extracted(record) else Art.PINK)

static func figure(record: Dictionary, key: String) -> String:
	var v := Records.count(record, key)
	return ("%.1f" % (v * 0.5)).trim_suffix(".0") if key == "damage" else str(int(v))

static func where(record: Dictionary) -> String:
	if Records.won(record):
		return "CLEARED ALL %d FLOORS" % int(record.get("floor_count", 9))
	var fell := str(record.get("fell", ""))
	return "%s  %s%s" % [Records.floor_text(record), Records.last_floor(record), "  /  " + fell if fell != "" else ""]
