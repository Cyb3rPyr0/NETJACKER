extends RefCounted
## Transit hub: tiled concourses, departure boards and a moving walkway between the doors.
## The boss is fought on the open deck of a moving maglev.

const NAME := "TRANSIT HUB"
const TONES: Dictionary = {
	"white": "a4a8aa", "grey": "646c74", "steel": "80888e", "dark": "2c3238", "black": "16191c",
	"teal": "2a6e78", "red": "a03a30", "green": "4a7a44", "yellow": "c09a2e", "blue": "2e4c80", "orange": "c8642a",
	"cardboard": "9a7a52", "glow_cyan": "40d0ff", "glow_green": "5cf08a", "glow_amber": "ffb040", "screen": "1c5a8a",
	"glass": "3e6a80", "purple": "6a4a8a", "chrome": "a0a8b0",
	"iron": "565c62", "stone": "9a9c96", "sewage": "1e2c44", "cloth": "3a5a8a", "rust": "a85a30", "brass": "7a5a3e",
	"verdigris": "1a2030", "paintred": "2e5a3a",
}
const LAMP: Array = [Color("ffd890"), Color(1.0, 0.86, 0.66)]
const MOOD: Dictionary = {"baked": Vector3(1.0, 1.0, 1.04), "edge": 0.22, "ambient": [Color(0.28, 0.3, 0.34), 0.7],
	"key": [Color(0.96, 0.96, 1.0), 0.5], "shade": 0.9, "fill": [Color(0.9, 0.92, 1.0), 1.2], "lamps": 1.1, "bloom": 0.45}
const HATCH: Array = ["4a525c", "2e343c", "c09a2e", "16191c", "0a0c0e", "40d0ff", 0.011, 0.05, [
	[0.28, 0.0, 0.36, 0.08, 5], [0.28, 0.3, 0.4, 0.06, 2], [0.28, -0.3, 0.4, 0.06, 2],
	[0.28, 0.42, 0.4, 0.04, 3], [0.28, -0.42, 0.4, 0.04, 3], [0.14, 0.15, 0.12, 0.05, 2, 0.7], [0.14, -0.15, 0.12, 0.05, 2, -0.7],
]]

const LOOK: Dictionary = {
	"walk": {"half": 1.2, "hub": 2.0, "always": true, "round": 0.2, "repeat": 4.0, "shape": 1.0, "chase": 4.0, "scroll": Vector2(1.0, 0.6)},
	"base": [[0, 50], [1, 35], [2, 4], [3, 5]],
	"rooms": {"shop": [[13, 10]], "item": [[14, 10]], "boss": [[11, 14], [12, 1]], "cache": [[4, 3], [9, 1]], "challenge": [[13, 8], [5, 2]]},
	"zones": {
		"holo": [[8], 0.8, true], "clock": [[8], 0.8, true], "board": [[8], 0.6, true],
		"gates": [[4], 1.0, true], "scanner": [[9], 0.8, true], "carousel": [[4], 0.8, true],
		"seats": [[7], 0.8, true], "bench": [[7], 1.2],
		"tickets": [[5], 1.4], "tickets2": [[5], 1.4], "cafe": [[6], 1.6], "vend": [[6], 1.2],
		"lockers": [[5], 1.2], "power": [[9], 1.2], "item-post": [[8], 0.4, true],
	},
	"rim": 5, "rims": {"boss": 15, "shop": -1, "item": -1}, "turn_zones": false,
	"rush": "verdigris", "wear": 0.1, "wall_light": 0.6, "lamp_off": "grey",
	"arena_walls": "ride-", "arena_walk": false,
	"plaza": Rect2(-6.8, -3.6, 13.6, 7.4),
	"glows": {
		"holo": [Color(0.35, 0.8, 1.0), 0.0, 1.2], "board": [Color(1.0, 0.7, 0.35), 1.2, 1.2],
		"tickets": [Color(0.5, 0.8, 1.0), 1.3, 1.3], "cafe": [Color(1.0, 0.72, 0.4), 1.6, 1.5],
		"vend": [Color(0.6, 0.8, 1.0), 1.3, 1.3], "clock": [Color(0.8, 0.9, 1.0), 0.0, 1.0],
		"power": [Color(0.4, 0.8, 1.0), 1.3, 1.1], "tickets2": [Color(0.5, 0.8, 1.0), 1.3, 1.1],
	},
}

