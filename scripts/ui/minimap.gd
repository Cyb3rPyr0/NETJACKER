class_name Minimap
extends Control
## Top-right floor map. Draws only rooms the player has entered, placed on the
## real floor grid so branches and door links match the floor.

const CELL: float = 22.0
const GAP: float = 6.0
const PAD: float = 8.0
const LINK: float = 4.0

const PANEL: Color = Color(0.04, 0.05, 0.09, 0.85)
const BORDER: Color = Color(0.0, 0.9, 1.0, 0.8)
const ROOM: Color = Color(0.22, 0.55, 0.62, 1.0)
const CURRENT: Color = Color(0.2, 1.0, 0.9, 1.0)
const SHOP: Color = Color(0.55, 0.32, 0.16, 1.0)
const SHOP_ICON: Color = Color(0.96, 0.86, 0.62, 1.0)
const BOSS: Color = Color(1.0, 0.28, 0.38, 1.0)
const ITEM: Color = Color(0.45, 0.85, 1.0, 1.0)
const REWARD_MARK: Color = Color(1.0, 0.92, 0.2, 1.0)
const REWARD_STAR: Color = Color(1.0, 0.98, 0.75, 1.0)
const LINK_COLOR: Color = Color(0.0, 0.75, 0.85, 0.9)

var _visited: Dictionary = {}
var _kinds: Dictionary = {}
var _floor_cells: Dictionary = {}
var _current: Vector2i = Vector2i.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(CELL + PAD * 2.0, CELL + PAD * 2.0)


## Shows visited rooms on the floor grid. `floor_cells` sets the real positions.
## Unvisited rooms are not drawn. `kinds` is cell -> "shop", "boss", "item" or "room".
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
	draw_rect(Rect2(Vector2.ZERO, size), PANEL, true)
	draw_rect(Rect2(Vector2.ZERO, size), BORDER, false, 2.0)
	if _visited.is_empty():
		return
	var bounds: Rect2i = _layout_bounds()
	for cell: Variant in _visited.keys():
		var at: Vector2i = cell
		_draw_links(at, bounds)
		var rect: Rect2 = _cell_rect(at, bounds)
		draw_rect(rect, _color_for(at), true)
		if at == _current:
			draw_rect(rect.grow(1.0), Color.WHITE, false, 1.5)
		var kind: String = str(_kinds.get(at, "room"))
		if kind == "item":
			_draw_reward_mark(rect)
		elif kind == "shop":
			_draw_shop_icon(rect)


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


## A link is drawn only when both rooms were visited and they share a floor edge.
func _linked(from_cell: Vector2i, to_cell: Vector2i) -> bool:
	if not _visited.has(from_cell) or not _visited.has(to_cell):
		return false
	if _floor_cells.is_empty():
		return true
	return _floor_cells.has(from_cell) and _floor_cells.has(to_cell)


## Yellow mark plus a star, so the reward room is obvious on the map.
func _draw_reward_mark(rect: Rect2) -> void:
	var center: Vector2 = rect.get_center()
	draw_circle(center, 7.0, REWARD_MARK)
	draw_colored_polygon(_star_points(center, 5.4, 2.3), REWARD_STAR)


func _draw_shop_icon(rect: Rect2) -> void:
	var center: Vector2 = rect.get_center()
	draw_rect(Rect2(center.x - 4.5, center.y - 1.5, 9.0, 6.5), SHOP_ICON, true)
	draw_arc(center + Vector2(0, -1.5), 3.2, PI, TAU, 10, SHOP_ICON, 1.6)


func _star_points(center: Vector2, outer: float, inner: float) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for i: int in 10:
		var radius: float = outer if i % 2 == 0 else inner
		var angle: float = -PI * 0.5 + float(i) * PI / 5.0
		points.append(center + Vector2(cos(angle), sin(angle)) * radius)
	return points


func _cell_rect(cell: Vector2i, bounds: Rect2i) -> Rect2:
	var x: float = PAD + (cell.x - bounds.position.x) * (CELL + GAP)
	var y: float = PAD + (cell.y - bounds.position.y) * (CELL + GAP)
	return Rect2(x, y, CELL, CELL)


## Uses the whole floor so a visited room stays in its real slot as the map grows.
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
	return ROOM
