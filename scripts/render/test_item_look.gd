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
		"cyber", "chip":
			sprite_name = "chip"
		"key":
			sprite_name = "scrap_bit"
		"battery":
			sprite_name = "generator"
		"container":
			sprite_name = "heart"
		"weapon":
			sprite_name = weapon_id if weapon_id in ["pistol", "repeater", "rivet", "arc_blade"] else "pistol"
			if sprite_name == "arc_blade":
				sprite_name = "rivet"
	var pixel: float = 0.0158
	match sprite_name:
		"heart":
			pixel = 0.0162
		"half_heart":
			pixel = 0.0158
		"chip":
			pixel = 0.014
		"pistol", "repeater", "rivet":
			pixel = 0.0215
		"generator":
			pixel = 0.0105
	return Prop.make(sprite_name, pixel, 0.0)
