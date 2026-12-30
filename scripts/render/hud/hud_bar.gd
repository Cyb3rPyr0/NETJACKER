extends Control
## A row of leaning cells filled up to `share`. The boss bar is one long blade with a trailing edge.

const Art := preload("res://scripts/render/hud/hud_art.gd")
const FILLS: Dictionary = {"cyan": Art.CYAN, "dim": Color(0.2, 0.52, 0.72), "boss": Art.PINK, "pink": Art.PINK}
const EMPTY := Color(0.16, 0.17, 0.26)

var share: float = 1.0:
	set(value):
		value = clampf(value, 0.0, 1.0)
		if value == share:
			return
		if value > share or fill != "boss":
			_trail = value
		elif _trail > value:
			set_process(true)
			_wait = 0.35
		share = value
		queue_redraw()
var fill: String = "cyan":
	set(value):
		if value == fill:
			return
		fill = value
		_trail = share
		queue_redraw()
var cells: int = 10
var _trail := 1.0
var _wait := 0.0

func _init(width: float = 170.0, height: float = 16.0) -> void:
	custom_minimum_size = Vector2(width, height)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)

func _process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0:
		_trail = move_toward(_trail, share, delta * 0.5)
		queue_redraw()
		if _trail <= share:
			set_process(false)

func _draw() -> void:
	var color: Color = FILLS[fill]
	var box := Rect2(Vector2(2, 2), size - Vector2(4, 4))
	if fill == "boss":
		_blade(box, color)
		return
	var lean := box.size.y * 0.45
	var step := (box.size.x - lean) / cells
	for i in cells:
		var cell := Rect2(box.position + Vector2(i * step, 0), Vector2(step - 3.0 + lean, box.size.y))
		Art.slab(self, cell, EMPTY, 2.0, lean)
		var part := clampf(share * cells - i, 0.0, 1.0)
		if part > 0.02:
			var lit := Rect2(cell.position, Vector2((cell.size.x - lean) * part + lean, cell.size.y))
			draw_colored_polygon(Art.leaning(lit, lean), color)
			draw_colored_polygon(Art.leaning(Rect2(lit.position + Vector2(lean * 0.65, 0), Vector2(lit.size.x - lean * 0.65, lit.size.y * 0.35)), lean * 0.35), color.lightened(0.35))

func _blade(box: Rect2, color: Color) -> void:
	var lean := box.size.y * 0.7
	var run := box.size.x - lean
	Art.slab(self, box, EMPTY, 3.0, lean)
	for pair in [[_trail, Color(1, 0.9, 0.95)], [share, color]]:
		if pair[0] > 0.002:
			draw_colored_polygon(Art.leaning(Rect2(box.position, Vector2(run * pair[0] + lean, box.size.y)), lean), pair[1])
	if share > 0.002:
		draw_colored_polygon(Art.leaning(Rect2(box.position + Vector2(lean * 0.7, 0), Vector2(run * share + lean * 0.3, box.size.y * 0.3)), lean * 0.3), color.lightened(0.4))
	# A notch at half, where the second phase starts.
	for i in range(1, 10):
		var x := box.position.x + run * i / 10.0
		var mid := i == 5
		draw_line(Vector2(x + lean, box.position.y - (4.0 if mid else 0.0)), Vector2(x, box.end.y + (4.0 if mid else 0.0)), Art.PALE if mid else Color(Art.INK, 0.45), 3.0 if mid else 1.5)
	Art.slashes(self, Vector2(-34, box.position.y + 2), box.size.y - 4, 2, color, 2.0)
	Art.slashes(self, Vector2(size.x + 8, box.position.y + 2), box.size.y - 4, 2, color, 2.0)
