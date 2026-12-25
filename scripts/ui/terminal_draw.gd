class_name TerminalDraw
extends RefCounted
## Shared unlit metal chassis. Flat panels, hard dark lines, cyan and amber.

const METAL: Color = Color(0.10, 0.11, 0.13, 0.94)
const METAL_INNER: Color = Color(0.07, 0.075, 0.09, 0.96)
const LINE: Color = Color(0.03, 0.032, 0.038, 1)
const SEAM: Color = Color(0.20, 0.22, 0.25, 1)
const CYAN: Color = Color(0.15, 0.95, 0.90, 1)
const AMBER: Color = Color(1.0, 0.72, 0.22, 1)
const DIM: Color = Color(0.42, 0.62, 0.60, 1)
const PINK: Color = Color(0.96, 0.22, 0.48, 1)


const PANEL_TEX: Texture2D = preload("res://assets/ui/terminal_panel.png")

static func panel_style() -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	style.texture = PANEL_TEX
	style.texture_margin_left = 14
	style.texture_margin_top = 14
	style.texture_margin_right = 14
	style.texture_margin_bottom = 14
	style.content_margin_left = 16
	style.content_margin_right = 16
	style.content_margin_top = 16
	style.content_margin_bottom = 14
	style.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	style.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	return style

static func panel(item: CanvasItem, size: Vector2, accent: Color = CYAN) -> void:
	if size.x < 8.0 or size.y < 8.0:
		return
	if PANEL_TEX != null:
		item.draw_style_box(panel_style(), Rect2(Vector2.ZERO, size))
		return
	var r := Rect2(Vector2.ZERO, size)
	item.draw_rect(r, LINE, true)
	item.draw_rect(r.grow(-2.0), Color(0.06, 0.065, 0.075, 0.96), true)
	item.draw_rect(r.grow(-4.0), METAL, true)
	item.draw_rect(Rect2(6.0, 6.0, size.x - 12.0, size.y - 12.0), METAL_INNER, true)
	item.draw_rect(r.grow(-2.0), accent, false, 1.0)
	item.draw_rect(r.grow(-5.0), SEAM, false, 1.0)
	_corners(item, size, accent)
	_rivets(item, size)
	item.draw_rect(Rect2(14.0, 4.0, minf(22.0, size.x - 28.0), 2.0), AMBER, true)
	item.draw_rect(Rect2(size.x - 28.0, 4.0, 12.0, 2.0), accent, true)
	var y: float = 16.0
	while y < size.y - 10.0:
		item.draw_line(Vector2(8.0, y), Vector2(size.x - 8.0, y), Color(0.15, 0.95, 0.90, 0.05), 1.0)
		y += 4.0
	if size.y >= 28.0:
		item.draw_line(Vector2(8.0, 11.0), Vector2(size.x - 8.0, 11.0), SEAM, 1.0)
	if size.y >= 36.0:
		item.draw_line(Vector2(8.0, size.y - 8.0), Vector2(size.x - 8.0, size.y - 8.0), SEAM, 1.0)


static func plate(item: CanvasItem, rect: Rect2, fill: Color, edge: Color = LINE) -> void:
	item.draw_rect(rect, edge, true)
	item.draw_rect(rect.grow(-1.0), fill, true)


static func button_box(fill: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(2)
	style.set_corner_radius_all(0)
	style.content_margin_left = 16
	style.content_margin_right = 16
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	return style


static func apply_button(button: Button, font: Font, size: int = 16) -> void:
	button.add_theme_font_override("font", font)
	button.add_theme_font_size_override("font_size", size)
	button.add_theme_color_override("font_color", CYAN)
	button.add_theme_color_override("font_hover_color", AMBER)
	button.add_theme_color_override("font_pressed_color", AMBER)
	button.add_theme_color_override("font_focus_color", AMBER)
	button.add_theme_stylebox_override("normal", button_box(METAL_INNER, SEAM))
	button.add_theme_stylebox_override("hover", button_box(METAL, CYAN))
	button.add_theme_stylebox_override("pressed", button_box(METAL, AMBER))
	button.add_theme_stylebox_override("focus", button_box(METAL, CYAN))
	button.add_theme_stylebox_override("disabled", button_box(METAL_INNER, Color(0.22, 0.24, 0.26, 0.8)))


static func _corners(item: CanvasItem, size: Vector2, accent: Color) -> void:
	var t: float = 8.0
	var w: float = 2.0
	item.draw_rect(Rect2(1.0, 1.0, t, w), accent, true)
	item.draw_rect(Rect2(1.0, 1.0, w, t), accent, true)
	item.draw_rect(Rect2(size.x - 1.0 - t, 1.0, t, w), accent, true)
	item.draw_rect(Rect2(size.x - 3.0, 1.0, w, t), accent, true)
	item.draw_rect(Rect2(1.0, size.y - 3.0, t, w), accent, true)
	item.draw_rect(Rect2(1.0, size.y - 1.0 - t, w, t), accent, true)
	item.draw_rect(Rect2(size.x - 1.0 - t, size.y - 3.0, t, w), accent, true)
	item.draw_rect(Rect2(size.x - 3.0, size.y - 1.0 - t, w, t), accent, true)


static func _rivets(item: CanvasItem, size: Vector2) -> void:
	item.draw_rect(Rect2(7.0, 7.0, 3.0, 3.0), LINE, true)
	item.draw_rect(Rect2(size.x - 10.0, 7.0, 3.0, 3.0), LINE, true)
	item.draw_rect(Rect2(7.0, size.y - 10.0, 3.0, 3.0), LINE, true)
	item.draw_rect(Rect2(size.x - 10.0, size.y - 10.0, 3.0, 3.0), LINE, true)
