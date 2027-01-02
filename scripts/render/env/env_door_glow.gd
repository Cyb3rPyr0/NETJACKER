class_name EnvDoorGlow
extends RefCounted
## Glowing rim on standard room doors while they are open, tinted to the current floor.

const Props := preload("res://scripts/render/test_prop_models.gd")
const SHADER: Shader = preload("res://scripts/render/env/env_door_glow.gdshader")
const WIDTH := 0.032
const STRENGTH := 3.5

static var _rims: Dictionary = {}


static func theme_colour(biome: String) -> Color:
	if EnvPanels.Later.has(biome):
		var chase := str(EnvPanels.Later.look(biome).get("chase", "glow_amber"))
		var tones: Dictionary = Props.Later.FLOORS[biome].TONES
		return Color("#" + str(tones.get(chase, "ffb040")))
	if EnvLights.MOODS.has(biome):
		return (EnvLights.MOODS[biome]["fill"] as Array)[0] as Color
	return EnvLights.colours("fight")[0]


static func set_open(mesh: MeshInstance3D, base_paint: ShaderMaterial, open: bool, biome: String) -> void:
	if mesh == null or base_paint == null:
		return
	if not open:
		mesh.material_override = base_paint
		return
	var paint: ShaderMaterial = base_paint.duplicate() as ShaderMaterial
	paint.next_pass = _rim(biome)
	mesh.material_override = paint


static func _rim(biome: String) -> ShaderMaterial:
	if not _rims.has(biome):
		var rim := ShaderMaterial.new()
		rim.shader = SHADER
		var tone: Color = theme_colour(biome)
		rim.set_shader_parameter("width", WIDTH)
		rim.set_shader_parameter("strength", STRENGTH)
		rim.set_shader_parameter("line_color", tone)
		_rims[biome] = rim
	return _rims[biome]