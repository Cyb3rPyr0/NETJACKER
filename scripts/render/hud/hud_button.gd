extends Button
## Pause-menu button. The one in focus or under the mouse turns pink.

const Art := preload("res://scripts/render/hud/hud_art.gd")

func _init(label: String = "") -> void:
	text = label
	custom_minimum_size = Vector2(300, 42)
	Art.bare_button(self, Art.FONT_BOLD, 22, Art.PALE, Art.PINK)
	mouse_entered.connect(grab_focus)
