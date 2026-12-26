extends Control
## Small reload badge. The ring fills clockwise as `progress` goes from 0 to 1.

const ICON_SIZE: Vector2 = Vector2(22, 22)
const RING: Color = Color(0.15, 0.95, 0.90, 0.35)
const FILL: Color = Color(0.15, 0.95, 0.90, 1.0)
const MARK: Color = Color(1.0, 0.72, 0.22, 1.0)
const BACK: Color = Color(0.04, 0.05, 0.07, 0.88)
const LINE: Color = Color(0.03, 0.032, 0.038, 1.0)

var progress: float = 0.0:
	set(value):
		progress = clampf(value, 0.0, 1.0)
		queue_redraw()


func _init() -> void:
	custom_minimum_size = ICON_SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var scale: float = minf(size.x, size.y) / 52.0
	var center: Vector2 = size * 0.5
	var radius: float = minf(size.x, size.y) * 0.5 - 1.5
	draw_circle(center, radius + 1.0, LINE)
	draw_circle(center, radius, BACK)
	draw_arc(center, radius, 0.0, TAU, 32, RING, maxf(1.4, 3.0 * scale), true)
	if progress > 0.001:
		draw_arc(center, radius, -PI * 0.5, -PI * 0.5 + TAU * progress, 32, FILL, maxf(1.6, 3.5 * scale), true)
	_draw_bullet(center + Vector2(-1, 1))
	_draw_plus(center + Vector2(4, -3))


func _draw_bullet(origin: Vector2) -> void:
	draw_rect(Rect2(origin + Vector2(-2, -1), Vector2(4, 6)), MARK, true)
	draw_colored_polygon(
		PackedVector2Array([
			origin + Vector2(-2, -1),
			origin + Vector2(2, -1),
			origin + Vector2(0, -4),
		]),
		MARK
	)


func _draw_plus(origin: Vector2) -> void:
	draw_rect(Rect2(origin + Vector2(-1, -3), Vector2(2, 6)), MARK, true)
	draw_rect(Rect2(origin + Vector2(-3, -1), Vector2(6, 2)), MARK, true)
