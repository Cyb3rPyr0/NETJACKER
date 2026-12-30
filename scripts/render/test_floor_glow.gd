extends MeshInstance3D
## Faint blue pool on the floor before and beside the player, so the dark figure is easy to find.
## Hangs off the player and not the drawing, so it stays flat when the figure falls.

const SHADER: Shader = preload("res://scripts/render/test_floor_glow.gdshader")
const RADIUS: float = 1.15
const STRENGTH: float = 0.2
## Under the boot soles. Drawn after oil puddles, so it still shows in one.
const HEIGHT: float = 0.014
const DRAW_LAYER: int = 2

func _init() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * RADIUS * 2.0
	mesh = plane
	var paint := ShaderMaterial.new()
	paint.shader = SHADER
	paint.set_shader_parameter("strength", STRENGTH)
	paint.render_priority = 1
	material_override = paint
	position.y = HEIGHT
	layers = DRAW_LAYER
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	repaint()

## Follows the light colour the player chose.
func repaint() -> void:
	var mine: Dictionary = preload("res://scripts/render/paint.gd").chosen("body")
	(material_override as ShaderMaterial).set_shader_parameter("glow_color", Color(str(mine.light)) if mine.has("light") else Color(0.12, 0.60, 0.86))
