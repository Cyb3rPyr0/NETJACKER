extends ColorRect
## Right side of the pause menu, facing the character sheet. Empty until objectives are built.

const Art := preload("res://scripts/render/hud/hud_art.gd")
## Half the width of the menu strip in the middle.
const GAP := 220.0

## Rows of objectives go in here.
var list := VBoxContainer.new()

func _init() -> void:
	color = Color(Art.SHADE, 0.9)
	anchor_left = 0.5
	anchor_right = 1.0
	anchor_bottom = 1.0
	offset_left = GAP
	var pad := Art.group(24, 12, 10)
	pad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(pad)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	pad.add_child(col)
	var head := Art.slant("OBJECTIVES", 26)
	Art.shadow(head, 2.0)
	head.draw.connect(func() -> void: Art.slashes(head, Vector2(head.size.x - 70, 10), 14, 5, Art.PINK))
	col.add_child(head)
	list.add_theme_constant_override("separation", 4)
	col.add_child(list)
	list.add_child(Art.label("No objectives yet.", 15, Art.DIM))

func _draw() -> void:
	draw_rect(Rect2(0, 0, 2, size.y), Color(Art.CYAN, 0.35))
	draw_rect(Rect2(0, 0, 5, 120), Art.PINK)
