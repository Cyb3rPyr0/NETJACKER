extends Node3D
## Shop stand or item-room choice. The room handles interact. This node only shows the offer.

const CRATE: Texture2D = preload("res://assets/sprites/scrapyard/scrap_crate_open.png")

var label_text: String = ""
var sold: bool = false

func setup(texture: Texture2D, tint: Color, text: String) -> void:
	label_text = text
	var stand := Sprite3D.new()
	stand.texture = CRATE
	stand.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	stand.pixel_size = 0.016
	stand.position = Vector3(0, 0.4, 0)
	stand.shaded = true
	add_child(stand)
	var icon := Sprite3D.new()
	icon.texture = texture
	icon.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	icon.pixel_size = 0.03
	icon.position = Vector3(0, 1.05, 0)
	icon.modulate = tint
	icon.shaded = false
	add_child(icon)

func mark_sold() -> void:
	sold = true
	modulate_children(Color(1, 1, 1, 0.4))

func modulate_children(color: Color) -> void:
	for child in get_children():
		if child is Sprite3D:
			(child as Sprite3D).modulate = color
