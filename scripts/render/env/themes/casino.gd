extends RefCounted
## Sci-fi casino: plum carpet, gold trim and neon, with a red carpet running between the doors.

const NAME := "SCI-FI CASINO"
const TONES: Dictionary = {
	"glow_green": "ff4ab8", "glow_amber": "ffb840", "screen": "4a2a8a", "yellow": "c09a3e", "brass": "8a6a2a",
	"cardboard": "5a3226", "rust": "6a1422", "iron": "3a3048", "cloth": "7a1e3a", "verdigris": "3a8a5a", "sewage": "174a36",
	"red": "8e1c2c", "green": "1f6a4a", "dark": "2a2234", "black": "16121c", "white": "c8bca8", "purple": "5a2e7a",
	"teal": "2a6a78", "blue": "2e3a7a", "grey": "5e5668", "steel": "7e7688", "stone": "4a4050", "paintred": "7a1a2a",
}
const LAMP: Array = [Color("ffb860"), Color(1.0, 0.7, 0.45)]
const MOOD: Dictionary = {"baked": Vector3(0.98, 0.9, 1.02), "edge": 0.25, "ambient": [Color(0.3, 0.24, 0.34), 0.7],
	"key": [Color(1.0, 0.9, 0.86), 0.5], "shade": 0.9, "fill": [Color(1.0, 0.6, 0.8), 1.2], "lamps": 1.1, "bloom": 0.5}
const HATCH: Array = ["3a3048", "5a1422", "c09a3e", "1c1624", "0e0a12", "ff4ab8", 0.011, 0.05, [
	[0.28, 0.0, 0.3, 0.3, 2, 0.785], [0.28, 0.0, 0.2, 0.2, 3, 0.785], [0.28, 0.0, 0.1, 0.1, 5, 0.785],
	[0.28, 0.42, 0.4, 0.04, 2], [0.28, -0.42, 0.4, 0.04, 2], [0.28, 0.32, 0.12, 0.12, 2, 0.785], [0.28, -0.32, 0.12, 0.12, 2, 0.785],
]]

const LOOK: Dictionary = {
	"walk": {"half": 1.2, "hub": 2.2, "always": true, "round": 0.25, "repeat": 4.0, "shape": 0.0, "chase": 3.0},
	"base": [[0, 50], [1, 30], [2, 4], [3, 5]],
	"rooms": {"shop": [[13, 10]], "item": [[14, 10]], "boss": [[11, 10]], "cache": [[5, 3], [15, 1]], "challenge": [[1, 6], [4, 2]]},
	"zones": {
		"holo": [[10], 0.8, true], "island": [[4], 0.8, true],
		"roulette": [[8], 0.8, true], "cards": [[8], 0.8, true], "dice": [[8], 0.8, true],
		"bar": [[6], 1.6], "slots": [[4], 1.4], "slots2": [[4], 1.4],
		"cage": [[12], 1.4], "booth": [[7], 1.2], "wheel": [[5, 15], 1.6],
		"boss-pillar": [[9], 0.6, true], "boss-gate": [[5], 1.4], "item-post": [[9], 0.4, true],
	},
	"rim": 5, "patches": [8, 13], "turn_zones": false,
	"chase": "glow_green", "wear": 0.06, "wall_light": 0.6, "lamp_off": "brass",
	"plaza": Rect2(-6.8, -3.6, 13.6, 7.4),
	"glows": {
		"holo": [Color(0.4, 0.8, 1.0), 0.0, 1.1], "island": [Color(1.0, 0.35, 0.75), 0.0, 1.1],
		"wheel": [Color(1.0, 0.75, 0.35), 1.4, 1.5], "slots": [Color(1.0, 0.35, 0.75), 1.5, 1.4],
		"bar": [Color(1.0, 0.7, 0.4), 1.5, 1.4], "slots2": [Color(0.5, 0.7, 1.0), 1.5, 1.2],
		"cage": [Color(1.0, 0.8, 0.45), 1.3, 1.2], "roulette": [Color(1.0, 0.8, 0.5), 0.0, 1.0],
	},
}

