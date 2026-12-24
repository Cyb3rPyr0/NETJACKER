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
	var pixel: float = 0.0158
	match sprite_name:
		"heart":
			pixel = 0.0196
		"half_heart":
			pixel = 0.0191
		"chip":
			pixel = 0.014
		"pistol", "repeater", "rivet":
			pixel = 0.0215
	return Prop.make(sprite_name, pixel, 0.0)
