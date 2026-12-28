extends Control
## One cartridge per round in the magazine. Spent rounds go dark. Big magazines stand closer together.

const FULL: Texture2D = preload("res://assets/ui/hud/ammo.png")
const SPENT: Texture2D = preload("res://assets/ui/hud/ammo_spent.png")
const AREA := Rect2(36, 12, 54, 102)
const ROUND := Vector2(14.0, 26.0)
const WIDTH: float = 176.0

var _left: int = 0
var _most: int = 0

func _init() -> void:
	custom_minimum_size = Vector2(WIDTH, ROUND.y)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

func show_rounds(left: int, most: int) -> void:
	if left == _left and most == _most:
		return
	_left = left
	_most = most
	queue_redraw()

func _draw() -> void:
	var gap: float = minf(ROUND.x + 2.0, (WIDTH - ROUND.x) / maxf(_most - 1.0, 1.0))
	for i in range(_most - 1, -1, -1):
		draw_texture_rect_region(FULL if i < _left else SPENT, Rect2(Vector2(i * gap, 0.0), ROUND), AREA)
