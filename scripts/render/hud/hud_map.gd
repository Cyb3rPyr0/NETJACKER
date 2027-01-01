extends "res://scripts/ui/minimap.gd"
## The floor map as cut-corner tiles with a mark for each special room.

const Art := preload("res://scripts/render/hud/hud_art.gd")
const MARKS: Dictionary = {
	"shop": Art.GOLD, "boss": Art.PINK, "item": Art.CYAN,
	"challenge": Color(1.0, 0.5, 0.2), "miniboss": Color(1.0, 0.5, 0.2),
	"cache": Color(0.4, 0.95, 0.55), "malware": Color(0.72, 0.4, 1.0), "curse": Color(0.72, 0.4, 1.0),
}
const PLAIN := Color(0.36, 0.45, 0.6)
## How much larger this map is than the base grid.
const ZOOM := 1.25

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
	for next in (_floor_cells.keys() if whole else _seen_outlines()):
		if not _visited.has(next):
			unseen.append(next)
	for cell in _visited.keys() + unseen:
		_draw_links(cell, bounds)
	for cell in unseen:
		var kind: String = str(_kinds.get(cell, "room"))
		var rect := _cell_rect(cell, bounds)
		if MARKS.has(kind) and (whole or kind in ["shop", "boss", "item"]):
			_tile(rect, kind, false, 0.7)
		else:
			var shape := Art.cut(rect.grow(-1.0), 5.0)
			draw_colored_polygon(shape, Color(Art.INK, 0.55))
			Art.ring(self, shape, Color(Art.DIM, 0.6), 1.5)
	for cell in _visited:
		_tile(_cell_rect(cell, bounds), str(_kinds.get(cell, "room")), cell == _current, 1.0)

func _tile(rect: Rect2, kind: String, here: bool, alpha: float) -> void:
	var special := MARKS.has(kind)
	var color: Color = MARKS.get(kind, PLAIN)
	draw_colored_polygon(Art.cut(rect.grow(1.5), 6.0), Color(Art.INK, alpha))
	var face := color if special else (Art.PALE if here else color)
	draw_colored_polygon(Art.cut(rect, 5.0), Color(face, alpha))
	var c := rect.get_center()
	var ink := Color(Art.INK, alpha)
	match kind:
		"boss":
			draw_circle(c + Vector2(0, -1.5), 6.5, ink)
			draw_rect(Rect2(c + Vector2(-3.5, 2), Vector2(7, 5.5)), ink)
			for x in [-2.7, 2.7]:
				draw_circle(c + Vector2(x, -1.5), 1.9, Color(color, alpha))
		"shop":
			draw_circle(c, 6.5, ink)
			draw_circle(c, 3.0, Color(color, alpha))
		"item":
			var star := PackedVector2Array()
			for i in 8:
				star.append(c + Vector2.from_angle(i * TAU / 8.0) * (8.0 if i % 2 == 0 else 2.8))
			draw_colored_polygon(star, ink)
		"challenge":
			for i in 3:
				draw_rect(Rect2(c + Vector2(-6.5 + i * 4.75, 5.0 - (5.0 + i * 3.0)), Vector2(3.5, 5.0 + i * 3.0)), ink)
		"miniboss":
			draw_line(c + Vector2(-5, -5), c + Vector2(5, 5), ink, 3.0)
			draw_line(c + Vector2(5, -5), c + Vector2(-5, 5), ink, 3.0)
		"cache":
			draw_rect(Rect2(c - Vector2(6, 4), Vector2(12, 9)), ink, false, 2.5)
			draw_rect(Rect2(c - Vector2(1.5, 1.5), Vector2(3, 4)), ink)
		"malware":
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, 7), c + Vector2(-7, -5), c + Vector2(7, -5)]), ink)
		"curse":
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, 7), c + Vector2(-7, -5), c + Vector2(7, -5)]), ink)
		_:
			if here:
				draw_colored_polygon(PackedVector2Array([c + Vector2(0, -6), c + Vector2(6, 0), c + Vector2(0, 6), c + Vector2(-6, 0)]), Art.PINK)
	if here:
		Art.brackets(self, rect.grow(2.5), 7.0, Art.INK, 4.5)
		Art.brackets(self, rect.grow(2.5), 7.0, Art.PINK if not special or kind != "boss" else Art.PALE, 2.5)

func _draw_links(cell: Vector2i, bounds: Rect2i) -> void:
	var middle: Vector2 = _cell_rect(cell, bounds).get_center()
	var reach: float = CELL + GAP
	if _linked(cell, cell + Vector2i.RIGHT):
		_draw_link(Rect2(middle.x, middle.y - LINK * 0.5, reach, LINK))
	if _linked(cell, cell + Vector2i.DOWN):
		_draw_link(Rect2(middle.x - LINK * 0.5, middle.y, LINK, reach))

func _draw_link(rect: Rect2) -> void:
	draw_rect(rect.grow(1.5), Art.INK)
	draw_rect(rect, PLAIN)
