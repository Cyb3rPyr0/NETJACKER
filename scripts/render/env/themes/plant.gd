extends RefCounted
## Assembly plant: the tutorial factory's cool panels, bays and work lights, laid out as a combat floor.

const NAME := "ASSEMBLY PLANT"
const TONES: Dictionary = {
	"white": "d5dde0", "grey": "7d868c", "steel": "8e99a2", "dark": "2c343c", "black": "14181c",
	"teal": "2f7c78", "red": "a33a32", "green": "3d7a48", "yellow": "c4a034", "blue": "2f4e78", "orange": "c06a2a",
	"cardboard": "9a7a52", "glow_cyan": "35d6ff", "glow_green": "5cf0c8", "glow_amber": "ffb040", "screen": "1a5f86",
	"glass": "4a8ea0", "purple": "5a4a8a", "chrome": "c0c8d0",
	"iron": "555c62", "rust": "6e4630", "brass": "9a7a3a", "stone": "6e6a62", "sewage": "2c4024",
	"verdigris": "4a6a62", "paintred": "7a3a2e", "cloth": "6a9aaa",
}
const LAMP: Array = [Color("d8f4ff"), Color(0.72, 0.88, 1.0)]
const MOOD: Dictionary = {"baked": Vector3(0.66, 0.68, 0.74), "edge": 0.36, "ambient": [Color(0.22, 0.26, 0.33), 0.50],
	"key": [Color(0.92, 0.95, 1.0), 0.38], "shade": 0.9, "fill": [Color(0.75, 0.88, 1.0), 0.90], "lamps": 0.86, "bloom": 0.36}
const HATCH: Array = ["2c343c", "1c242c", "c4a034", "14181c", "080c10", "35d6ff", 0.011, 0.05, [
	[0.28, 0.0, 0.36, 0.06, 5], [0.28, 0.0, 0.06, 0.36, 5], [0.28, 0.3, 0.36, 0.05, 2], [0.28, -0.3, 0.36, 0.05, 2],
]]

const LOOK: Dictionary = {
	"walk": {"half": 1.2, "hub": 2.0, "always": true, "round": 0.2, "repeat": 4.0, "shape": 0.0, "chase": 3.0},
	"base": [[0, 50], [1, 30], [2, 12], [3, 8]],
	"rooms": {"shop": [[13, 10]], "item": [[14, 10]], "boss": [[11, 14], [12, 1]], "cache": [[7, 3], [10, 1]], "challenge": [[6, 8], [5, 2]]},
	"zones": {
		"rack": [[8], 0.7, true], "bench": [[7], 0.6, true], "belt": [[9], 0.6, true], "arm": [[6], 0.5, true],
		"frame": [[6], 0.6, true], "tank": [[5], 0.5, true], "console": [[7], 0.6, true], "lamp": [[4], 0.4, true],
		"item-post": [[8], 0.4, true], "table": [[7], 0.6, true], "stock": [[8], 0.6, true], "reactor": [[6], 0.5, true],
		"wreck": [[8], 0.5, true], "wreck2": [[8], 0.5, true], "junk": [[7], 0.4, true],
	},
	"rim": 7, "rims": {"boss": 10, "shop": -1, "item": -1}, "turn_zones": false,
	"chase": "glow_cyan", "wear": 0.08, "wall_light": 0.50, "lamp_off": "grey",
	"plaza": Rect2(-6.8, -3.6, 13.6, 7.4),
	"glows": {
		"rack": [Color(0.3, 0.85, 1.0), 1.4, 1.2], "bench": [Color(0.4, 0.8, 1.0), 1.1, 1.1],
		"belt": [Color(0.35, 0.9, 1.0), 0.8, 1.2], "arm": [Color(1.0, 0.7, 0.3), 1.6, 1.1],
		"frame": [Color(0.3, 0.85, 1.0), 1.5, 1.2], "tank": [Color(0.3, 0.8, 0.9), 1.2, 1.1],
		"console": [Color(0.3, 0.9, 1.0), 1.2, 1.3], "lamp": [Color(0.7, 0.9, 1.0), 2.1, 1.2],
	},
}

