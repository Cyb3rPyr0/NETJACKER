extends PanelContainer
## Dark metal HUD chassis. Draws unlit panel lines behind the content.

const TerminalDrawScript := preload("res://scripts/ui/terminal_draw.gd")

var accent: Color = TerminalDrawScript.CYAN:
	set(value):
		accent = value
		queue_redraw()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pad := StyleBoxEmpty.new()
	pad.content_margin_left = 14
	pad.content_margin_right = 14
	pad.content_margin_top = 14
	pad.content_margin_bottom = 12
	add_theme_stylebox_override("panel", pad)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()


func _draw() -> void:
	TerminalDrawScript.panel(self, size, accent)
