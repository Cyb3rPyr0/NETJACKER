extends Object
## Halo around the parts of the player model that are already blue. Nothing else is lit.

const SHADER: Shader = preload("res://scripts/render/test_player_glow.gdshader")
const DRAW_LAYER: int = 2
const LIT_MATERIAL: String = "cyan"
const CORE_LIGHT: float = 2.4
const LAYERS: int = 8
## Halo size in metres. The eyes stay tight so the mask still reads.
const SIZE: float = 0.115
const EYE_SIZE: float = 0.045
const STRENGTH: float = 0.18
## The arm markings are long and always in view, so they shine much less than the eyes and chest.
const ARM_LIGHT: float = 0.9
const ARM_SIZE: float = 0.06
const ARM_STRENGTH: float = 0.07

static func add(model: Node3D) -> void:
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var source := node as MeshInstance3D
		for surface in source.mesh.get_surface_count():
			if source.mesh.surface_get_material(surface).resource_name != LIT_MATERIAL:
				continue
			var arm: bool = source.name.begins_with("sleeve")
			(source.get_surface_override_material(surface) as ShaderMaterial).set_shader_parameter("self_light", ARM_LIGHT if arm else CORE_LIGHT)
			var halo := MeshInstance3D.new()
			halo.name = "%sGlow" % source.name
			halo.mesh = rounded(source.mesh, surface)
			if arm:
				halo.material_override = _layers(ARM_SIZE, ARM_STRENGTH)
			else:
				halo.material_override = _layers(EYE_SIZE if source.name.begins_with("mask") else SIZE, STRENGTH)
			halo.layers = DRAW_LAYER
			halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			source.get_parent().add_child(halo)
			halo.transform = source.transform
			halo.skin = source.skin
			halo.skeleton = source.skeleton

static func _layers(size: float, strength: float) -> ShaderMaterial:
	var next: ShaderMaterial = null
	for i in LAYERS:
		var share: float = float(i + 1) / LAYERS
		var layer := ShaderMaterial.new()
		layer.shader = SHADER
		layer.set_shader_parameter("grow", size * share)
		layer.set_shader_parameter("strength", strength * (1.15 - share))
		layer.next_pass = next
		next = layer
	return next

## Hard edges split when they grow, so corners share one averaged normal here.
static func rounded(mesh: Mesh, surface: int) -> ArrayMesh:
	var arrays: Array = mesh.surface_get_arrays(surface)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var sums: Dictionary = {}
	for i in points.size():
		var key: Vector3i = Vector3i((points[i] * 5000.0).round())
		sums[key] = (sums.get(key, Vector3.ZERO) as Vector3) + normals[i]
	for i in points.size():
		normals[i] = (sums[Vector3i((points[i] * 5000.0).round())] as Vector3).normalized()
	arrays[Mesh.ARRAY_NORMAL] = normals
	var rounded := ArrayMesh.new()
	rounded.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return rounded
