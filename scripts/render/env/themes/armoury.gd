extends RefCounted
## The firing range west of the hideout. Built like the hideout and never dealt as a floor.

const TONES: Dictionary = {
	"white": "9c988f", "grey": "55585e", "steel": "737880", "dark": "30333a", "black": "15161a",
	"red": "a8342c", "yellow": "c49a28", "orange": "c8642a", "teal": "2c7c88", "iron": "4c4e54",
	"stone": "3a3a40", "sewage": "4c5a38", "brass": "b88a3a", "chrome": "aab0b8",
	"glow_cyan": "35d6ff", "glow_green": "5cf07a", "glow_red": "ff4030", "glow_amber": "ff9a30", "screen": "1a2a34",
}
const LAMP: Array = [Color("ffd8a8"), Color(1.0, 0.82, 0.64)]
const MOOD: Dictionary = {"baked": Vector3(1.0, 0.98, 0.98), "edge": 0.2, "ambient": [Color(0.3, 0.29, 0.32), 0.7],
	"key": [Color(1.0, 0.95, 0.9), 0.55], "shade": 1.0, "fill": [Color(1.0, 0.85, 0.7), 1.8], "lamps": 0.9, "bloom": 0.4}
const LOOK: Dictionary = {
	"walk": {"half": 1.2}, "base": [], "zones": {},
	"chase": "glow_red", "wear": 0.16, "wall_light": 0.62, "lamp_off": "grey", "clean": false,
	"gain": 0.85, "lane": 0.0,
	"painting": Rect2(-14.0, -9.0, 28.0, 18.0),
}

static func panel(at: Vector2, i: int) -> Array:
	var mix: Array = ["b", "a", "d", "b", "e"] if at.x < 4.5 else ["c", "a", "e", "c", "d"]
	return [mix[i % mix.size()], i % 3 == 0]
