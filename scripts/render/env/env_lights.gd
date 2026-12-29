class_name EnvLights
extends RefCounted
## One real light in front of every long lamp in the walls and the floor. The room between them stays dark.

const WALL := {"energy": 2.0, "reach": 5.6}
const DOOR := {"energy": 1.5, "reach": 4.2}
const FLOOR := {"energy": 1.1, "reach": 3.4}
## Lamp paint and the light it throws, for each kind of room.
const COLOURS: Dictionary = {
	"fight": [Color("fba21c"), Color(1.0, 0.68, 0.36)],
	"lounge": [Color("fba21c"), Color(1.0, 0.62, 0.32)],
	"shop": [Color("ffd45a"), Color(1.0, 0.84, 0.5)],
	"item": [Color("35d6ff"), Color(0.4, 0.82, 1.0)],
	"boss": [Color("ff3a2a"), Color(1.0, 0.36, 0.26)],
	"cache": [Color("4dff88"), Color(0.72, 1.0, 0.8)],
	"undercity": [Color("c4a15a"), Color(0.86, 0.7, 0.4)],
	"clinic": [Color("35d6ff"), Color(0.45, 0.85, 1.0)],
	"vault": [Color("35d6ff"), Color(0.35, 0.7, 1.0)],
}

## `lamps` holds {at, kind} for every lit piece, and `theme` when it does not match the room.
static func build(parent: Node3D, lamps: Array[Dictionary], theme: String) -> void:
	var root := Node3D.new()
	root.name = "EnvLights"
	parent.add_child(root)
	for lamp in lamps:
		var kind: Dictionary = lamp.kind
		var light := OmniLight3D.new()
		light.position = lamp.at
		light.light_color = COLOURS[lamp.theme if lamp.get("theme", "") != "" else theme][1]
		light.light_energy = kind.energy
		light.omni_range = kind.reach
		light.shadow_enabled = false
		root.add_child(light)
		if theme == "undercity" and lamp.at.y > 1.4:
			light.light_color = Color(1.0, 0.58, 0.24)
			light.light_energy = 4.2
			light.omni_range = 8.5
			_sconce(root, lamp.at)
	var world := root.get_viewport().get_world_3d()
	if world != null and world.environment != null:
		if theme == "undercity":
			world.environment.ambient_light_energy = 0.42
			world.environment.ambient_light_color = Color(0.18, 0.12, 0.07)
		else:
			world.environment.ambient_light_energy = 0.7
			world.environment.ambient_light_color = Color(0.28, 0.26, 0.3)
	var key := parent.get_node_or_null("KeyLight") as DirectionalLight3D
	if key != null:
		key.light_energy = 0.08 if theme == "undercity" else 0.54
	var fill := parent.get_node_or_null("FillLight") as OmniLight3D
	if fill != null:
		fill.light_energy = 0.15 if theme == "undercity" else 2.1
		if theme != "undercity":
			fill.light_color = Color(1.0, 0.72, 0.42)

static func _sconce(root: Node3D, at: Vector3) -> void:
	var packed: PackedScene = load("res://assets/models/props/torch-sconce.glb")
	var model: Node3D = packed.instantiate() as Node3D
	EnvBiome._panel_paint(model)
	model.position = at
	# The bracket was built pointing toward local -Z after the Y-up export.
	var flat := Vector3(at.x, 0.0, at.z)
	if flat.length() > 0.1:
		model.rotation.y = atan2(flat.x, flat.z)
	root.add_child(model)
