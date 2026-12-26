extends Node3D
## Sprite plinth for a shop offer or an item-room choice.

const Look := preload("res://scripts/render/test_item_look.gd")
const Prop := preload("res://scripts/render/test_prop_sprite.gd")

var label_text: String = ""
var sold: bool = false

var _item: Node3D
var _bob: float = 0.0

func setup(kind: String, text: String, weapon_id: String = "") -> void:
	label_text = text
	add_child(Prop.make("plinth", 0.0214, 1.35))
	_item = Look.build(kind, weapon_id)
	_item.position = Vector3(0, 3.35, 0)
	add_child(_item)
	_bob = randf() * TAU

func _process(delta: float) -> void:
	if _item == null:
		return
	_bob += delta * 2.4
	_item.position.y = 3.35 + sin(_bob) * 0.05

func mark_sold() -> void:
	sold = true
	visible = false
