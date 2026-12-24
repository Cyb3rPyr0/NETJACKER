extends Control
## One dodge charge. Square metal plate. READY = cyan core, REFRESHING = fill by `progress`, EMPTY = outline.

enum State { EMPTY, REFRESHING, READY }

const PIP_SIZE: Vector2 = Vector2(30, 30)
const LINE: Color = Color(0.03, 0.032, 0.038, 1)
const METAL: Color = Color(0.10, 0.11, 0.13, 1)
const CYAN: Color = Color(0.15, 0.95, 0.90, 1)
const DIM_CYAN: Color = Color(0.15, 0.95, 0.90, 0.45)
const BACKDROP: Color = Color(0.07, 0.075, 0.09, 1)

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
	var plate := Rect2(Vector2(1, 1), PIP_SIZE - Vector2(2, 2))
	draw_rect(plate, LINE, true)
	draw_rect(plate.grow(-2.0), METAL, true)
	var core := plate.grow(-5.0)
	draw_rect(core, BACKDROP, true)
	match state:
		State.READY:
			draw_rect(core, CYAN, true)
			draw_rect(core, LINE, false, 1.0)
		State.REFRESHING:
			if progress > 0.01:
				var fill_h: float = core.size.y * progress
				draw_rect(Rect2(core.position.x, core.end.y - fill_h, core.size.x, fill_h), CYAN, true)
			draw_rect(core, DIM_CYAN, false, 1.0)
		State.EMPTY:
			draw_rect(core, DIM_CYAN, false, 1.0)
	draw_rect(plate, CYAN if state == State.READY else DIM_CYAN, false, 1.0)
