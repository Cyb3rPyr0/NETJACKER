extends RefCounted
## The hall of records east of the hideout. Built like the hideout and never dealt as a floor.

const TONES: Dictionary = {
	"white": "8490a8", "grey": "46506a", "steel": "5c6a88", "dark": "262c44", "black": "10121e",
	"blue": "28346a", "purple": "5a3a96", "chrome": "a4b4cc", "brass": "b08a40", "cloth": "4a4a9a",
	"glow_cyan": "35c8ff", "glow_green": "a870ff", "glow_red": "ff3a9a", "glow_amber": "ffc040",
	"screen": "10244a", "glass": "4a6a98", "verdigris": "0a1024", "stone": "2a2e3a",
}
const LAMP: Array = [Color("8ad8ff"), Color(0.55, 0.78, 1.0)]
const MOOD: Dictionary = {"baked": Vector3(0.8, 0.82, 0.98), "edge": 0.22, "ambient": [Color(0.24, 0.26, 0.42), 0.7],
	"key": [Color(0.86, 0.9, 1.0), 0.5], "shade": 1.0, "fill": [Color(0.7, 0.8, 1.0), 1.6], "lamps": 0.9, "bloom": 0.5}
const LOOK: Dictionary = {
	"walk": {"half": 1.2}, "base": [], "zones": {},
	"rush": "verdigris", "view": 3, "chase": "glow_green", "wear": 0.06, "wall_light": 0.62, "lamp_off": "grey",
	"gain": 0.9, "lane": 0.0, "ripple": Vector3(0.0, 1.5, 0.5),
	"painting": Rect2(-11.0, -8.0, 22.0, 16.0),
}
const WALLS: Array[String] = ["b", "a", "d", "c", "a", "e", "b", "c"]

static func panel(_at: Vector2, i: int) -> Array:
	var id: String = WALLS[i % WALLS.size()]
	return [id, i % 3 == 0]
