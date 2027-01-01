extends Control
## Small mark for the Burst form currently equipped.

var form: String = ""

func _init() -> void:
	custom_minimum_size = Vector2(22, 22)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func set_form(next: String) -> void:
	if form == next:
		return
	form = next
	queue_redraw()

func _draw() -> void:
	var c := Vector2(11, 11)
	var ink := Color(0.05, 0.06, 0.08)
	var tone := Color(0.25, 0.95, 1.0)
	match form:
		"laser":
			tone = Color(1.0, 0.35, 0.3)
			draw_line(c + Vector2(-8, 6), c + Vector2(8, -6), ink, 5.0)
			draw_line(c + Vector2(-8, 6), c + Vector2(8, -6), tone, 2.5)
		"ghost":
			tone = Color(0.45, 0.7, 1.0)
			draw_circle(c, 7.0, ink)
			draw_arc(c, 7.0, 0.0, TAU, 16, tone, 2.0)
		"freeze":
			tone = Color(0.55, 0.85, 1.0)
			draw_line(c + Vector2(0, -8), c + Vector2(0, 8), tone, 2.0)
			draw_line(c + Vector2(-7, -4), c + Vector2(7, 4), tone, 2.0)
			draw_line(c + Vector2(-7, 4), c + Vector2(7, -4), tone, 2.0)
		"pull":
			tone = Color(0.75, 0.5, 1.0)
			draw_line(c + Vector2(-8, 0), c + Vector2(-2, 0), tone, 2.0)
			draw_line(c + Vector2(8, 0), c + Vector2(2, 0), tone, 2.0)
			draw_circle(c, 3.0, tone)
		"mine":
			tone = Color(1.0, 0.72, 0.28)
			draw_arc(c, 7.0, 0.0, TAU, 16, tone, 2.0)
			draw_circle(c, 2.5, tone)
		_:
			draw_arc(c, 7.0, 0.0, TAU, 18, tone, 2.0)
