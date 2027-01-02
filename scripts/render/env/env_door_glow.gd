class_name EnvDoorGlow
extends RefCounted
## Thin emissive frame around a plain doorway while the door is open. The opening stays empty.

const Props := preload("res://scripts/render/test_prop_models.gd")
const SHADER: Shader = preload("res://scripts/render/env/env_door_glow.gdshader")
const BAND := 0.05
const LIP := 0.036

static var _mats: Dictionary = {}


static func theme_colour(biome: String) -> Color:
	if EnvPanels.Later.has(biome):
		var chase := str(EnvPanels.Later.look(biome).get("chase", "glow_amber"))
		var tones: Dictionary = Props.Later.FLOORS[biome].TONES
		return Color("#" + str(tones.get(chase, "ffb040")))
	if EnvLights.MOODS.has(biome):
		return (EnvLights.MOODS[biome]["fill"] as Array)[0] as Color
	return EnvLights.colours("fight")[0]


static func build_rim(biome: String) -> MeshInstance3D:
	var drawn := MeshInstance3D.new()
	drawn.mesh = _frame_mesh()
	drawn.material_override = _material(biome)
	drawn.visible = false
	return drawn


static func set_rim_visible(rim: Node3D, open: bool) -> void:
	if rim != null:
		rim.visible = open


static func _material(biome: String) -> ShaderMaterial:
	if not _mats.has(biome):
		var paint := ShaderMaterial.new()
		paint.shader = SHADER
		var tone: Color = theme_colour(biome)
		paint.set_shader_parameter("glow", tone)
		paint.set_shader_parameter("strength", 2.15 if tone.get_luminance() > 0.35 else 2.6)
		_mats[biome] = paint
	return _mats[biome]


static func _frame_mesh() -> ArrayMesh:
	var half_w: float = EnvPanels.DOOR_OPENING * 0.5
	var height: float = EnvPanels.DOOR_HEIGHT
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var out := Vector3(0.0, 0.0, 1.0)
	_quad(st, Vector3(-half_w - BAND, 0.0, LIP), Vector3((half_w + BAND) * 2.0, BAND, 0.0), out)
	_quad(st, Vector3(-half_w - BAND, height - BAND, LIP), Vector3((half_w + BAND) * 2.0, BAND, 0.0), out)
	_quad(st, Vector3(-half_w - BAND, BAND, LIP), Vector3(BAND, height - BAND * 2.0, 0.0), out)
	_quad(st, Vector3(half_w, BAND, LIP), Vector3(BAND, height - BAND * 2.0, 0.0), out)
	return st.commit()


static func _quad(st: SurfaceTool, corner: Vector3, size: Vector3, normal: Vector3) -> void:
	var a: Vector3 = corner
	var b: Vector3 = corner + Vector3(size.x, 0.0, 0.0)
	var c: Vector3 = corner + Vector3(size.x, size.y, 0.0)
	var d: Vector3 = corner + Vector3(0.0, size.y, 0.0)
	st.set_normal(normal)
	for tri in [[a, b, c], [a, c, d]]:
		for p in tri:
			st.add_vertex(p)