extends MeshInstance3D
## Blade sweep effect. Follows the player for its short life.

const SHADER: Shader = preload("res://scripts/render/test_slash.gdshader")
const FRONT: Shader = preload("res://scripts/render/test_slash_front.gdshader")
const SWEEP_TIME: float = 0.13
const FADE_TIME: float = 0.15
const HALF_ANGLE: float = deg_to_rad(88.0)
const INNER: float = 0.55
const STEPS: int = 36
const HEIGHT: float = 1.0
const TILT: float = deg_to_rad(9.0)

var _time: float = 0.0
var _material: ShaderMaterial

## `side` is 1 for a right to left cut and -1 for left to right.
static func spawn(host: Node3D, aim: Vector2, side: float, reach: float, tint := Color(0, 0, 0, 0), half := HALF_ANGLE, inner := INNER) -> MeshInstance3D:
	var slash = new()
	slash.name = "Slash"
	slash._build(side, reach, half, inner)
	if tint.a > 0.0:
		slash._material.set_shader_parameter("body_color", tint)
		slash._material.set_shader_parameter("edge_color", tint.lerp(Color.WHITE, 0.75))
	host.add_child(slash)
	slash.global_position = host.global_position + Vector3(0.0, HEIGHT, 0.0)
	slash.global_rotation = Vector3(0.0, atan2(aim.x, aim.y), 0.0)
	slash.rotate_object_local(Vector3.BACK, -TILT * side)
	return slash

## Keep the crescent readable over a death blast.
func draw_in_front() -> void:
	if _material == null:
		return
	_material.shader = FRONT
	_material.render_priority = 16

func _build(side: float, reach: float, half: float, inner: float) -> void:
	var strip := SurfaceTool.new()
	strip.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in STEPS + 1:
		var along: float = float(i) / float(STEPS)
		var angle: float = lerpf(-half, half, along) * side
		var out := Vector3(sin(angle), 0.0, cos(angle))
		for row in 2:
			strip.set_uv(Vector2(along, float(row)))
			strip.add_vertex(out * lerpf(inner, reach, float(row)))
	mesh = strip.commit()
	_material = ShaderMaterial.new()
	_material.shader = SHADER
	material_override = _material
	layers = 2
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_show()

func _process(delta: float) -> void:
	_time += delta
	if _time >= SWEEP_TIME + FADE_TIME:
		queue_free()
		return
	_show()

func _show() -> void:
	var sweep: float = clampf(_time / SWEEP_TIME, 0.0, 1.0)
	_material.set_shader_parameter("head", lerpf(0.25, 1.0, 1.0 - pow(1.0 - sweep, 2.0)))
	_material.set_shader_parameter("fade", 1.0 - clampf((_time - SWEEP_TIME) / FADE_TIME, 0.0, 1.0))
