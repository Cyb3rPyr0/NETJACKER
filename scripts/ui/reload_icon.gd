extends Control
## Small reload badge. The ring fills clockwise as `progress` goes from 0 to 1.

const ICON_SIZE: Vector2 = Vector2(22, 22)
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
	var scale: float = minf(size.x, size.y) / 52.0
	var center: Vector2 = size * 0.5
	var radius: float = minf(size.x, size.y) * 0.5 - 1.5
	draw_circle(center, radius, BACK)
	draw_arc(center, radius, 0.0, TAU, 32, RING, maxf(1.4, 3.0 * scale), true)
	if progress > 0.001:
		draw_arc(center, radius, -PI * 0.5, -PI * 0.5 + TAU * progress, 32, FILL, maxf(1.6, 3.5 * scale), true)
	_draw_bullet(center + Vector2(-2, 1) * scale, scale)
	_draw_plus(center + Vector2(11, -9) * scale, scale)


func _draw_bullet(origin: Vector2, scale: float) -> void:
	draw_rect(Rect2(origin + Vector2(-3, -2) * scale, Vector2(8, 10) * scale), MARK, true)
	draw_colored_polygon(
		PackedVector2Array([
			origin + Vector2(-3, -2) * scale,
			origin + Vector2(5, -2) * scale,
			origin + Vector2(1, -8) * scale,
		]),
		MARK
	)


func _draw_plus(origin: Vector2, scale: float) -> void:
	draw_rect(Rect2(origin + Vector2(-1, -4) * scale, Vector2(2, 8) * scale), MARK, true)
	draw_rect(Rect2(origin + Vector2(-4, -1) * scale, Vector2(8, 2) * scale), MARK, true)
