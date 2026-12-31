extends CanvasLayer
## Soft glow that follows the PC cursor. The cursor pictures themselves have no glow.

const ARROW_GLOW: Texture2D = preload("res://assets/ui/cursor_glow.png")
const HAND_GLOW: Texture2D = preload("res://assets/ui/cursor_hand_glow.png")
## Glow image origin, measured from each cursor hotspot.
const ARROW_AT := Vector2(-38, -38)
const HAND_AT := Vector2(-48, -37)

var on := true
var _art: Control

func _ready() -> void:
	layer = 120
	process_mode = Node.PROCESS_MODE_ALWAYS
	_art = Control.new()
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_art.draw.connect(_paint)
	add_child(_art)

func set_on(value: bool) -> void:
	on = value
	visible = value

func _process(_delta: float) -> void:
	if on:
		_art.queue_redraw()

func _paint() -> void:
	if not on:
		return
	var hand := DisplayServer.cursor_get_shape() == DisplayServer.CURSOR_POINTING_HAND
	var glow := HAND_GLOW if hand else ARROW_GLOW
	var at := get_viewport().get_mouse_position() + (HAND_AT if hand else ARROW_AT)
	_art.draw_texture(glow, at)
