class_name MenuStyle
extends RefCounted
## Shared menu lettering and the rounded bordered button from the reference sheet.
## Uses Inter, a clean sans. The rejected brush title font is not used here.

const FONT: FontFile = preload("res://assets/fonts/menu.ttf")
const FONT_BOLD: FontFile = preload("res://assets/fonts/menu_bold.ttf")
const TEXT: Color = Color(0.94, 0.94, 0.96, 1.0)
const TEXT_HOT: Color = Color(1.0, 0.28, 0.62, 1.0)
const TEXT_DIM: Color = Color(0.72, 0.74, 0.78, 1.0)
const FILL: Color = Color(0.07, 0.07, 0.09, 0.94)
const FILL_HOT: Color = Color(0.12, 0.08, 0.11, 0.96)
const BORDER: Color = Color(0.86, 0.86, 0.9, 0.95)
const BORDER_HOT: Color = Color(1.0, 0.45, 0.72, 1.0)


static func apply_label(label: Label, size: int, color: Color = TEXT, bold: bool = false) -> void:
	label.add_theme_font_override("font", FONT_BOLD if bold else FONT)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	label.add_theme_constant_override("outline_size", 4)


static func apply_button(button: Button, size: int = 22) -> void:
	button.add_theme_font_override("font", FONT)
	button.add_theme_font_size_override("font_size", size)
	button.add_theme_color_override("font_color", TEXT)
	button.add_theme_color_override("font_hover_color", TEXT_HOT)
	button.add_theme_color_override("font_pressed_color", TEXT_HOT)
	button.add_theme_color_override("font_focus_color", TEXT_HOT)
	button.add_theme_stylebox_override("normal", _box(FILL, BORDER))
	button.add_theme_stylebox_override("hover", _box(FILL_HOT, BORDER_HOT))
	button.add_theme_stylebox_override("pressed", _box(FILL_HOT, BORDER_HOT))
	button.add_theme_stylebox_override("focus", _box(FILL_HOT, BORDER_HOT))
	button.add_theme_stylebox_override("disabled", _box(FILL, Color(0.4, 0.4, 0.44, 0.7)))


static func _box(fill: Color, border: Color) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(2)
	style.set_corner_radius_all(18)
	style.content_margin_left = 28
	style.content_margin_right = 28
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	return style
