extends RefCounted
## The records bay east of the workshop. Built like the assembly plant and never dealt as a floor.

const TONES: Dictionary = {
	"white": "d5dde0", "grey": "7d868c", "steel": "8e99a2", "dark": "2c343c", "black": "14181c",
	"teal": "2f7c78", "red": "a33a32", "green": "3d7a48", "yellow": "c4a034", "blue": "2f4e78", "orange": "c06a2a",
	"iron": "555c62", "stone": "6e6a62", "brass": "9a7a3a", "chrome": "c0c8d0",
	"glow_cyan": "35d6ff", "glow_green": "5cf0c8", "glow_red": "ff3a9a", "glow_amber": "ffb040",
	"screen": "1a5f86", "glass": "4a8ea0", "verdigris": "4a6a62",
}
const LAMP: Array = [Color("d8f4ff"), Color(0.72, 0.88, 1.0)]
const MOOD: Dictionary = {"baked": Vector3(0.66, 0.68, 0.74), "edge": 0.36, "ambient": [Color(0.22, 0.26, 0.33), 0.50],
	"key": [Color(0.92, 0.95, 1.0), 0.38], "shade": 0.9, "fill": [Color(0.75, 0.88, 1.0), 0.90], "lamps": 0.86, "bloom": 0.36}
const LOOK: Dictionary = {
	"walk": {"half": 1.2}, "base": [], "zones": {},
	"rush": "verdigris", "view": 3, "chase": "glow_cyan", "wear": 0.08, "wall_light": 0.50, "lamp_off": "grey",
	"gain": 0.9, "lane": 0.0,
	"painting": Rect2(-11.0, -8.0, 22.0, 16.0),
}
const WALLS: Array[String] = ["b", "a", "d", "c", "a", "e", "b", "c"]

static func panel(_at: Vector2, i: int) -> Array:
	var id: String = WALLS[i % WALLS.size()]
	return [id, i % 3 == 0]
