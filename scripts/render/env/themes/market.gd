extends RefCounted
## Neon market: a night street of stalls, vending machines and neon signs, with a lit road between the doors.

const NAME := "NEON MARKET"
const TONES: Dictionary = {
	"white": "a8a8b2", "grey": "5e6270", "steel": "80868e", "dark": "2c2e3a", "black": "16161e",
	"teal": "2a7a80", "red": "a8343a", "green": "4e8a40", "yellow": "c8a02e", "blue": "34508a", "orange": "c8682a",
	"cardboard": "9a7a52", "glow_cyan": "30d8ff", "glow_green": "ff3aa8", "glow_amber": "ffb040", "screen": "2a3a7a",
	"glass": "3a5a78", "purple": "6a3e90", "chrome": "a8aeb8",
	"iron": "4a4a56", "rust": "7a5438", "brass": "b08a3a", "stone": "5a5c66", "sewage": "5e3a3e",
	"verdigris": "2e6a4a", "paintred": "6e3e40", "cloth": "b8a07a",
}
const LAMP: Array = [Color("ffc080"), Color(1.0, 0.72, 0.6)]
const MOOD: Dictionary = {"baked": Vector3(0.96, 0.96, 1.06), "edge": 0.26, "ambient": [Color(0.28, 0.28, 0.38), 0.75],
	"key": [Color(0.92, 0.92, 1.0), 0.5], "shade": 0.9, "fill": [Color(0.85, 0.75, 1.0), 1.2], "lamps": 1.15, "bloom": 0.5}
const HATCH: Array = ["3a3e4a", "2a2c36", "c8a02e", "16161e", "0a0a10", "ff3aa8", 0.011, 0.05, [
	[0.28, 0.0, 0.4, 0.06, 5], [0.28, 0.0, 0.06, 0.4, 5], [0.28, 0.32, 0.4, 0.06, 2], [0.28, -0.32, 0.4, 0.06, 2],
	[0.28, 0.44, 0.4, 0.04, 3], [0.28, -0.44, 0.4, 0.04, 3],
]]

const LOOK: Dictionary = {
	"walk": {"half": 1.2, "hub": 2.0, "always": true, "round": 0.3, "repeat": 4.0, "shape": 0.0, "chase": 3.0},
	"base": [[0, 55], [1, 35], [2, 3], [3, 5]],
	"rooms": {"shop": [[13, 10]], "item": [[14, 10]], "boss": [[11, 14], [12, 1]], "cache": [[7, 3], [10, 1]], "challenge": [[6, 8], [5, 2]]},
	"zones": {
		"holo": [[8], 0.8, true], "lamp": [[10], 0.6, true], "table": [[6], 0.6, true], "cart": [[4], 0.6, true],
		"scooter": [[9], 0.6, true], "junk": [[7], 0.6, true],
		"noodle": [[6], 1.6], "produce": [[4], 1.4], "tech": [[7], 1.4], "parts": [[7], 1.2],
		"arcade": [[8], 1.2], "vend": [[10], 1.2], "billboard": [[8], 1.2], "item-post": [[8], 0.4, true],
	},
	"rim": 5, "rims": {"boss": 15, "shop": -1, "item": -1}, "turn_zones": false,
	"chase": "glow_green", "wear": 0.1, "wall_light": 0.6, "lamp_off": "grey",
	"plaza": Rect2(-6.8, -3.6, 13.6, 7.4),
	"glows": {
		"holo": [Color(0.4, 0.8, 1.0), 0.0, 1.2], "lamp": [Color(1.0, 0.65, 0.4), 0.0, 1.1],
		"cart": [Color(1.0, 0.6, 0.6), 0.0, 1.1], "noodle": [Color(1.0, 0.7, 0.4), 1.6, 1.5],
		"tech": [Color(1.0, 0.4, 0.75), 1.4, 1.3], "vend": [Color(0.6, 0.8, 1.0), 1.3, 1.3],
		"arcade": [Color(0.9, 0.45, 1.0), 1.4, 1.3], "billboard": [Color(1.0, 0.6, 0.7), 1.5, 1.4],
		"parts": [Color(0.4, 0.8, 1.0), 1.3, 1.2], "produce": [Color(0.6, 0.9, 1.0), 1.4, 1.1],
	},
}

