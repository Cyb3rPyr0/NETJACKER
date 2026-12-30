extends Control
## One leaning round per shot in the magazine. Spent rounds go dark. Big magazines stand closer together.

const Art := preload("res://scripts/render/hud/hud_art.gd")
const WIDTH: float = 190.0
const HEIGHT: float = 20.0

var _left: int = 0
var _most: int = 0

func _init() -> void:
	custom_minimum_size = Vector2(WIDTH, HEIGHT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func show_rounds(left: int, most: int) -> void:
	if left == _left and most == _most:
		return
	_left = left
	_most = most
	queue_redraw()

func _draw() -> void:
	if _most <= 0:
		return
	var lean := 6.0
	var gap: float = minf(16.0, (WIDTH - lean) / _most)
	var wide: float = maxf(gap - clampf(gap * 0.3, 1.5, 5.0), 2.0) + lean
	var color := Art.PINK if _left <= maxi(int(_most * 0.25), 1) and _most > 1 else Art.CYAN
	for i in _most:
		Art.slab(self, Rect2(i * gap, 2, wide, HEIGHT - 4), Color(0.2, 0.21, 0.3), 2.0, lean)
	for i in mini(_left, _most):
		Art.slab(self, Rect2(i * gap, 2, wide, HEIGHT - 4), color, 0.0, lean)
		Art.slab(self, Rect2(i * gap + lean * 0.7, 2, wide - lean * 0.7, (HEIGHT - 4) * 0.3), color.lightened(0.4), 0.0, lean * 0.3)
