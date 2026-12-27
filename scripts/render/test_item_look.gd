extends RefCounted
## What a pickup or a shop item looks like: 3D for weapons, scrap and health, sprites for the rest.

const Pickups := preload("res://scripts/render/test_pickup_models.gd")
const Models := preload("res://scripts/render/test_weapon_models.gd")
## Length of a weapon shown on a stand or the floor, in metres.
const SHOWN_LENGTH: float = 1.35
const Prop := preload("res://scripts/render/test_prop_sprite.gd")

static func build(kind: String, weapon_id: String = "") -> Node3D:
	if kind == "weapon" and Models.MODELS.has(weapon_id):
		return _weapon(weapon_id)
	if kind == "container":
		return Pickups.build("heart")
	if Pickups.MODELS.has(kind):
		return Pickups.build(kind)
	var sprite_name: String = "scrap_bit"
	match kind:
		"cyber", "chip":
			sprite_name = "chip"
		"battery":
			sprite_name = "generator"
		"weapon":
			sprite_name = weapon_id if weapon_id in ["pistol", "repeater", "rivet", "arc_blade"] else "pistol"
			if sprite_name == "arc_blade":
				sprite_name = "rivet"
	var pixel: float = 0.0158
	match sprite_name:
		"chip":
			pixel = 0.014
		"pistol", "repeater", "rivet":
			pixel = 0.0215
		"generator":
			pixel = 0.0105
	return Prop.make(sprite_name, pixel, 0.0)

## Side-on and tipped up, so the camera above sees the profile.
static func _weapon(weapon_id: String) -> Node3D:
	var holder := Node3D.new()
	var model: Node3D = Models.build(weapon_id, 0.005)
	var hold: Dictionary = Models.HOLDS[weapon_id]
	var front: float = -(hold["muzzle"] as Vector3).z
	var back: float = 0.24 if hold.has("support") else 0.05
	var size: float = clampf(SHOWN_LENGTH / (front + back), 1.0, 3.2)
	model.scale = Vector3.ONE * size
	model.rotation = Vector3(0.0, -PI * 0.5, 0.0)
	model.position = Vector3(-(front - back) * 0.5 * size, 0.0, 0.0)
	var tip := Node3D.new()
	tip.rotation = Vector3(deg_to_rad(-40.0), 0.0, deg_to_rad(8.0))
	tip.add_child(model)
	holder.add_child(tip)
	return holder
