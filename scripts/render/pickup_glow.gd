extends MeshInstance3D
## Small fan of light rays behind a pickup lying on the floor. One shared material per kind.

const SHADER: Shader = preload("res://scripts/render/pickup_glow.gdshader")
## Colour and width in metres for each look.
const LOOKS: Dictionary = {
	"heart": [Color(1.0, 0.28, 0.24), 1.8],
	"half": [Color(1.0, 0.28, 0.24), 1.6],
	"container": [Color(1.0, 0.36, 0.32), 2.4],
	"module": [Color(1.0, 0.3, 0.65), 2.0],
	"scrap": [Color(1.0, 0.72, 0.28), 1.6],
	"key": [Color(1.0, 0.8, 0.3), 2.1],
	"data": [Color(0.66, 0.45, 1.0), 2.6],
	"shield": [Color(0.25, 0.8, 1.0), 2.2],
	"ammo": [Color(1.0, 0.58, 0.2), 2.1],
	"weapon": [Color(0.45, 0.85, 1.0), 2.2],
	"chip": [Color(0.45, 0.85, 1.0), 2.1],
}
const HEIGHT := 0.45
const ABOVE_FLOOR := 0.05

static var _quad: QuadMesh
static var _paints: Dictionary = {}

func _init(kind: String = "scrap") -> void:
	name = "Glow"
	if _quad == null:
		_quad = QuadMesh.new()
	mesh = _quad
	material_override = _paint(kind if LOOKS.has(kind) else "chip")
	position.y = HEIGHT
	rotation.y = randf() * TAU
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	custom_aabb = AABB(Vector3(-2.5, -1.0, -2.5), Vector3(5.0, 2.0, 5.0))

static func _paint(kind: String) -> ShaderMaterial:
	if not _paints.has(kind):
		var paint := ShaderMaterial.new()
		paint.shader = SHADER
		paint.set_shader_parameter("colour", LOOKS[kind][0])
		paint.set_shader_parameter("size", LOOKS[kind][1])
		paint.set_shader_parameter("drop", HEIGHT - ABOVE_FLOOR)
		_paints[kind] = paint
	return _paints[kind]
