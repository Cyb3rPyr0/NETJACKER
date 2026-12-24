extends RefCounted
## Item sprites in the same unlit metal style as the spider.

const Prop := preload("res://scripts/render/test_prop_sprite.gd")

static func build(kind: String, weapon_id: String = "") -> Node3D:
	var sprite_name: String = "scrap_bit"
	match kind:
		"heart":
			sprite_name = "heart"
		"half":
			sprite_name = "half_heart"
		"cyber":
			sprite_name = "chip"
		"weapon":
			sprite_name = weapon_id if weapon_id in ["pistol", "repeater", "rivet"] else "pistol"
	return Prop.make(sprite_name, 0.048, 0.0)
