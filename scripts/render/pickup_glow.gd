extends MeshInstance3D
## Small fan of light rays behind a pickup lying on the floor. One shared material per kind.

const SHADER: Shader = preload("res://scripts/render/pickup_glow.gdshader")
## Colour, width in metres and strength for each look.
const LOOKS: Dictionary = {
	"heart": [Color(1.0, 0.28, 0.24), 1.5, 0.45],
	"half": [Color(1.0, 0.28, 0.24), 1.35, 0.45],
	"container": [Color(1.0, 0.36, 0.32), 2.4, 1.0],
	"module": [Color(1.0, 0.3, 0.65), 2.0, 1.0],
	"scrap": [Color(1.0, 0.72, 0.28), 1.35, 0.45],
	"key": [Color(1.0, 0.8, 0.3), 1.8, 0.45],
	"data": [Color(0.66, 0.45, 1.0), 2.2, 1.0],
	"netcoin": [Color(0.25, 1.0, 0.55), 2.2, 1.0],
	"shield": [Color(0.25, 0.8, 1.0), 2.2, 1.0],
	"ammo": [Color(1.0, 0.58, 0.2), 2.1, 1.0],
	"weapon": [Color(0.45, 0.85, 1.0), 2.6, 1.0],
	"chip": [Color(0.45, 0.85, 1.0), 2.1, 1.0],
}
const ABOVE_FLOOR := 0.05

static var _quad: QuadMesh
static var _paints: Dictionary = {}
static var _middles: Dictionary = {}

## `look` is the pickup's model, already placed. `id` tells weapons and chips apart.
func _init(kind: String = "scrap", look: Node3D = null, id: String = "") -> void:
	name = "Glow"
	if _quad == null:
		_quad = QuadMesh.new()
	mesh = _quad
	material_override = _paint(kind if LOOKS.has(kind) else "chip")
	var key := kind + "/" + id
	if not _middles.has(key):
		_middles[key] = _middle(look) if look != null else Vector3(0, 0.45, 0)
	position = _middles[key]
	rotation.y = randf() * TAU
	scale.y = maxf(position.y - ABOVE_FLOOR, 0.01)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	custom_aabb = AABB(Vector3(-2.5, -1.5, -2.5), Vector3(5.0, 3.0, 5.0))

## Middle of everything the model draws, in its parent's space.
static func _middle(look: Node3D) -> Vector3:
	var box := AABB()
	var found := false
	var todo: Array = [[look, look.transform]]
	while not todo.is_empty():
		var pair: Array = todo.pop_back()
		var node: Node = pair[0]
		var at: Transform3D = pair[1]
		if node is GeometryInstance3D and (node as Node3D).visible:
			var part: AABB = at * (node as GeometryInstance3D).get_aabb()
			if part.size != Vector3.ZERO:
				box = box.merge(part) if found else part
				found = true
		for child in node.get_children():
			if child is Node3D and (child as Node3D).visible:
				todo.append([child, at * (child as Node3D).transform])
	return box.get_center() if found else look.position

static func _paint(kind: String) -> ShaderMaterial:
	if not _paints.has(kind):
		var paint := ShaderMaterial.new()
		paint.shader = SHADER
		paint.set_shader_parameter("colour", LOOKS[kind][0])
		paint.set_shader_parameter("size", LOOKS[kind][1])
		paint.set_shader_parameter("power", LOOKS[kind][2])
		_paints[kind] = paint
	return _paints[kind]