## Furniture groups, each [full, small]. Pieces stand side by side; a number leaves a gap and "a|b" picks one.
const GROUPS: Dictionary = {
	"lead": [[["slots", "slots", "coins|chips"], ["slots2", "coins"]]],
	"walls": [
		[["bar", "cart"], ["kiosk", "cart"]],
		[["planter", "wheel", "planter"], ["wheel"]],
		[["cage", "gold|safe"], ["cage"]],
		[["booth", "table"], ["kiosk", "table"]],
		[["slots2", "slots2", "chips"], ["slots2"]],
		[["kiosk", 0.3, "kiosk", "cases"], ["kiosk", "case"]],
		[["planter", "booth", "planter"], ["slots2", "planter"]],
	],
	"open": [
		[["table|chips", "roulette", "cart"], ["roulette"], true],
		[["cards", "chips|table"], ["cards"], true],
		[["island", "coins"], ["island"], true],
		[["holo"], ["holo"], true],
		[["cart", "dice"], ["dice"], true],
	],
	"arena": [
		[["slots", "slots"], ["slots2"]], [["wheel"], ["kiosk"]], [["cage", "gold"], ["slots2"]],
		[["bar"], ["slots2"]], [["slots2", "kiosk"], ["kiosk"]],
	],
	"store": ["cases", "gifts", "gold", "chips", "safe"],
	"small": ["case", "coins", "table", "cart"],
	"hazard": "cell",
	"mimic": ["case", "cases", "gifts", "safe"],
}

const SHAPES: Dictionary = {
	"challenge": [[-14, -6], [-8, -12], [8, -12], [14, -6], [14, 6], [8, 12], [-8, 12], [-14, 6]],
	"shop": [[-8, -7], [8, -7], [10, -5], [10, 5], [8, 7], [-8, 7], [-10, 5], [-10, -5]],
	"item": [[-6, -10], [6, -10], [10, -6], [10, 6], [6, 10], [-6, 10], [-10, 6], [-10, -6]],
	"boss": [[-12, -14], [12, -14], [18, -8], [18, 8], [12, 14], [-12, 14], [-18, 8], [-18, -8]],
}

## Special rooms. Fixed pieces are [kind, x, z, yaw in degrees] for the east side and are mirrored west.
const SPECIAL: Dictionary = {
	"sign": ["PRIZE COUNTER", Color("ffc860")],
	"lights": {"shop": Color(1.0, 0.78, 0.45), "item": Color(0.55, 0.7, 1.0), "boss": Color(1.0, 0.35, 0.4)},
	"heap": Vector3(1.1, 2.1, 0.9),
	"post": Vector2(4.6, 4.6), "pillar": Vector2(9.0, 6.5),
	"low": ["rope", 9.5],
	"shop": [["shop-shelf-small", 5.6, -6.55, 0.0], ["shop-heap", 7.4, -6.3, 0.0], ["shop-shelf", 9.55, -3.3, -90.0], ["shop-shelf", 9.55, 3.3, -90.0]],
	"item": [["kiosk", 4.2, -9.45, 0.0], ["planter", 7.6, -7.6, 0.0], ["slots2", 9.0, -4.3, -90.0]],
	"boss": [["slots", 7.5, -13.0, 0.0], ["wheel", 10.4, -13.3, 0.0], ["cage", 17.3, -6.2, -90.0], ["rope", 7.5, 13.6, 180.0]],
	"lit": {"shop": [Vector2(8.2, 3.0)], "item": [Vector2(7.6, -4.3)], "boss": [Vector2(8.5, -11.0), Vector2(15.5, -6.2)]},
	"props": {
		"shop": [["gifts", -7.0, 6.3, 0.0], ["gold", -5.6, 6.35, 0.1], ["chips", -4.3, 6.4, -0.1], ["case", -3.1, 6.4, 0.0], ["cart", 3.4, 6.4, 0.0]],
		"item": [["gold", -5.0, 9.3, 0.0], ["safe", -3.6, 9.35, 0.1], ["gifts", 5.0, 9.3, 0.0], ["chips", 3.6, 9.35, 0.0], ["cases", 9.4, 4.2, -1.57], ["safe", -9.35, 4.2, 1.57], ["coins", 7.4, 7.4, 0.0], ["coins", -7.4, 7.4, 0.0]],
	},
}
