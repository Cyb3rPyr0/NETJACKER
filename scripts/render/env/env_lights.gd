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
