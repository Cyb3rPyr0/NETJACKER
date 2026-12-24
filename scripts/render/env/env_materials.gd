class_name EnvMaterials
extends RefCounted
## Shared industrial materials. Texture scale is metres, not room size.

const TEX := "res://assets/textures/env/"
const TILE_METRES := 8.0

static func floor_plate() -> StandardMaterial3D:
	return _mapped("floor_plate", Color(0.92, 0.95, 1.0), 0.7, 0.62)

static func floor_heavy() -> StandardMaterial3D:
	return _mapped("floor_heavy", Color(0.86, 0.9, 0.96), 0.78, 0.55)

static func wall_plate() -> StandardMaterial3D:
	return _mapped("wall_plate", Color(1.15, 1.18, 1.24), 0.7, 0.58)

static func trim() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.28, 0.3, 0.34)
	mat.metallic = 0.62
	mat.roughness = 0.48
	mat.metallic_specular = 0.28
	return mat

static func rust() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.42, 0.2, 0.1)
	mat.metallic = 0.35
	mat.roughness = 0.78
	return mat

static func paint(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.metallic = 0.4
	mat.roughness = 0.62
	return mat

static func glow(color: Color, energy: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = energy
	return mat

static func _mapped(stem: String, tint: Color, metallic: float, roughness: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.albedo_texture = load(TEX + stem + ".png")
	mat.metallic = metallic
	mat.metallic_specular = 0.28
	mat.roughness = roughness
	var rough_path := TEX + stem + "_r.png"
	if ResourceLoader.exists(rough_path):
		mat.roughness_texture = load(rough_path)
		mat.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	var metal_path := TEX + stem + "_m.png"
	if ResourceLoader.exists(metal_path):
		mat.metallic_texture = load(metal_path)
		mat.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	var normal_path := TEX + stem + "_n.png"
	if ResourceLoader.exists(normal_path):
		mat.normal_enabled = true
		mat.normal_texture = load(normal_path)
	var ao_path := TEX + stem + "_ao.png"
	if ResourceLoader.exists(ao_path):
		mat.ao_enabled = true
		mat.ao_texture = load(ao_path)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mat.uv1_triplanar = false
	return mat
