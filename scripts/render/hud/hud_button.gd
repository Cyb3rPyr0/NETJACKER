extends Button
## Menu button. The one in focus or under the mouse lights up between magenta marks.

const Art := preload("res://scripts/render/hud/hud_art.gd")

func _init(label: String = "", mark: String = "sides", size_of_text: int = 24) -> void:
	text = label
	custom_minimum_size = Vector2(300, 42)
	Art.bare_button(self, Art.FONT_SLANT, size_of_text, Art.DIM, Art.PALE, mark)
	mouse_entered.connect(grab_focus)
