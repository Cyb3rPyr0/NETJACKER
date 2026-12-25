extends PanelContainer
## Dark metal HUD chassis. Uses the generated terminal panel texture.

const TerminalDrawScript := preload("res://scripts/ui/terminal_draw.gd")

var accent: Color = TerminalDrawScript.CYAN:
	set(value):
		accent = value


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_theme_stylebox_override("panel", TerminalDrawScript.panel_style())
