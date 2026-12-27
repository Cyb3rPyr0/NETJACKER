extends PanelContainer
## Metal panel with two cyan lamps, or the rounded plate without lamps.

const Art := preload("res://scripts/render/hud/hud_art.gd")

var plate: bool = false
## Screen pixels per picture pixel, so small panels get a thinner rim.
var zoom: float = 0.5

func _init(rounded: bool = false, scale_of_rim: float = 0.5) -> void:
	plate = rounded
	zoom = scale_of_rim
	var rim: float = zoom * 2.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_theme_stylebox_override("panel", Art.padding(18.0, 6.0, 8.0) if rounded else Art.padding(32.0 * rim, 22.0 * rim, 24.0 * rim))

func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	if plate:
		Art.slices(self, Art.PLATE, Art.PLATE_AREA, Art.PLATE_EDGE, rect, zoom)
	else:
		Art.slices(self, Art.PANEL, Art.PANEL_AREA, Art.PANEL_EDGE, rect, zoom)
