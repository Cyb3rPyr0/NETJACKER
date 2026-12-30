extends Object
## The grey crates, barrels and stash cabinets that stand in rooms.
## solid: collision size. crates: [centre, size, yaw in degrees] of every crate in the model.

const Toon := preload("res://scripts/render/test_toon.gd")
const BRIGHTEN: float = 1.5
const WOOD: Shader = preload("res://scripts/render/test_wood.gdshader")
const WOOD_KINDS: Array[String] = ["wood", "iron", "rope", "hollow", "stencil", "toxic", "glow"]

static var _woods: Dictionary = {}

const PROPS: Dictionary = {
	"boxes-a": {
		"model": preload("res://assets/models/props/boxes-a.glb"), "solid": Vector3(0.76, 0.8, 0.76), "health": 2.0,
		"crates": [[Vector3(0.0, 0.34, 0.0), Vector3(0.72, 0.64, 0.72), 0.0]],
	},
	"boxes-b": {
		"model": preload("res://assets/models/props/boxes-b.glb"), "solid": Vector3(0.82, 1.0, 0.68), "health": 3.0,
		"crates": [[Vector3(0.0, 0.28, 0.0), Vector3(0.78, 0.52, 0.64), 0.0], [Vector3(0.06, 0.78, 0.04), Vector3(0.58, 0.46, 0.50), 14.0]],
	},
	"boxes-c": {
		"model": preload("res://assets/models/props/boxes-c.glb"), "solid": Vector3(1.08, 0.9, 0.7), "health": 3.0,
		"crates": [[Vector3(0.34, 0.22, 0.08), Vector3(0.46, 0.40, 0.42), -22.0], [Vector3(-0.08, 0.68, -0.02), Vector3(0.40, 0.34, 0.36), 18.0], [Vector3(-0.16, 0.26, -0.04), Vector3(0.58, 0.48, 0.52), 0.0]],
	},
	"oil-barrel": {"model": preload("res://assets/models/props/oil-barrel.glb"), "solid": Vector3(0.62, 0.9, 0.62), "health": 2.0},
	"secret": {"model": preload("res://assets/models/props/cabinet.glb"), "solid": Vector3(0.9, 1.1, 0.54), "health": 3.0},
	"explosive-barrel": {"model": preload("res://assets/models/props/explosive-barrel.glb"), "solid": Vector3(0.7, 0.9, 0.7), "health": 2.0},
	"wood-crate": {
		"model": preload("res://assets/models/props/wood-crate.glb"), "solid": Vector3(0.8, 0.78, 0.8), "health": 2.0,
		"crates": [[Vector3(0.0, 0.4, 0.0), Vector3(0.8, 0.74, 0.8), 0.0]],
	},
	"wood-stack": {
		"model": preload("res://assets/models/props/wood-stack.glb"), "solid": Vector3(0.92, 1.03, 0.7), "health": 3.0,
		"crates": [[Vector3(0.0, 0.28, 0.0), Vector3(0.92, 0.56, 0.7), 0.0], [Vector3(0.08, 0.8, -0.03), Vector3(0.56, 0.46, 0.5), 14.0]],
	},
	"wood-pile": {
		"model": preload("res://assets/models/props/wood-pile.glb"), "solid": Vector3(1.15, 0.8, 0.8), "health": 3.0,
		"crates": [[Vector3(-0.24, 0.45, -0.06), Vector3(0.62, 0.6, 0.62), -6.0], [Vector3(0.33, 0.33, 0.12), Vector3(0.42, 0.36, 0.42), 12.0]],
	},
	"wood-tall": {
		"model": preload("res://assets/models/props/wood-tall.glb"), "solid": Vector3(0.7, 0.9, 0.7), "health": 2.0,
		"crates": [[Vector3(0.0, 0.45, 0.0), Vector3(0.7, 0.9, 0.7), 0.0]],
	},
	"toxic-barrel": {"model": preload("res://assets/models/props/toxic-barrel.glb"), "solid": Vector3(0.66, 0.96, 0.66), "health": 2.0},
}

static func build(kind: String) -> Node3D:
	var model: Node3D = (PROPS[kind]["model"] as PackedScene).instantiate() as Node3D
	if kind.begins_with("wood") or kind == "toxic-barrel":
		for node in model.find_children("*", "MeshInstance3D", true, false):
			var mesh := node as MeshInstance3D
			mesh.layers = Toon.DRAW_LAYER
			for i in mesh.mesh.get_surface_count():
				mesh.set_surface_override_material(i, _wood(mesh.mesh.surface_get_material(i).resource_name, false))
		return model
	Toon.paint(model, BRIGHTEN, 0.012, Toon.GREYS)
	return model

static func _wood(key: String, loose: bool) -> ShaderMaterial:
	var id: String = key + str(loose)
	if not _woods.has(id):
		var material := ShaderMaterial.new()
		material.shader = WOOD
		material.set_shader_parameter("kind", maxi(WOOD_KINDS.find(key), 0))
		material.set_shader_parameter("loose", loose)
		if key != "hollow" and key != "stencil" and key != "glow":
			var outline := ShaderMaterial.new()
			outline.shader = Toon.OUTLINE
			outline.set_shader_parameter("width", 0.01 if loose else 0.006)
			material.next_pass = outline
		_woods[id] = material
	return _woods[id]

## A loose grey piece for when a prop breaks.
static func piece(mesh: Mesh, paint: String) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.layers = Toon.DRAW_LAYER
	if paint.begins_with("plank"):
		part.material_override = _wood(paint.trim_prefix("plank-") if paint != "plank" else "wood", true)
		return part
	part.material_override = Toon.single(paint, BRIGHTEN, 0.014, Toon.GREYS)
	return part