## Furniture groups, each [full, small]. Pieces stand side by side; a number leaves a gap and "a|b" picks one.
const GROUPS: Dictionary = {
	"lead": [[["noodle", "steamer|totes"], ["noodle"]]],
	"walls": [
		[["produce", "fruit"], ["produce"]],
		[["tech", "tvs"], ["tech"]],
		[["vend", "bin"], ["vend1", "bin"]],
		[["arcade", "capsules"], ["arcade"]],
		[["clothes", "parcels"], ["clothes"]],
		[["parts", "boxes|tvs"], ["parts"]],
		[["billboard", "board"], ["capsules"]],
		[["capsules", 0.3, "vend1", "parcels"], ["capsules"]],
	],
	"open": [
		[["holo"], ["holo"], true],
		[["cart", "stools|board"], ["cart"], true],
		[["table", 0.3, "table"], ["table"], true],
		[["scooter", "parcels"], ["scooter"], true],
		[["junk", "boxes|tvs"], ["junk"], true],
		[["lamp", "bin"], ["lamp"], true],
	],
	"arena": [
		[["vend", "vend1"], ["vend1"]], [["billboard"], ["vend1"]], [["arcade", "tvs"], ["vend1"]],
		[["parts"], ["vend1"]], [["barrier"], ["barrier"]],
	],
	"store": ["boxes", "totes", "tvs", "parcels"],
	"small": ["box", "fruit", "board", "bin", "steamer", "stools"],
	"arena_small": ["box", "board", "bin", "parcels"],
	"hazard": "gas",
	"mimic": ["box", "boxes", "totes", "parcels"],
}

const SHAPES: Dictionary = {
	"challenge": [[-16, -4], [-14, -4], [-14, -10], [-8, -10], [-8, -12], [8, -12], [8, -10], [14, -10], [14, -4], [16, -4], [16, 4], [14, 4], [14, 10], [8, 10], [8, 12], [-8, 12], [-8, 10], [-14, 10], [-14, 4], [-16, 4]],
	"shop": [[-8, -7], [8, -7], [10, -5], [10, 5], [8, 7], [-8, 7], [-10, 5], [-10, -5]],
	"item": [[-6, -10], [6, -10], [10, -6], [10, 6], [6, 10], [-6, 10], [-10, 6], [-10, -6]],
	"boss": [[-14, -14], [14, -14], [14, -10], [18, -10], [18, 10], [14, 10], [14, 14], [-14, 14], [-14, 10], [-18, 10], [-18, -10], [-14, -10]],
}

## Special rooms. Fixed pieces are [kind, x, z, yaw in degrees] for the east side and are mirrored west.
const SPECIAL: Dictionary = {
	"sign": ["BAZAAR", Color("ffc060")],
	"lights": {"shop": Color(1.0, 0.78, 0.48), "item": Color(0.5, 0.8, 1.0), "boss": Color(1.0, 0.42, 0.35)},
	"heap": Vector3(1.4, 1.5, 0.9),
	"post": Vector2(4.6, 4.6), "pillar": Vector2(9.0, 6.5),
	"low": ["barrier", 9.4],
	"shop": [["shop-shelf-small", 5.6, -6.55, 0.0], ["shop-heap", 7.4, -6.3, 0.0], ["shop-shelf", 9.55, -3.3, -90.0], ["shop-shelf", 9.55, 3.3, -90.0]],
	"item": [["vend1", 4.2, -9.3, 0.0], ["parts", 9.4, -4.2, -90.0]],
	"boss": [["billboard", 7.0, -13.3, 0.0], ["vend", 10.8, -13.3, 0.0], ["parts", 17.4, -6.8, -90.0], ["barrier", 7.5, 13.5, 180.0]],
	"lit": {"shop": [Vector2(8.2, 3.0)], "item": [Vector2(7.8, -4.2)], "boss": [Vector2(8.5, -11.0), Vector2(15.0, -6.8)]},
	"props": {
		"shop": [["boxes", -6.9, 6.3, 0.0], ["totes", -5.3, 6.35, 0.0], ["fruit", -3.9, 6.4, -0.1], ["box", 3.4, 6.4, 0.0]],
		"item": [["parcels", -5.0, 9.3, 0.0], ["box", -3.6, 9.35, 0.1], ["tvs", 5.0, 9.3, 0.0], ["bin", 3.6, 9.4, 0.0], ["boxes", 9.4, 4.2, -1.57], ["totes", -9.4, 4.2, 1.57], ["board", 7.4, 7.4, 0.0], ["stools", -7.4, 7.4, 0.0]],
	},
}
