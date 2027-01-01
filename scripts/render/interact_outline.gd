extends RefCounted
## Turns a small glowing rim on while an item can be taken with interact.

const SHADER: Shader = preload("res://scripts/render/interact_outline.gdshader")
## Rim and halo widths in metres, kept small so the item still reads.
const WIDTH := 0.014
const GLOW := 0.026
const GLOW_ALPHA := 0.34
const COLOUR := Color(1.0, 1.0, 1.0)

static var _paint: ShaderMaterial
static var _glow: ShaderMaterial


static func set_on(root: Node, on: bool) -> void:
	if root == null or not is_instance_valid(root):
		return
	_ready_paint()
	var seen: Dictionary = {}
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.name == "Glow":
			continue
		for i in mesh.get_surface_override_material_count():
			var material := mesh.get_surface_override_material(i)
			if material == null or seen.has(material):
				continue
			seen[material] = true
			var ink: Material = material.next_pass
			if _ours(ink):
				if not on:
					material.next_pass = null
				continue
			if ink != null:
				if on:
					ink.next_pass = _paint
				elif _ours(ink.next_pass):
					ink.next_pass = null
			elif on:
				material.next_pass = _paint


static func _ready_paint() -> void:
	if _paint != null:
		return
	_glow = ShaderMaterial.new()
	_glow.shader = SHADER
	_glow.set_shader_parameter("width", GLOW)
	_glow.set_shader_parameter("line_color", COLOUR)
	_glow.set_shader_parameter("alpha", GLOW_ALPHA)
	_paint = ShaderMaterial.new()
	_paint.shader = SHADER
	_paint.set_shader_parameter("width", WIDTH)
	_paint.set_shader_parameter("line_color", COLOUR)
	_paint.set_shader_parameter("alpha", 1.0)
	_paint.next_pass = _glow


static func _ours(material: Material) -> bool:
	return material == _paint or material == _glow
