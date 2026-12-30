extends Node3D
## Plinth with a shop offer or an item-room choice floating over it.

const Look := preload("res://scripts/render/test_item_look.gd")
const Pickups := preload("res://scripts/render/test_pickup_models.gd")
## Height of the floating item, in metres. The plinth is 1.4 tall.
const ITEM_HEIGHT: float = 2.05

var label_text: String = ""
var sold: bool = false
## Set before setup. Picks the trim colour.
var biome: String = "forge"

var _item: Node3D
var _bob: float = 0.0
var _lift := Node3D.new()

func setup(kind: String, text: String, weapon_id: String = "") -> void:
	label_text = text
	add_child(_lift)
	_lift.add_child(Pickups.plinth(biome))
	_item = Look.build(kind, weapon_id)
	_item.position = Vector3(0, ITEM_HEIGHT, 0)
	_lift.add_child(_item)
	_bob = randf() * TAU

func _process(delta: float) -> void:
	if _item == null:
		return
	_bob += delta * 2.4
	_item.position.y = ITEM_HEIGHT + sin(_bob) * 0.05

## Sends the pedestal down its hatch. The item that was taken vanishes; the other goes down too.
func lower(hatch: Node3D, taken: bool, delay: float) -> void:
	sold = true
	set_process(false)
	var kept: Node3D = _item
	if taken:
		_item.visible = false
		kept = null
	hatch.lower(_lift, kept, delay, taken)

func mark_sold() -> void:
	sold = true
	visible = false
