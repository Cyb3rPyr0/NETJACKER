extends Control
## One dodge charge. READY = filled circle, REFRESHING = clockwise pie by `progress`, EMPTY = outline.

enum State { EMPTY, REFRESHING, READY }

const PIP_SIZE: Vector2 = Vector2(30, 30)
const ARC_POINTS: int = 48
const CYAN: Color = Color(0.0, 0.9, 1.0)
const DIM_CYAN: Color = Color(0.0, 0.9, 1.0, 0.45)
const BACKDROP: Color = Color(0.03, 0.06, 0.1, 0.9)

var state: State = State.EMPTY:
	set(value):
		state = value
		queue_redraw()
var progress: float = 0.0:
	set(value):
		progress = clampf(value, 0.0, 1.0)
		queue_redraw()


func _init() -> void:
	custom_minimum_size = PIP_SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var center: Vector2 = PIP_SIZE * 0.5
	var radius: float = PIP_SIZE.x * 0.5 - 2.0
	draw_circle(center, radius, BACKDROP)
	match state:
		State.READY:
			draw_circle(center, radius, CYAN)
			draw_arc(center, radius, 0.0, TAU, ARC_POINTS, Color.WHITE, 2.0, true)
		State.REFRESHING:
			if progress > 0.01:
				var pie: PackedVector2Array = PackedVector2Array([center])
				var steps: int = maxi(int(ceil(ARC_POINTS * progress)), 2)
				for i: int in steps + 1:
					var angle: float = -PI * 0.5 + TAU * progress * float(i) / float(steps)
					pie.append(center + Vector2(cos(angle), sin(angle)) * radius)
				draw_colored_polygon(pie, CYAN)
			draw_arc(center, radius, 0.0, TAU, ARC_POINTS, DIM_CYAN.lightened(0.3), 2.0, true)
		State.EMPTY:
			draw_arc(center, radius, 0.0, TAU, ARC_POINTS, DIM_CYAN, 2.0, true)
