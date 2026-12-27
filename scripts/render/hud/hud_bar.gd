extends Control
## Track with a fill that is cut off at `share`.

const Art := preload("res://scripts/render/hud/hud_art.gd")
const TRACK: Texture2D = preload("res://assets/ui/hud/bar_track.png")
const FILLS: Dictionary = {
	"cyan": preload("res://assets/ui/hud/bar_cyan.png"),
	"dim": preload("res://assets/ui/hud/bar_dim.png"),
	"boss": preload("res://assets/ui/hud/bar_boss.png"),
}
const ZOOM: float = 0.27
## The fill starts this far inside the track, in screen pixels.
const INSET: float = 3.5

var share: float = 1.0:
	set(value):
		share = clampf(value, 0.0, 1.0)
		_fit()
var fill: String = "cyan":
	set(value):
		fill = value
		_paint.queue_redraw()

var _cut := Control.new()
var _paint := Control.new()

func _init(width: float = 170.0) -> void:
	custom_minimum_size = Vector2(width, Art.BAR_AREA.size.y * ZOOM)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_cut.clip_contents = true
	_cut.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_paint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_paint.draw.connect(func() -> void: Art.slices(_paint, FILLS[fill], Art.BAR_AREA, Art.BAR_EDGE, Rect2(Vector2.ZERO, size), ZOOM))
	add_child(_cut)
	_cut.add_child(_paint)
	resized.connect(_fit)

func _draw() -> void:
	Art.slices(self, TRACK, Art.BAR_AREA, Art.BAR_EDGE, Rect2(Vector2.ZERO, size), ZOOM)

func _fit() -> void:
	_cut.visible = share > 0.0
	_cut.size = Vector2(size.x if share >= 1.0 else INSET + (size.x - INSET * 2.0) * share, size.y)
	_paint.size = size
	_paint.queue_redraw()
