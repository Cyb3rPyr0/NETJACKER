extends PanelContainer
## A drawn key that shows what an action is bound to right now. Used by every on-screen button prompt.

const Art := preload("res://scripts/render/hud/hud_art.gd")

## On a touch screen every prompt asks for a tap.
static var touch: bool = false

var _label: Label

func _init(size_of_text: int = 17) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	add_theme_stylebox_override("panel", Art.padding(10.0, 3.0, 5.0))
	_label = Art.label("", size_of_text, Art.INK, true)
	_label.add_theme_constant_override("outline_size", 0)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.custom_minimum_size.x = size_of_text * 0.8
	add_child(_label)

func _draw() -> void:
	var box := Rect2(Vector2.ZERO, size)
	draw_colored_polygon(Art.cut(box.grow(2.0), 7.0), Art.INK)
	draw_colored_polygon(Art.cut(box, 6.0), Art.CYAN.darkened(0.45))
	draw_colored_polygon(Art.cut(Rect2(box.position, box.size - Vector2(0, 3)), 6.0), Art.CYAN)

func show_action(action: String, pad: bool = false) -> void:
	_label.text = "TAP" if touch else KeyBinds.text(KeyBinds.bound(action, pad))

func shown() -> String:
	return _label.text
