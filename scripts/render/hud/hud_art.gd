extends RefCounted
## HUD art and the few helpers that draw it. The pictures are renders of the approved 3D HUD pieces.

const FONT: FontFile = preload("res://assets/fonts/menu.ttf")
const FONT_BOLD: FontFile = preload("res://assets/fonts/menu_bold.ttf")
const CYAN := Color(0.122, 0.722, 0.855)
const DIM := Color(0.40, 0.56, 0.64)
const GOLD := Color(0.96, 0.77, 0.25)
const PINK := Color(0.95, 0.28, 0.52)
const PALE := Color(0.86, 0.87, 0.90)

const HEARTS: Array[Texture2D] = [
	preload("res://assets/ui/hud/heart_empty.png"),
	preload("res://assets/ui/hud/heart_half.png"),
	preload("res://assets/ui/hud/heart_full.png"),
]
const SCRAP: Texture2D = preload("res://assets/ui/hud/scrap.png")
const KEY: Texture2D = preload("res://assets/ui/hud/key.png")
const PANEL: Texture2D = preload("res://assets/ui/hud/panel.png")
const PLATE: Texture2D = preload("res://assets/ui/hud/plate.png")
const PLATE_FOCUS: Texture2D = preload("res://assets/ui/hud/plate_focus.png")

## Used part of each stretchable picture, and the rim that never stretches: sides, top and bottom.
## In picture pixels.
const PANEL_AREA := Rect2(11, 48, 410, 332)
const PANEL_EDGE := Vector3(58.0, 94.0, 40.0)
const PLATE_AREA := Rect2(11, 121, 330, 106)
const PLATE_EDGE := Vector3(52.0, 52.0, 52.0)
const BAR_AREA := Rect2(7, 134, 330, 73)
const BAR_EDGE := Vector3(26.0, 26.0, 26.0)

## Draws `texture` over `rect` with fixed corners. `zoom` is screen pixels per picture pixel.
static func slices(item: CanvasItem, texture: Texture2D, area: Rect2, edge: Vector3, rect: Rect2, zoom: float = 0.5, middle: bool = true) -> void:
	var side: float = minf(edge.x * zoom, rect.size.x * 0.5)
	var squash: float = minf(1.0, rect.size.y / ((edge.y + edge.z) * zoom))
	var from_x: Array[float] = [area.position.x, area.position.x + edge.x, area.end.x - edge.x, area.end.x]
	var from_y: Array[float] = [area.position.y, area.position.y + edge.y, area.end.y - edge.z, area.end.y]
	var to_x: Array[float] = [rect.position.x, rect.position.x + side, rect.end.x - side, rect.end.x]
	var to_y: Array[float] = [rect.position.y, rect.position.y + edge.y * zoom * squash, rect.end.y - edge.z * zoom * squash, rect.end.y]
	for row in 3:
		for column in 3:
			if row == 1 and column == 1 and not middle:
				continue
			var to := Rect2(to_x[column], to_y[row], to_x[column + 1] - to_x[column], to_y[row + 1] - to_y[row])
			if to.size.x > 0.0 and to.size.y > 0.0:
				item.draw_texture_rect_region(texture, to, Rect2(from_x[column], from_y[row], from_x[column + 1] - from_x[column], from_y[row + 1] - from_y[row]))

static func label(text: String, size: int, color: Color, bold: bool = false) -> Label:
	var made := Label.new()
	made.text = text
	made.add_theme_font_override("font", FONT_BOLD if bold else FONT)
	made.add_theme_font_size_override("font_size", size)
	made.add_theme_color_override("font_color", color)
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return made

static func icon(texture: Texture2D, size: float) -> TextureRect:
	var made := TextureRect.new()
	made.texture = texture
	made.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	made.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	made.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	made.custom_minimum_size = Vector2(size, size)
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return made

static func padding(sides: float, top: float, bottom: float) -> StyleBoxEmpty:
	var box := StyleBoxEmpty.new()
	box.content_margin_left = sides
	box.content_margin_right = sides
	box.content_margin_top = top
	box.content_margin_bottom = bottom
	return box
