extends Button
## Pause-menu button. The one in focus or under the mouse lights its lamp and turns pink.

const Art := preload("res://scripts/render/hud/hud_art.gd")

var _back := Control.new()

func _init(label: String = "") -> void:
	text = label
	custom_minimum_size = Vector2(300, 54)
	add_theme_font_override("font", Art.FONT_BOLD)
	add_theme_font_size_override("font_size", 18)
	for state in ["font_color", "font_hover_pressed_color"]:
		add_theme_color_override(state, Art.PALE)
	for state in ["font_hover_color", "font_focus_color", "font_pressed_color"]:
		add_theme_color_override(state, Art.PINK)
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		add_theme_stylebox_override(state, Art.padding(34.0, 8.0, 12.0))
	_back.show_behind_parent = true
	_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_back.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_back.set_anchors_preset(Control.PRESET_FULL_RECT)
	_back.draw.connect(_draw_back)
	add_child(_back)
	mouse_entered.connect(grab_focus)
	for change in [focus_entered, focus_exited, mouse_exited, button_down, button_up]:
		(change as Signal).connect(_back.queue_redraw)

func _draw_back() -> void:
	var lit: bool = has_focus() or is_hovered()
	Art.slices(_back, Art.PLATE_FOCUS if lit else Art.PLATE, Art.PLATE_AREA, Art.PLATE_EDGE, Rect2(Vector2.ZERO, _back.size))