const GROUPS: Dictionary = {
	"lead": [[["stock", "wreck"], ["stock"]]],
	"walls": [
		[["stock", "wreck"], ["stock"]],
		[["table", "junk"], ["table"]],
		[["bench", "wreck2"], ["bench"]],
		[["console", "junk"], ["console"]],
		[["tank", "wreck"], ["tank"]],
		[["rack", "crate"], ["rack2"]],
		[["belt", "wreck2"], ["belt"]],
		[["frame", "junk"], ["frame"]],
	],
	"open": [
		[["arm"], ["arm"], true],
		[["table", "wreck"], ["table"], true],
		[["reactor"], ["reactor"], true],
		[["belt", "crate"], ["belt"], true],
		[["stock", "junk"], ["stock"], true],
	],
	"arena": [
		[["stock", "wreck"], ["stock"]], [["tank", "wreck2"], ["tank"]], [["console", "junk"], ["console"]],
		[["arm"], ["arm"]], [["table", "wreck"], ["table"]], [["barrier"], ["barrier"]],
	],
	"store": ["crates", "bins", "parts", "heads"],
	"small": ["crate", "case", "screen", "spool", "canister", "heads"],
	"arena_small": ["crate", "case", "parts", "bins"],
	"hazard": "cell",
	"mimic": ["crate", "crates", "case", "bins"],
}

const SHAPES: Dictionary = {
	"challenge": [[-12, -12], [12, -12], [12, 12], [-12, 12]],
	"shop": [[-8, -7], [8, -7], [10, -5], [10, 5], [8, 7], [-8, 7], [-10, 5], [-10, -5]],
	"item": [[-6, -10], [6, -10], [10, -6], [10, 6], [6, 10], [-6, 10], [-10, 6], [-10, -6]],
	"boss": [[-14, -14], [14, -14], [14, -10], [18, -10], [18, 10], [14, 10], [14, 14], [-14, 14], [-14, 10], [-18, 10], [-18, -10], [-14, -10]],
}

const SPECIAL: Dictionary = {
	"sign": ["PARTS", Color("7ce8ff")],
	"lights": {"shop": Color(0.7, 0.9, 1.0), "item": Color(0.45, 0.85, 1.0), "boss": Color(1.0, 0.45, 0.3)},
	"heap": Vector3(1.4, 1.5, 0.9),
	"post": Vector2(4.6, 4.6), "pillar": Vector2(9.0, 6.5),
	"low": ["barrier", 9.4],
	"shop": [["shop-shelf-small", 5.6, -6.55, 0.0], ["shop-heap", 7.4, -6.3, 0.0], ["shop-shelf", 9.55, -3.3, -90.0], ["shop-shelf", 9.55, 3.3, -90.0], ["table", 7.6, 4.6, -20.0], ["wreck", 8.4, 2.4, -40.0], ["junk", 8.2, 5.2, 15.0], ["stock", 8.6, -1.2, -90.0]],
	"item": [["frame", 4.2, -9.3, 0.0], ["stock", 9.4, -4.2, -90.0], ["table", 8.2, 6.4, -15.0], ["wreck", 8.0, 6.8, 30.0], ["junk", 7.4, -6.6, -10.0], ["wreck2", 7.6, -7.2, -20.0]],
	"boss": [["console", 7.0, -13.2, 0.0], ["tank", 10.8, -13.2, 0.0], ["stock", 17.4, -6.8, -90.0], ["barrier", 7.5, 13.5, 180.0], ["table", 15.2, -6.4, -90.0], ["wreck", 15.6, 8.4, 40.0], ["junk", 15.4, 8.2, -15.0], ["wreck2", 14.8, -9.6, -25.0]],
	"lit": {"shop": [Vector2(8.2, 3.0)], "item": [Vector2(7.8, -4.2)], "boss": [Vector2(8.5, -11.0), Vector2(15.0, -6.8)]},
	"props": {
		"shop": [["crates", -6.9, 6.3, 0.0], ["bins", -5.3, 6.35, 0.0], ["case", -3.9, 6.4, -0.1], ["crate", 3.4, 6.4, 0.0]],
		"item": [["parts", -5.0, 9.3, 0.0], ["crate", -3.6, 9.35, 0.1], ["heads", 5.0, 9.3, 0.0], ["screen", 3.6, 9.4, 0.0], ["crates", 9.4, 4.2, -1.57], ["bins", -9.4, 4.2, 1.57], ["spool", 7.4, 7.4, 0.0], ["canister", -7.4, 7.4, 0.0]],
	},
}
