class_name EnvMaterials
extends RefCounted
## Shared industrial materials. Texture scale is metres, not room size.

const TEX := "res://assets/textures/env/"
const TILE_METRES := 8.0
const FLOOR_TILE_METRES := 4.0
const WALL_TILE_METRES := 3.2

static func floor_plate() -> StandardMaterial3D:
	return _mapped("floor_plate", Color(1, 1, 1), 0.42, 0.72)

static func floor_plate_b() -> StandardMaterial3D:
	return _mapped("floor_plate_b", Color(1, 1, 1), 0.4, 0.74)

static func floor_edge() -> StandardMaterial3D:
	return _mapped("floor_edge", Color(1, 1, 1), 0.4, 0.7)

static func floor_heavy() -> StandardMaterial3D:
	return _mapped("floor_heavy", Color(1, 1, 1), 0.4, 0.74)

static func floor_grate() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = load(TEX + "floor_grate.png")
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.alpha_scissor_threshold = 0.5
	mat.metallic = 0.3
	mat.roughness = 0.8
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return mat

static func floor_hatch() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = load(TEX + "floor_hatch.png")
	mat.metallic = 0.3
	mat.roughness = 0.8
	return mat

static func wall_plate() -> StandardMaterial3D:
	return _mapped("wall_plate", Color(1, 1, 1), 0.55, 0.7)

static func wall_plate_b() -> StandardMaterial3D:
	return _mapped("wall_plate_b", Color(1, 1, 1), 0.52, 0.72)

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
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.uv1_triplanar = false
	return mat
