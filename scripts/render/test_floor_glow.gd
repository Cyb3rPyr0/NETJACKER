extends MeshInstance3D
## Faint blue pool on the floor under the player, so the dark figure is easy to find.
## Hangs off the player and not the drawing, so it stays flat when the figure turns or falls.

const SHADER: Shader = preload("res://scripts/render/test_floor_glow.gdshader")
const RADIUS: float = 1.15
const STRENGTH: float = 0.34
## Just above oil puddles.
const HEIGHT: float = 0.05
const DRAW_LAYER: int = 2

func _init() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * RADIUS * 2.0
	mesh = plane
	var paint := ShaderMaterial.new()
	paint.shader = SHADER
	paint.set_shader_parameter("strength", STRENGTH)
	material_override = paint
	position.y = HEIGHT
	layers = DRAW_LAYER
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
