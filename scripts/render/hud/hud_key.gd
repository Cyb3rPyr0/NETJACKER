extends PanelContainer
## A drawn key that shows what an action is bound to right now. Used by every on-screen button prompt.

const Art := preload("res://scripts/render/hud/hud_art.gd")
const FACE := Color(0.17, 0.17, 0.23)
const EDGE := Color(0.045, 0.045, 0.075)

## On a touch screen every prompt asks for a tap.
static var touch: bool = false

var _label: Label

func _init(size_of_text: int = 17) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var face := StyleBoxFlat.new()
	face.bg_color = FACE
	face.border_color = EDGE
	face.set_border_width_all(2)
	face.border_width_bottom = 5
	face.set_corner_radius_all(6)
	face.content_margin_left = 9.0
	face.content_margin_right = 9.0
	face.content_margin_top = 3.0
	face.content_margin_bottom = 6.0
	add_theme_stylebox_override("panel", face)
	_label = Art.label("", size_of_text, Art.CYAN, true)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.custom_minimum_size.x = size_of_text * 0.8
	add_child(_label)

func show_action(action: String, pad: bool = false) -> void:
	_label.text = "TAP" if touch else KeyBinds.text(KeyBinds.bound(action, pad))

func shown() -> String:
	return _label.text
