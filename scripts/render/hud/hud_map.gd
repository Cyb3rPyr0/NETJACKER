extends "res://scripts/ui/minimap.gd"
## The floor map with the 3D room tiles.

const Art := preload("res://scripts/render/hud/hud_art.gd")
const ROOM_TILE: Texture2D = preload("res://assets/ui/hud/map_room.png")
const CURRENT_TILE: Texture2D = preload("res://assets/ui/hud/map_current.png")
const TILES: Dictionary = {
	"shop": preload("res://assets/ui/hud/map_shop.png"),
	"boss": preload("res://assets/ui/hud/map_boss.png"),
	"item": preload("res://assets/ui/hud/map_item.png"),
}
const TINTS: Dictionary = {
	"challenge": Color(1.9, 0.75, 0.35), "miniboss": Color(1.9, 0.75, 0.35),
	"cache": Color(0.6, 1.5, 0.8), "curse": Color(1.5, 0.45, 1.0),
}
const TILE_AREA := Rect2(7, 6, 82, 82)
const FRAME_AREA := Rect2(1, 4, 94, 92)
const FRAME_EDGE := Vector3(13.0, 13.0, 13.0)
const UNSEEN := Color(0.55, 0.6, 0.7, 0.4)
const INK := Color(0.012, 0.012, 0.031)
## How much larger this map is than the base grid.
const ZOOM := 1.25
const SCANNED := Color(0.8, 0.85, 0.95, 0.75)

## Shows every room of the floor.
var whole := false

func _on_map(cell: Vector2i) -> bool:
	return (whole and _floor_cells.has(cell)) or super(cell)

func _ready() -> void:
	super()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

func _fit() -> void:
	super()
	custom_minimum_size *= ZOOM
	size = custom_minimum_size

func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * ZOOM)
	if _visited.is_empty() and not _floor_cells.has(_current):
		return
	var bounds: Rect2i = _layout_bounds()
	var unseen: Array[Vector2i] = []
	for next in (_floor_cells.keys() if whole else _neighbors(_current)):
		if not _visited.has(next):
			unseen.append(next)
	for cell in _visited.keys() + unseen:
		_draw_links(cell, bounds)
	for cell in unseen:
		var kind: String = str(_kinds.get(cell, "room"))
		if whole and (TILES.has(kind) or TINTS.has(kind)):
			draw_texture_rect_region(TILES.get(kind, ROOM_TILE), _cell_rect(cell, bounds), TILE_AREA, TINTS.get(kind, Color.WHITE) * SCANNED)
		else:
			draw_texture_rect_region(ROOM_TILE, _cell_rect(cell, bounds), TILE_AREA, UNSEEN)
	for cell in _visited:
		_draw_tile(cell, _cell_rect(cell, bounds))

func _draw_tile(cell: Vector2i, rect: Rect2) -> void:
	var kind: String = str(_kinds.get(cell, "room"))
	if cell == _current and not TILES.has(kind):
		draw_texture_rect_region(CURRENT_TILE, rect.grow(2.0), FRAME_AREA)
		return
	draw_texture_rect_region(TILES.get(kind, ROOM_TILE), rect, TILE_AREA, TINTS.get(kind, Color.WHITE))
	if cell == _current:
		Art.slices(self, CURRENT_TILE, FRAME_AREA, FRAME_EDGE, rect.grow(2.0), 0.28, false)

func _draw_links(cell: Vector2i, bounds: Rect2i) -> void:
	var middle: Vector2 = _cell_rect(cell, bounds).get_center()
	var reach: float = CELL + GAP
	if _linked(cell, cell + Vector2i.RIGHT):
		_draw_link(Rect2(middle.x, middle.y - LINK * 0.5, reach, LINK))
	if _linked(cell, cell + Vector2i.DOWN):
		_draw_link(Rect2(middle.x - LINK * 0.5, middle.y, LINK, reach))

func _draw_link(rect: Rect2) -> void:
	draw_rect(rect.grow(1.5), INK)
	draw_rect(rect, Art.CYAN)
