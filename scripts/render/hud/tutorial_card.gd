extends CanvasLayer
## The tutorial's instructions. A card at the top explains the step in hand and counts the steps.

const Art := preload("res://scripts/render/hud/hud_art.gd")
const Sfx := preload("res://scripts/render/test_sfx.gd")
const HudKey := preload("res://scripts/render/hud/hud_key.gd")

## Steps in the whole tutorial, for the counter.
var total := 1
var _panel := Control.new()
var _title := Label.new()
var _text := Label.new()
var _count := Label.new()
var _key := HudKey.new()
var _skip := Label.new()
var _wide := 640.0

func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.draw.connect(_draw_panel)
	root.add_child(_panel)
	_title.add_theme_font_override("font", Art.FONT_SLANT)
	_title.add_theme_font_size_override("font_size", 30)
	_title.add_theme_color_override("font_color", Art.GOLD)
	_text.add_theme_font_override("font", Art.FONT_BOLD)
	_text.add_theme_font_size_override("font_size", 19)
	_text.add_theme_color_override("font_color", Art.PALE)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_count.add_theme_font_override("font", Art.FONT_BOLD)
	_count.add_theme_font_size_override("font_size", 15)
	_count.add_theme_color_override("font_color", Art.DIM)
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_skip.add_theme_font_override("font", Art.FONT_BOLD)
	_skip.add_theme_font_size_override("font_size", 14)
	_skip.add_theme_color_override("font_color", Art.DIM)
	_skip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for label: Label in [_title, _text, _count, _skip]:
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_panel.add_child(label)
	_panel.add_child(_key)
	get_viewport().size_changed.connect(_place)
	_place()

## Shows step `index`, counted from 0. `action` is the input to press, or empty.
func show_step(index: int, title: String, text: String, action: String, touch: bool) -> void:
	_title.text = title
	_text.text = text
	_count.text = "%d / %d" % [index + 1, total]
	_key.visible = action != ""
	if _key.visible:
		_key.show_action(action)
	_skip.text = "TAP HERE TO SKIP THE TUTORIAL" if touch else "ESC  SKIP TUTORIAL"
	_skip.offset_top = 0
	_place()
	_panel.modulate.a = 0.0
	_panel.position.y = -12.0
	var tween := create_tween().set_parallel()
	tween.tween_property(_panel, "modulate:a", 1.0, 0.2)
	tween.tween_property(_panel, "position:y", 0.0, 0.2)
	Sfx.cue(self, "prompt", -7.0, 1.0, 0.0)

signal skip_requested

## True when a screen point is on the skip line.
func skip_hit(at: Vector2) -> bool:
	return visible and _skip.get_global_rect().grow(14.0).has_point(at)

func _input(event: InputEvent) -> void:
	if not visible:
		return
	var at := Vector2.ZERO
	var pressed := false
	if event is InputEventScreenTouch and event.pressed:
		at = event.position
		pressed = true
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		at = event.position
		pressed = true
	if pressed and skip_hit(at):
		get_viewport().set_input_as_handled()
		skip_requested.emit()

func _place() -> void:
	var view := get_viewport().get_visible_rect().size
	_wide = minf(640.0, view.x - 40.0)
	_panel.size = Vector2(_wide, 150)
	_panel.position.x = (view.x - _wide) * 0.5
	var left := 22.0 + (46.0 if _key.visible else 0.0)
	_key.position = Vector2(22, 20)
	_key.size = Vector2(38, 38)
	_title.position = Vector2(left, 14)
	_title.size = Vector2(_wide - left - 100, 40)
	_count.position = Vector2(_wide - 110, 24)
	_count.size = Vector2(88, 22)
	_text.position = Vector2(22, 58)
	_text.size = Vector2(_wide - 44, 56)
	_text.reset_size()
	var tall := 58.0 + maxf(_text.size.y, 26.0) + 12.0
	_panel.size.y = tall
	_skip.position = Vector2(0, tall + 6)
	_skip.size = Vector2(_wide, 20)
	_panel.queue_redraw()

func _draw_panel() -> void:
	var box := Rect2(Vector2.ZERO, _panel.size)
	_panel.draw_colored_polygon(Art.cut(box, 12), Color(Art.INK, 0.9))
	Art.ring(_panel, Art.cut(box, 12), Color(Art.CYAN, 0.7), 2.0)
	Art.brackets(_panel, box.grow(-4), 14, Art.PINK, 2.5)