## Furniture groups, each [full, small]. Pieces stand side by side; a number leaves a gap and "a|b" picks one.
const GROUPS: Dictionary = {
	"lead": [[["tickets", "bin|sign"], ["tickets2", "bin"]]],
	"walls": [
		[["cafe", "table"], ["vend"]],
		[["vend", "bin", "news"], ["vend"]],
		[["lockers", "trolley|cases"], ["lockers"]],
		[["planter", "bench", "planter"], ["bench"]],
		[["power", "crate"], ["power"]],
		[["bench", "bin", "bench"], ["bench", "bin"]],
		[["tickets2", 0.3, "news", "case"], ["tickets2"]],
	],
	"open": [
		[["case|trolley", "seats", "bin"], ["seats"], true],
		[["holo"], ["holo"], true],
		[["board"], ["clock"], true],
		[["gates", "sign"], ["gates"], true],
		[["carousel", "trolley"], ["carousel"], true],
		[["scanner"], ["clock"], true],
		[["planter", "clock", "planter"], ["clock"], true],
	],
	"arena": [
		[["unit", "crate"], ["unit"]], [["unit"], ["unit"]], [["power", "crate"], ["unit"]],
		[["unit", 0.5, "unit"], ["unit"]], [["crate", "unit", "parcels"], ["unit"]],
	],
	"store": ["cases", "trolley", "parcels", "crate", "news"],
	"small": ["case", "bin", "sign"],
	"arena_store": ["crate", "parcels", "cases"], "arena_small": ["case", "bin"],
	"hazard": "cell",
	"mimic": ["crate", "cases", "parcels", "case"],
}

const SHAPES: Dictionary = {
	"challenge": [[-16, -6], [-12, -10], [12, -10], [16, -6], [16, 6], [12, 10], [-12, 10], [-16, 6]],
	"shop": [[-8, -7], [8, -7], [10, -5], [10, 5], [8, 7], [-8, 7], [-10, 5], [-10, -5]],
	"item": [[-6, -10], [6, -10], [6, -8], [8, -8], [8, -6], [10, -6], [10, 6], [8, 6], [8, 8], [6, 8], [6, 10], [-6, 10], [-6, 8], [-8, 8], [-8, 6], [-10, 6], [-10, -6], [-8, -6], [-8, -8], [-6, -8]],
	"boss": [[-20, -7], [20, -7], [22, -5], [22, 5], [20, 7], [-20, 7], [-22, 5], [-22, -5]],
}

## Special rooms. Fixed pieces are [kind, x, z, yaw in degrees] for the east side and are mirrored west.
const SPECIAL: Dictionary = {
	"sign": ["PLATFORM KIOSK", Color("ffc060")],
	"lights": {"shop": Color(1.0, 0.8, 0.5), "item": Color(0.5, 0.8, 1.0), "boss": Color(1.0, 0.6, 0.5)},
	"heap": Vector3(1.0, 2.0, 0.8),
	"post": Vector2(4.6, 4.6), "pillar": Vector2(11.0, 3.3),
	"reach": Vector2(22.0, 7.0), "gates": [Vector2i(0, -1), Vector2i(0, 1)], "inlay": 1.0, "spawn": Vector2(7.0, 3.5),
	"low": ["barrier", 9.5],
	"shop": [["shop-shelf-small", 5.6, -6.55, 0.0], ["shop-heap", 7.4, -6.4, 0.0], ["shop-shelf", 9.55, -3.3, -90.0], ["shop-shelf", 9.55, 3.3, -90.0]],
	"item": [["tickets2", 4.2, -9.5, 0.0], ["planter", 7.0, -7.4, 0.0], ["lockers", 9.55, -4.0, -90.0]],
	"boss": [["unit", 16.0, -6.3, 0.0], ["unit", 6.4, -6.3, 0.0]],
	"lit": {"shop": [Vector2(8.2, 3.0)], "item": [Vector2(8.2, -4.0)], "boss": [Vector2(6.4, -5.0), Vector2(16.0, -5.0)]},
	"props": {
		"shop": [["parcels", -7.0, 6.3, 0.0], ["trolley", -5.5, 6.35, 0.0], ["cases", -4.1, 6.4, -0.1], ["case", -3.0, 6.5, 0.0], ["news", 3.4, 6.4, 0.0]],
		"item": [["cases", -4.6, 9.4, 0.0], ["crate", -3.2, 9.4, 0.1], ["parcels", 4.6, 9.4, 0.0], ["case", 3.3, 9.5, 0.0], ["trolley", 9.4, 4.0, -1.57], ["crate", -9.4, 4.0, 1.57], ["bin", 7.3, 7.3, 0.0], ["bin", -7.3, 7.3, 0.0]],
	},
}
