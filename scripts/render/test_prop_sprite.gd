extends RefCounted
## Billboard sprite drawn like the spider: unlit albedo, normal map, separate emission.

const DIR: String = "res://assets/sprites/props/"

static func make(prop_name: String, pixel_size: float, y: float) -> Sprite3D:
	var sprite := Sprite3D.new()
	sprite.texture = load(DIR + prop_name + ".png")
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.shaded = true
	sprite.pixel_size = pixel_size
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.position = Vector3(0, y, 0)
	sprite.layers = 2
	var metal := StandardMaterial3D.new()
	metal.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	metal.alpha_scissor_threshold = 0.5
	metal.metallic = 0.93
	metal.roughness = 0.7
	metal.metallic_specular = 0.22
	metal.albedo_texture = sprite.texture
	metal.normal_enabled = true
	metal.normal_texture = load(DIR + prop_name + "_n.png")
	metal.emission_enabled = false
	metal.cull_mode = BaseMaterial3D.CULL_DISABLED
	metal.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.material_override = metal
	var glow := Sprite3D.new()
	glow.texture = load(DIR + prop_name + "_e.png")
	glow.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	glow.shaded = false
	glow.pixel_size = pixel_size
	glow.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	glow.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	glow.layers = 2
	sprite.add_child(glow)
	return sprite
