extends Object
## The grey crates, barrels and stash cabinets that stand in rooms.
## solid: collision size. crates: [centre, size, yaw in degrees] of every crate in the model.

const Toon := preload("res://scripts/render/test_toon.gd")
const BRIGHTEN: float = 1.5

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
		"model": preload("res://assets/models/props/wood-crate.glb"), "solid": Vector3(0.78, 0.72, 0.78), "health": 2.0,
		"crates": [[Vector3(0.0, 0.34, 0.0), Vector3(0.72, 0.64, 0.72), 0.0]],
	},
	"wood-stack": {
		"model": preload("res://assets/models/props/wood-stack.glb"), "solid": Vector3(0.86, 1.05, 0.72), "health": 3.0,
		"crates": [[Vector3(0.0, 0.28, 0.0), Vector3(0.78, 0.52, 0.64), 0.0], [Vector3(0.06, 0.78, 0.04), Vector3(0.58, 0.46, 0.50), 14.0]],
	},
	"toxic-barrel": {"model": preload("res://assets/models/props/toxic-barrel.glb"), "solid": Vector3(0.66, 0.96, 0.66), "health": 2.0},
}

static func build(kind: String) -> Node3D:
	var model: Node3D = (PROPS[kind]["model"] as PackedScene).instantiate() as Node3D
	Toon.paint(model, BRIGHTEN, 0.012, Toon.GREYS)
	return model

## A loose grey piece for when a prop breaks.
static func piece(mesh: Mesh, paint: String) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.layers = Toon.DRAW_LAYER
	part.material_override = Toon.single(paint, BRIGHTEN, 0.014, Toon.GREYS)
	return part
