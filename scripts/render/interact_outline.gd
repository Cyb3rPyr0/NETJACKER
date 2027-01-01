extends RefCounted
## Turns a small glowing rim on while an item can be taken with interact.

const SHADER: Shader = preload("res://scripts/render/interact_outline.gdshader")
## Extra local width past the black ink, so the white rim sits just outside it.
const MARGIN := 0.0035
## Local rim when the item has no ink line.
const BARE := 0.006
const COLOUR := Color(1.0, 1.0, 1.0)


static func set_on(root: Node, on: bool) -> void:
	if root == null or not is_instance_valid(root):
		return
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.name == "Glow":
			continue
		if mesh.material_override != null:
			mesh.material_override = _touch(mesh.material_override, on)
			continue
		var seen: Dictionary = {}
		for i in mesh.get_surface_override_material_count():
			var material := mesh.get_surface_override_material(i)
			if material == null or seen.has(material):
				continue
			seen[material] = true
			mesh.set_surface_override_material(i, _touch(material, on))


static func _touch(material: Material, on: bool) -> Material:
	# Chip paints are shared. Give this mesh its own copy before chaining a rim.
	if material is StandardMaterial3D and not material.has_meta("interact_copy"):
		material = material.duplicate()
		material.set_meta("interact_copy", true)
	if _ours(material.next_pass):
		if not on:
			material.next_pass = null
		return material
	var ink: Material = material.next_pass
	if ink != null:
		if on:
			if not _ours(ink.next_pass):
				ink.next_pass = _make_rim(ink)
		elif _ours(ink.next_pass):
			ink.next_pass = null
		return material
	if on:
		material.next_pass = _make_rim(null)
	elif _ours(material.next_pass):
		material.next_pass = null
	return material


static func _make_rim(ink: Material) -> ShaderMaterial:
	var ink_width := 0.0
	if ink is ShaderMaterial:
		var found: Variant = (ink as ShaderMaterial).get_shader_parameter("width")
		if found != null:
			ink_width = float(found)
	var rim := ShaderMaterial.new()
	rim.shader = SHADER
	rim.set_shader_parameter("width", ink_width + MARGIN if ink_width > 0.0 else BARE)
	rim.set_shader_parameter("line_color", COLOUR)
	return rim


static func _ours(material: Material) -> bool:
	return material is ShaderMaterial and (material as ShaderMaterial).shader == SHADER
