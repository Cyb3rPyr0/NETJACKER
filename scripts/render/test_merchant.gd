extends Object
## The robot who runs the shop. He looks along +Z, towards the wares.

const Toon := preload("res://scripts/render/test_toon.gd")
const MODEL: PackedScene = preload("res://assets/models/merchant.glb")
## Collision, in metres. He is 1.8 tall and 0.72 across the arms.
const RADIUS: float = 0.4
const HEIGHT: float = 1.8
## The shop lamps add to his own light. At full strength the cream turns white.
const BRIGHTEN: float = 0.76

## Dark, mid, light and highlight per material name, from his own sheet.
const TONES: Dictionary = {
	"cream": ["b0a892", "ccc4ac", "e2dcc6", "f0ecdc"],
	"black": ["0a0a0c", "121214", "1c1c1e", "28282a"],
	"metal": ["1c1c1e", "2c2c30", "404044", "58585c"],
	"dark": ["08080a", "0e0e10", "161618", "202022"],
	"yellow": ["ffec46", "ffec46", "ffec46", "ffec46"],
}

const LINES: Array[String] = [
	"Scrap talks. What do you need?",
	"Prices are set. Complaining is free.",
	"Buy it or leave it. The floor is hungry.",
	"One reroll. After that, live with it.",
	"Keys, guns, chrome. I sell all three.",
]

static func line() -> String:
	return LINES[randi() % LINES.size()]

static func build() -> Node3D:
	var model: Node3D = MODEL.instantiate() as Node3D
	model.name = "Merchant"
	Toon.paint(model, BRIGHTEN, 0.006, TONES, 0.006)
	return model
