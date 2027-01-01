class_name Minimap
extends Control
## Top-right floor map. Visited rooms are filled squares. Rooms the player has
## seen beside a visited room stay as empty outlines. No panel behind the squares.

const AMBER: Color = Color(1.0, 0.72, 0.22, 1)
const CYAN: Color = Color(0.15, 0.95, 0.90, 1)

const CELL: float = 22.0
const GAP: float = 6.0
const PAD: float = 2.0
const LINK: float = 4.0

const ROOM: Color = Color(0.18, 0.32, 0.34, 1.0)
const CURRENT: Color = Color(0.15, 0.72, 0.68, 1.0)
const SHOP: Color = Color(0.48, 0.30, 0.12, 1.0)
const SHOP_ICON: Color = Color(1.0, 0.72, 0.22, 1.0)
const BOSS: Color = Color(0.72, 0.18, 0.28, 1.0)
const ITEM: Color = Color(0.22, 0.48, 0.58, 1.0)
const REWARD_MARK: Color = Color(1.0, 0.72, 0.22, 1.0)
const LINK_COLOR: Color = Color(0.15, 0.70, 0.66, 0.95)
const LINE: Color = Color(0.03, 0.032, 0.038, 1.0)

var _visited: Dictionary = {}
var _kinds: Dictionary = {}
var _floor_cells: Dictionary = {}
var _current: Vector2i = Vector2i.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(CELL + PAD * 2.0, CELL + PAD * 2.0)


## Shows visited rooms on the floor grid. `floor_cells` sets the real positions.
## Unvisited rooms stay drawn once they have been seen beside a visited room.
## `kinds` is cell -> "shop", "boss", "item" or "room".
func show_rooms(visited: Array, kinds: Dictionary, current: Vector2i, floor_cells: Array = []) -> void:
	_visited.clear()
	_floor_cells.clear()
	_kinds = kinds
	_current = current
	for cell: Variant in visited:
		_visited[cell] = true
	for cell: Variant in floor_cells:
		_floor_cells[cell] = true
	_fit()
	queue_redraw()


func _fit() -> void:
	var bounds: Rect2i = _layout_bounds()
	if bounds.size == Vector2i.ZERO:
		custom_minimum_size = Vector2(CELL + PAD * 2.0, CELL + PAD * 2.0)
		size = custom_minimum_size
		return
	var width: float = PAD * 2.0 + bounds.size.x * CELL + (bounds.size.x - 1) * GAP
	var height: float = PAD * 2.0 + bounds.size.y * CELL + (bounds.size.y - 1) * GAP
	custom_minimum_size = Vector2(width, height)
	size = custom_minimum_size


func _draw() -> void:
	if _visited.is_empty() and not _floor_cells.has(_current):
		return
	var bounds: Rect2i = _layout_bounds()
	for cell: Variant in _visited.keys():
		var at: Vector2i = cell
		_draw_links(at, bounds)
		var rect: Rect2 = _cell_rect(at, bounds)
		draw_rect(rect, LINE, true)
		draw_rect(rect.grow(-1.0), _color_for(at), true)
		if at == _current:
			draw_rect(rect.grow(1.0), AMBER, false, 1.5)
		var kind: String = str(_kinds.get(at, "room"))
		if kind == "item":
			_draw_reward_mark(rect)
		elif kind == "shop":
			_draw_shop_icon(rect)
	for next: Vector2i in _seen_outlines():
		var rect: Rect2 = _cell_rect(next, bounds)
		draw_rect(rect, CYAN, false, 1.5)
		_draw_links(next, bounds)


func _draw_links(cell: Vector2i, bounds: Rect2i) -> void:
	var origin: Vector2 = _cell_rect(cell, bounds).position
	var right: Vector2i = cell + Vector2i.RIGHT
	var down: Vector2i = cell + Vector2i.DOWN
	if _linked(cell, right):
		var mid_y: float = origin.y + CELL * 0.5 - LINK * 0.5
		draw_rect(Rect2(origin.x + CELL, mid_y, GAP, LINK), LINK_COLOR, true)
	if _linked(cell, down):
		var mid_x: float = origin.x + CELL * 0.5 - LINK * 0.5
		draw_rect(Rect2(mid_x, origin.y + CELL, LINK, GAP), LINK_COLOR, true)


## A link is drawn when both rooms are on the map and they share a floor edge.
func _linked(from_cell: Vector2i, to_cell: Vector2i) -> bool:
	if not _on_map(from_cell) or not _on_map(to_cell):
		return false
	if _floor_cells.is_empty():
		return true
	return _floor_cells.has(from_cell) and _floor_cells.has(to_cell)

func _on_map(cell: Vector2i) -> bool:
	return _visited.has(cell) or _seen_outlines().has(cell)


## Unvisited rooms that touch a room the player has already entered.
func _seen_outlines() -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	var marked: Dictionary = {}
	var sources: Array = _visited.keys()
	if sources.is_empty():
		sources = [_current]
	for cell: Variant in sources:
		for next: Vector2i in _neighbors(cell):
			if _visited.has(next) or marked.has(next):
				continue
			marked[next] = true
			found.append(next)
	return found

func _neighbors(cell: Vector2i) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	var steps: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
	for step: Vector2i in steps:
		var next: Vector2i = cell + step
		if _floor_cells.is_empty() or _floor_cells.has(next):
			found.append(next)
	return found


## Amber mark, so the reward room stays obvious on the map.
func _draw_reward_mark(rect: Rect2) -> void:
	var center: Vector2 = rect.get_center()
	draw_rect(Rect2(center.x - 4.0, center.y - 4.0, 8.0, 8.0), LINE, true)
	draw_rect(Rect2(center.x - 3.0, center.y - 3.0, 6.0, 6.0), REWARD_MARK, true)


func _draw_shop_icon(rect: Rect2) -> void:
	var center: Vector2 = rect.get_center()
	draw_rect(Rect2(center.x - 4.5, center.y - 1.5, 9.0, 6.5), LINE, true)
	draw_rect(Rect2(center.x - 3.5, center.y - 0.5, 7.0, 4.5), SHOP_ICON, true)
	draw_rect(Rect2(center.x - 2.5, center.y - 4.0, 5.0, 3.0), LINE, false, 1.5)


func _cell_rect(cell: Vector2i, bounds: Rect2i) -> Rect2:
	var x: float = PAD + (cell.x - bounds.position.x) * (CELL + GAP)
	var y: float = PAD + (cell.y - bounds.position.y) * (CELL + GAP)
	return Rect2(x, y, CELL, CELL)


## Uses the whole floor so a room stays in its real slot as the map grows.
func _layout_bounds() -> Rect2i:
	var source: Dictionary = _floor_cells if not _floor_cells.is_empty() else _visited
	if source.is_empty():
		return Rect2i()
	var first: bool = true
	var min_cell: Vector2i = Vector2i.ZERO
	var max_cell: Vector2i = Vector2i.ZERO
	for cell: Variant in source.keys():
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
	var kind: String = str(_kinds.get(cell, "room"))
	if kind == "room" and cell == _current:
		return CURRENT
	if kind == "shop":
		return SHOP
	if kind == "boss":
		return BOSS
	if kind == "item":
		return ITEM
	if kind == "challenge" or kind == "miniboss":
		return Color(0.55, 0.28, 0.16, 1.0)
	if kind == "cache":
		return Color(0.42, 0.38, 0.16, 1.0)
	if kind == "malware" or kind == "curse":
		return Color(0.42, 0.16, 0.38, 1.0)
	return ROOM
