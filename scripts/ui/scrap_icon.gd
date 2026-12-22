extends Control
## Small gold hexagon, matching the scrap pickup.

const ICON_SIZE: Vector2 = Vector2(22, 22)
const GOLD: Color = Color(1.0, 0.8, 0.15)
const GOLD_LIGHT: Color = Color(1.0, 0.93, 0.5)
const GOLD_DARK: Color = Color(0.62, 0.42, 0.05)
const SHADOW: Color = Color(0, 0, 0, 0.9)


func _init() -> void:
	custom_minimum_size = ICON_SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var center: Vector2 = ICON_SIZE * 0.5
	var outer: PackedVector2Array = _hexagon(center, ICON_SIZE.x * 0.5 - 2.0)
	var inner: PackedVector2Array = _hexagon(center, ICON_SIZE.x * 0.5 - 7.0)
	var outer_closed: PackedVector2Array = outer.duplicate()
	outer_closed.append(outer[0])
	draw_polyline(outer_closed, SHADOW, 5.0)
	draw_colored_polygon(outer, GOLD)
	draw_colored_polygon(inner, GOLD_DARK)
	var inner_closed: PackedVector2Array = inner.duplicate()
	inner_closed.append(inner[0])
	draw_polyline(inner_closed, GOLD_LIGHT, 1.5)
	draw_polyline(outer_closed, GOLD_LIGHT, 1.5)


func _hexagon(center: Vector2, radius: float) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for i: int in 6:
		var angle: float = TAU * float(i) / 6.0
		points.append(center + Vector2(cos(angle), sin(angle)) * radius)
	return points
