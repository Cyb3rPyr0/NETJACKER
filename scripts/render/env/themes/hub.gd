extends RefCounted
## J4ck's hideout between runs. Built like the later floors but never dealt as one.
## Its floor is one painting of the whole plan, and each wing has walls of its own.

const TONES: Dictionary = {
	"white": "aab2bc", "grey": "5a6276", "steel": "7a8498", "dark": "2c3044", "black": "14151e",
	"teal": "2c7c88", "red": "a8323a", "green": "3a7048", "yellow": "c09428", "blue": "34508c",
	"cardboard": "7a5438", "orange": "c0602a", "glow_cyan": "35d6ff", "glow_green": "5cf07a",
	"glow_red": "ff3a9a", "glow_amber": "ffb030", "screen": "123a58", "glass": "4a7a98",
	"purple": "5a3a86", "chrome": "aab4be",
	"iron": "4a4e62", "rust": "5e3e2c", "brass": "a8783a", "stone": "2a2e3a", "sewage": "3a5560",
	"verdigris": "101020", "paintred": "6a3e48", "cloth": "5f9cb0",
}
const LOOK: Dictionary = {
	"walk": {"half": 1.2}, "base": [], "zones": {},
	"rush": "verdigris", "view": 2, "chase": "glow_red", "wear": 0.12, "wall_light": 0.62, "lamp_off": "grey",
	"gain": 1.0,
	# The area the floor painting covers.
	"painting": Rect2(-15.0, -12.0, 32.0, 20.0),
}
const WALLS: Dictionary = {
	"gate": ["i"],
	"garage": ["f", "e", "a", "b", "f", "e"],
	"ops": ["b", "h", "g", "b", "h"],
	"lounge": ["b", "b", "b", "c", "b"],
	"deck": ["b", "d", "b", "c", "a"],
}

## The wall panel for a spot on the outline, and whether its lamp is on.
static func panel(at: Vector2, i: int) -> Array:
	var wing := "deck"
	if absf(at.x) < 3.6 and at.y < -9.6:
		wing = "gate"
	elif at.x < -3.6 and at.y < -0.5:
		wing = "garage"
	elif at.x > 10.4 or (at.x > 9.6 and at.y < -4.0):
		wing = "lounge"
	elif at.x > 3.0:
		wing = "ops"
	var mix: Array = WALLS[wing]
	var id: String = mix[i % mix.size()]
	return [id, wing == "gate" or (id != "b" and i % 3 == 0)]
