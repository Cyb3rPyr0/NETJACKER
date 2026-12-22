extends Control
## Small reload badge. The ring fills clockwise as `progress` goes from 0 to 1.

const ICON_SIZE: Vector2 = Vector2(52, 52)
const RING: Color = Color(0.82, 0.86, 0.9, 0.35)
const FILL: Color = Color(0.92, 0.95, 0.98, 1.0)
const MARK: Color = Color(0.95, 0.97, 1.0, 1.0)
const BACK: Color = Color(0.04, 0.05, 0.08, 0.72)

var progress: float = 0.0:
	set(value):
		progress = clampf(value, 0.0, 1.0)
		queue_redraw()


func _init() -> void:
	custom_minimum_size = ICON_SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var center: Vector2 = size * 0.5
	var radius: float = minf(size.x, size.y) * 0.5 - 3.0
	draw_circle(center, radius, BACK)
	draw_arc(center, radius, 0.0, TAU, 48, RING, 3.0, true)
	if progress > 0.001:
		draw_arc(center, radius, -PI * 0.5, -PI * 0.5 + TAU * progress, 48, FILL, 3.5, true)
	_draw_bullet(center + Vector2(-2, 1))
	_draw_plus(center + Vector2(11, -9))


func _draw_bullet(origin: Vector2) -> void:
	draw_rect(Rect2(origin + Vector2(-3, -2), Vector2(8, 10)), MARK, true)
	draw_colored_polygon(
		PackedVector2Array([
			origin + Vector2(-3, -2),
			origin + Vector2(5, -2),
			origin + Vector2(1, -8),
		]),
		MARK
	)


func _draw_plus(origin: Vector2) -> void:
	draw_rect(Rect2(origin + Vector2(-1, -4), Vector2(2, 8)), MARK, true)
	draw_rect(Rect2(origin + Vector2(-4, -1), Vector2(8, 2)), MARK, true)
