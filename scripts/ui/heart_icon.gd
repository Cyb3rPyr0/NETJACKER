extends Control
## One heart, drawn with polygons. `state` is 0 = empty, 1 = half, 2 = full.

enum State { EMPTY, HALF, FULL }

const HEART_SIZE: Vector2 = Vector2(30, 27)
const POINT_COUNT: int = 40
const FILL: Color = Color(0.96, 0.22, 0.48)
const EMPTY_FILL: Color = Color(0.10, 0.08, 0.10, 0.95)
const OUTLINE: Color = Color(0.03, 0.032, 0.038)
const RIM: Color = Color(0.72, 0.28, 0.42)

var state: State = State.EMPTY:
	set(value):
		state = value
		queue_redraw()

var _points: PackedVector2Array = PackedVector2Array()


func _init() -> void:
	custom_minimum_size = HEART_SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_points = _build_points()


func _draw() -> void:
	var closed: PackedVector2Array = _points.duplicate()
	closed.append(_points[0])
	draw_polyline(closed, OUTLINE, 4.0)
	draw_colored_polygon(_points, FILL if state == State.FULL else EMPTY_FILL)
	if state == State.HALF:
		var left_half: PackedVector2Array = PackedVector2Array([
			Vector2(-2, -2), Vector2(HEART_SIZE.x * 0.5, -2),
			Vector2(HEART_SIZE.x * 0.5, HEART_SIZE.y + 2), Vector2(-2, HEART_SIZE.y + 2)])
		for piece: PackedVector2Array in Geometry2D.intersect_polygons(_points, left_half):
			draw_colored_polygon(piece, FILL)
	draw_polyline(closed, RIM if state != State.EMPTY else Color(0.28, 0.22, 0.24), 1.5)


## Classic parametric heart curve, scaled to fit HEART_SIZE (leaving room for the outline).
func _build_points() -> PackedVector2Array:
	var raw: PackedVector2Array = PackedVector2Array()
	for i: int in POINT_COUNT:
		var t: float = TAU * float(i) / float(POINT_COUNT)
		var x: float = 16.0 * pow(sin(t), 3.0)
		var y: float = 13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t)
		raw.append(Vector2(x, -y))
	var min_p: Vector2 = raw[0]
	var max_p: Vector2 = raw[0]
	for p: Vector2 in raw:
		min_p = min_p.min(p)
		max_p = max_p.max(p)
	var inner: Vector2 = HEART_SIZE - Vector2(4, 4)
	var scale_xy: Vector2 = inner / (max_p - min_p)
	var result: PackedVector2Array = PackedVector2Array()
	for p: Vector2 in raw:
		result.append((p - min_p) * scale_xy + Vector2(2, 2))
	return result
