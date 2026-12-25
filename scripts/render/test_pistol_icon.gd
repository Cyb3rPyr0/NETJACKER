extends Control
## Side-view pistol, same dark slide and short barrel Jack holds.

const ICON: Vector2 = Vector2(46, 28)
const METAL: Color = Color(0.38, 0.40, 0.44, 1)
const DARK: Color = Color(0.08, 0.085, 0.10, 1)
const EDGE: Color = Color(0.55, 0.58, 0.62, 1)
const SIGHT: Color = Color(0.15, 0.95, 0.90, 1)

var weapon_id: String = "pistol"

func _init() -> void:
	custom_minimum_size = ICON
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func set_weapon(id: String) -> void:
	weapon_id = id
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(0, 0, ICON.x, ICON.y), Color(0.07, 0.075, 0.09, 1))
	draw_rect(Rect2(0, 0, ICON.x, ICON.y), DARK, false, 1.0)
	if weapon_id == "repeater":
		_repeater()
	elif weapon_id == "rivet":
		_rivet()
	elif weapon_id == "arc_blade":
		_blade()
	else:
		_pistol()

func _pistol() -> void:
	draw_rect(Rect2(2, 6, 30, 8), DARK)
	draw_rect(Rect2(3, 7, 28, 6), METAL)
	draw_rect(Rect2(30, 8, 12, 4), DARK)
	draw_rect(Rect2(31, 9, 10, 2), METAL)
	draw_rect(Rect2(8, 13, 8, 12), DARK)
	draw_rect(Rect2(9, 14, 6, 10), METAL)
	draw_rect(Rect2(16, 14, 7, 3), DARK)
	draw_rect(Rect2(6, 5, 4, 2), EDGE)
	draw_circle(Vector2(34, 8), 1.6, SIGHT)

func _repeater() -> void:
	draw_rect(Rect2(1, 7, 34, 7), DARK)
	draw_rect(Rect2(2, 8, 32, 5), METAL)
	draw_rect(Rect2(34, 8, 10, 4), DARK)
	draw_rect(Rect2(10, 13, 7, 12), DARK)
	draw_rect(Rect2(11, 14, 5, 10), METAL)
	draw_rect(Rect2(18, 13, 10, 5), DARK)
	draw_circle(Vector2(30, 7), 1.6, SIGHT)

func _blade() -> void:
	draw_rect(Rect2(4, 12, 28, 4), DARK)
	draw_rect(Rect2(5, 13, 26, 2), METAL)
	draw_colored_polygon(PackedVector2Array([Vector2(30, 10), Vector2(44, 14), Vector2(30, 18)]), EDGE)
	draw_rect(Rect2(2, 10, 6, 8), DARK)
	draw_rect(Rect2(3, 11, 4, 6), SIGHT)


func _rivet() -> void:
	draw_rect(Rect2(2, 5, 24, 10), DARK)
	draw_rect(Rect2(3, 6, 22, 8), METAL)
	draw_rect(Rect2(24, 7, 18, 5), DARK)
	draw_rect(Rect2(25, 8, 16, 3), METAL)
	draw_rect(Rect2(7, 14, 8, 12), DARK)
	draw_rect(Rect2(8, 15, 6, 10), METAL)
	draw_circle(Vector2(38, 7), 1.6, SIGHT)
