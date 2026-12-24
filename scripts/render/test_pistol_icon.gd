extends Control
## Side-view pistol, same dark slide and short barrel Jack holds.

const ICON: Vector2 = Vector2(46, 28)
const METAL: Color = Color(0.42, 0.45, 0.5, 1)
const DARK: Color = Color(0.12, 0.13, 0.16, 1)
const EDGE: Color = Color(0.72, 0.78, 0.84, 1)
const SIGHT: Color = Color(0.0, 0.9, 1.0, 1)

func _init() -> void:
	custom_minimum_size = ICON
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
	draw_rect(Rect2(2, 6, 30, 8), DARK)
	draw_rect(Rect2(3, 7, 28, 6), METAL)
	draw_rect(Rect2(30, 8, 12, 4), DARK)
	draw_rect(Rect2(31, 9, 10, 2), METAL)
	draw_rect(Rect2(8, 13, 8, 12), DARK)
	draw_rect(Rect2(9, 14, 6, 10), METAL)
	draw_rect(Rect2(16, 14, 7, 3), DARK)
	draw_rect(Rect2(6, 5, 4, 2), EDGE)
	draw_circle(Vector2(34, 8), 1.6, SIGHT)
