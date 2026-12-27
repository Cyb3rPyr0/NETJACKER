extends Object
## Faint blue rim around the whole player, only to lift the dark figure off the floor.
## The bright parts keep their own halo from test_player_glow.gd.

const SHADER: Shader = preload("res://scripts/render/test_player_aura.gdshader")
const Glow := preload("res://scripts/render/test_player_glow.gd")
const DRAW_LAYER: int = 2
## How far each step reaches past the figure, in metres, and how much light it adds.
const REACH: Array[float] = [0.030, 0.055, 0.085, 0.120]
const STRENGTH: Array[float] = [0.050, 0.040, 0.028, 0.018]
## The big shapes make the whole outline. Small parts lie inside it.
const SHAPES: Array[String] = ["coat", "hood", "sleeve_L", "sleeve_R", "leg_L", "leg_R", "boot_L", "boot_R", "glove_hand_L", "glove_hand_R"]

static var _steps: ShaderMaterial = null
static var _hulls: Dictionary = {}

static func add(model: Node3D) -> void:
	for shape in SHAPES:
		var source := model.find_child(shape, true, false) as MeshInstance3D
		if source == null:
			continue
		if not _hulls.has(shape):
			_hulls[shape] = _hull(source.mesh)
		var hull := MeshInstance3D.new()
		hull.name = "%sAura" % shape
		hull.mesh = _hulls[shape]
		hull.material_override = _material()
		hull.layers = DRAW_LAYER
		hull.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		source.get_parent().add_child(hull)
		hull.transform = source.transform
		hull.skin = source.skin
		hull.skeleton = source.skeleton

static func _material() -> ShaderMaterial:
	if _steps != null:
		return _steps
	for i in range(REACH.size() - 1, -1, -1):
		var shader := Shader.new()
		shader.code = SHADER.code.replace("compare_greater, 1;", "compare_greater, %d;" % (i + 1))
		var step := ShaderMaterial.new()
		step.shader = shader
		step.set_shader_parameter("grow", REACH[i])
		step.set_shader_parameter("strength", STRENGTH[i])
		step.render_priority = i - 30
		step.next_pass = _steps
		_steps = step
	return _steps

## All surfaces in one, with one averaged normal per corner so the hull never splits.
static func _hull(mesh: Mesh) -> ArrayMesh:
	var whole := SurfaceTool.new()
	for surface in mesh.get_surface_count():
		whole.append_from(mesh, surface, Transform3D.IDENTITY)
	return Glow.rounded(whole.commit(), 0)
