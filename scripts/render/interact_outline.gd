extends RefCounted
## Turns a small glowing rim on while an item can be taken with interact.

const SHADER: Shader = preload("res://scripts/render/interact_outline.gdshader")
const WIDTH := 0.02
const COLOUR := Color(1.0, 1.0, 1.0)

static var _paint: ShaderMaterial


static func set_on(root: Node, on: bool) -> void:
	if root == null or not is_instance_valid(root):
		return
	if _paint == null:
		_paint = ShaderMaterial.new()
		_paint.shader = SHADER
		_paint.set_shader_parameter("width", WIDTH)
		_paint.set_shader_parameter("line_color", COLOUR)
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
			if ink == _paint:
				if not on:
					material.next_pass = null
				continue
			if ink != null:
				if on:
					ink.next_pass = _paint
				elif ink.next_pass == _paint:
					ink.next_pass = null
			elif on:
				material.next_pass = _paint
