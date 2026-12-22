class_name Minimap
extends Control
## Top-right floor map. Draws only rooms the player has entered.

const CELL: float = 16.0
const GAP: float = 5.0
const PAD: float = 8.0
const LINK: float = 4.0

const PANEL: Color = Color(0.04, 0.05, 0.09, 0.85)
const BORDER: Color = Color(0.0, 0.9, 1.0, 0.8)
const ROOM: Color = Color(0.22, 0.55, 0.62, 1.0)
const CURRENT: Color = Color(0.2, 1.0, 0.9, 1.0)
const SHOP: Color = Color(1.0, 0.82, 0.28, 1.0)
const BOSS: Color = Color(1.0, 0.28, 0.38, 1.0)
const ITEM: Color = Color(0.45, 0.85, 1.0, 1.0)
const LINK_COLOR: Color = Color(0.0, 0.75, 0.85, 0.9)

var _visited: Dictionary = {}
var _kinds: Dictionary = {}
var _current: Vector2i = Vector2i.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(CELL + PAD * 2.0, CELL + PAD * 2.0)


## Replaces the map with the rooms visited so far. `kinds` is cell -> "shop", "boss", "item" or "room".
func show_rooms(visited: Array, kinds: Dictionary, current: Vector2i) -> void:
	_visited.clear()
	_kinds = kinds
	_current = current
	for cell: Variant in visited:
		_visited[cell] = true
	_fit()
	queue_redraw()


func _fit() -> void:
	if _visited.is_empty():
		custom_minimum_size = Vector2(CELL + PAD * 2.0, CELL + PAD * 2.0)
		size = custom_minimum_size
		return
	var bounds: Rect2i = _visited_bounds()
	var width: float = PAD * 2.0 + bounds.size.x * CELL + (bounds.size.x - 1) * GAP
	var height: float = PAD * 2.0 + bounds.size.y * CELL + (bounds.size.y - 1) * GAP
	custom_minimum_size = Vector2(width, height)
	size = custom_minimum_size


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), PANEL, true)
	draw_rect(Rect2(Vector2.ZERO, size), BORDER, false, 2.0)
	if _visited.is_empty():
		return
	var bounds: Rect2i = _visited_bounds()
	for cell: Variant in _visited.keys():
		var at: Vector2i = cell
		_draw_links(at, bounds)
		var rect: Rect2 = _cell_rect(at, bounds)
		draw_rect(rect, _color_for(at), true)
		if at == _current:
			draw_rect(rect.grow(1.0), Color.WHITE, false, 1.5)


func _draw_links(cell: Vector2i, bounds: Rect2i) -> void:
	var origin: Vector2 = _cell_rect(cell, bounds).position
	var right: Vector2i = cell + Vector2i.RIGHT
	var down: Vector2i = cell + Vector2i.DOWN
	if _visited.has(right):
		var mid_y: float = origin.y + CELL * 0.5 - LINK * 0.5
		draw_rect(Rect2(origin.x + CELL, mid_y, GAP, LINK), LINK_COLOR, true)
	if _visited.has(down):
		var mid_x: float = origin.x + CELL * 0.5 - LINK * 0.5
		draw_rect(Rect2(mid_x, origin.y + CELL, LINK, GAP), LINK_COLOR, true)


func _cell_rect(cell: Vector2i, bounds: Rect2i) -> Rect2:
	var x: float = PAD + (cell.x - bounds.position.x) * (CELL + GAP)
	var y: float = PAD + (cell.y - bounds.position.y) * (CELL + GAP)
	return Rect2(x, y, CELL, CELL)


func _visited_bounds() -> Rect2i:
	var first: bool = true
	var min_cell: Vector2i = Vector2i.ZERO
	var max_cell: Vector2i = Vector2i.ZERO
	for cell: Variant in _visited.keys():
		var at: Vector2i = cell
		if first:
			min_cell = at
			max_cell = at
			first = false
		else:
			min_cell = Vector2i(mini(min_cell.x, at.x), mini(min_cell.y, at.y))
			max_cell = Vector2i(maxi(max_cell.x, at.x), maxi(max_cell.y, at.y))
	return Rect2i(min_cell, max_cell - min_cell + Vector2i.ONE)


func _color_for(cell: Vector2i) -> Color:
	if cell == _current:
		return CURRENT
	var kind: String = str(_kinds.get(cell, "room"))
	if kind == "shop":
		return SHOP
	if kind == "boss":
		return BOSS
	if kind == "item":
		return ITEM
	return ROOM
