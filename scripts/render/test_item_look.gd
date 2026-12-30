extends RefCounted
## What a pickup or a shop item looks like: 3D for everything that has a model, a chip sprite for the rest. `item_id` is the weapon or implant id.

const Pickups := preload("res://scripts/render/test_pickup_models.gd")
const Models := preload("res://scripts/render/test_weapon_models.gd")
## Length of a weapon shown on a stand or the floor, in metres.
const SHOWN_LENGTH: float = 1.35
## How far a pair of guns turns away from side-on.
const PAIR_TURN: float = deg_to_rad(30.0)
const PartLook := preload("res://scripts/render/robot/part_look.gd")
const Prop := preload("res://scripts/render/test_prop_sprite.gd")

static func build(kind: String, item_id: String = "") -> Node3D:
	if kind == "weapon" and Models.has(item_id):
		return _weapon(item_id)
	if kind in ["cyber", "chip"] and PartLook.has(item_id):
		return PartLook.build(item_id, deg_to_rad(-35.0))
	if kind in ["cyber", "chip"] and Pickups.CHIPS.has(item_id):
		return Pickups.chip(item_id)
	if Pickups.MODELS.has(kind):
		return Pickups.build(kind)
	return Prop.make("chip", 0.014, 0.0)

## Side-on and tipped up, so the camera above sees the profile.
static func _weapon(weapon_id: String) -> Node3D:
	var holder := Node3D.new()
	var model: Node3D = Models.build(weapon_id, 0.005)
	var hold: Dictionary = Models.hold_of(weapon_id)
	var front: float = float(hold.get("front", -(hold["muzzle"] as Vector3).z))
	var back: float = float(hold.get("back", 0.24 if hold.has("support") else 0.05))
	var size: float = clampf(SHOWN_LENGTH / (front + back), 1.0, 3.2)
	model.scale = Vector3.ONE * size
	# A pair turns a little toward the camera, so both guns show.
	model.rotation = Vector3(0.0, -PI * 0.5 + (deg_to_rad(float(hold["turn"])) if hold.has("turn") else (PAIR_TURN if hold.has("each") else 0.0)), 0.0)
	model.position = Vector3(-(front - back) * 0.5 * size, 0.0, 0.0)
	if float(hold.get("turn", 0.0)) > 45.0:
		model.position = Vector3.ZERO
	var tip := Node3D.new()
	tip.rotation = Vector3(deg_to_rad(-40.0), 0.0, deg_to_rad(8.0))
	tip.add_child(model)
	holder.add_child(tip)
	return holder
