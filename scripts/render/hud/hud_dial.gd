extends TextureProgressBar
## Round badge that fills clockwise: a dodge charge, or the reload mark over the player.

const DODGE_BACK: Texture2D = preload("res://assets/ui/hud/dodge_back.png")
const DODGE_EMPTY: Texture2D = preload("res://assets/ui/hud/dodge_empty.png")
const DODGE_FILL: Texture2D = preload("res://assets/ui/hud/dodge_fill.png")
const RELOAD_BACK: Texture2D = preload("res://assets/ui/hud/reload_back.png")
const RELOAD_FILL: Texture2D = preload("res://assets/ui/hud/reload_fill.png")

func _init(size_px: float = 44.0, reload: bool = false) -> void:
	texture_under = RELOAD_BACK if reload else DODGE_BACK
	texture_progress = RELOAD_FILL if reload else DODGE_FILL
	fill_mode = TextureProgressBar.FILL_CLOCKWISE
	nine_patch_stretch = true
	min_value = 0.0
	max_value = 1.0
	step = 0.0
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	custom_minimum_size = Vector2(size_px, size_px)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE

## 0 is spent, 1 is ready, between is refreshing.
func show_charge(share: float) -> void:
	texture_under = DODGE_EMPTY if share <= 0.0 else DODGE_BACK
	value = share
