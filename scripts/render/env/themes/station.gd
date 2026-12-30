extends RefCounted
## Space station: a worn frontier outpost of ribbed hulls, exposed machinery and viewports onto deep space.

const NAME := "SPACE STATION"
const TONES: Dictionary = {
	"white": "aaa69a", "grey": "66686a", "steel": "7e8286", "dark": "303236", "black": "18191b",
	"teal": "3a6e6c", "red": "a03a2c", "green": "4e7e40", "yellow": "b48e30", "blue": "3a5070", "orange": "b8602a",
	"cardboard": "8a6e4c", "glow_cyan": "50c8ff", "glow_green": "70e890", "glow_amber": "ffae40", "screen": "1e4e5e",
	"glass": "3a5a6a", "purple": "6e4a7a", "chrome": "a0a4a8",
	"iron": "5a5c5e", "stone": "8e8676", "sewage": "56603e", "cloth": "8a7456", "rust": "7a4a30", "brass": "9a6a3e",
	"verdigris": "2e5a36", "paintred": "7e3a30",
}
const LAMP: Array = [Color("ffd8a0"), Color(1.0, 0.84, 0.64)]
const MOOD: Dictionary = {"baked": Vector3(1.0, 0.99, 1.0), "edge": 0.26, "ambient": [Color(0.28, 0.29, 0.33), 0.7],
	"key": [Color(1.0, 0.95, 0.9), 0.5], "shade": 0.9, "fill": [Color(0.85, 0.9, 1.0), 1.2], "lamps": 1.15, "bloom": 0.45}
const HATCH: Array = ["4a4c4e", "303236", "b8602a", "18191b", "0a0a0c", "ffae40", 0.011, 0.05, [
	[0.28, 0.0, 0.3, 0.3, 2, 0.785], [0.28, 0.0, 0.18, 0.18, 3, 0.785], [0.28, 0.0, 0.5, 0.05, 5],
	[0.28, 0.42, 0.4, 0.05, 2], [0.28, -0.42, 0.4, 0.05, 2], [0.28, 0.3, 0.1, 0.1, 5], [0.28, -0.3, 0.1, 0.1, 5],
]]

const LOOK: Dictionary = {
	"walk": {"half": 1.2, "hub": 2.0, "always": true, "round": 0.3, "repeat": 4.0, "shape": 0.0, "chase": 3.0},
	"base": [[0, 50], [1, 40], [2, 3], [3, 3]],
	"rooms": {"shop": [[13, 10]], "item": [[14, 10]], "boss": [[11, 12], [12, 1]], "cache": [[4, 3], [9, 1]], "challenge": [[5, 8], [11, 2]]},
	"zones": {
		"chart": [[8], 0.8, true], "core": [[8], 0.8, true], "hydro": [[10], 0.8, true],
		"mess": [[7], 0.8, true], "engine": [[9], 0.8, true], "dock": [[6], 0.8, true],
		"console": [[4], 1.4], "console2": [[4], 1.4], "comms": [[6], 1.2],
		"bunks": [[7], 1.4], "galley": [[7], 1.4], "tanks": [[4], 1.2], "suits": [[4], 1.2],
		"bench": [[4], 1.4], "cargo": [[9], 1.2], "boss-pillar": [[15], 0.4, true],
	},
	"rim": 5, "rims": {"boss": 15, "shop": -1, "item": -1}, "turn_zones": false,
	"rush": "verdigris", "panels": ["b", "b", "d", "a", "b", "c"], "view": 1, "wear": 0.22, "wall_light": 0.6, "lamp_off": "grey",
	"plaza": Rect2(-6.8, -3.6, 13.6, 7.4),
	"glows": {
		"chart": [Color(0.4, 0.8, 1.0), 0.0, 1.2], "core": [Color(0.35, 0.75, 1.0), 0.0, 1.3],
		"console": [Color(1.0, 0.75, 0.45), 1.4, 1.3], "hydro": [Color(0.7, 1.0, 0.7), 0.0, 1.1],
		"bunks": [Color(1.0, 0.7, 0.4), 1.4, 1.2], "bench": [Color(1.0, 0.75, 0.45), 1.4, 1.2],
		"comms": [Color(0.5, 1.0, 0.6), 1.3, 1.1], "galley": [Color(1.0, 0.8, 0.55), 1.3, 1.1],
	},
}

## Furniture groups, each [full, small]. Pieces stand side by side; a number leaves a gap and "a|b" picks one.
const GROUPS: Dictionary = {
	"lead": [[["console", "comms", "cells"], ["console2", "cells"]]],
	"walls": [
		[["bunks", "sacks"], ["galley", "sacks"]],
		[["tanks", "drums"], ["tanks"]],
		[["suits", "crate"], ["suits"]],
		[["bench", "cart"], ["bench"]],
		[["cargo", "crates|drums"], ["comms", "crate"]],
		[["galley", "pot", "comms"], ["galley"]],
		[["console2", 0.3, "console2", "tripod"], ["console2", "scrap"]],
	],
	"open": [
		[["chart"], ["chart"], true],
		[["core", "cells"], ["core"], true],
		[["hydro", "pot"], ["hydro"], true],
		# Dining tables stand in blocks of four, or now and then six.
		[["mess", "mess", "mess", "mess"], ["mess", "mess", "mess", "mess"], true, true],
		[["engine", "cart"], ["dock"], true],
		[["scrap", "dock", "drums"], ["dock", "scrap"], true],
	],
	"arena": [
		[["tanks", "drums"], ["tanks"]], [["cargo"], ["comms"]], [["console"], ["console2"]],
		[["comms", "cells", "comms"], ["console2"]], [["cover"], ["cover"]],
	],
	"store": ["crates", "drums", "cart", "cells", "sacks"],
	"small": ["crate", "scrap", "tripod", "pot"],
	"arena_small": ["crate", "scrap", "tripod"],
	"hazard": "fuel",
	"mimic": ["crate", "crates", "sacks", "scrap"],
}

const SHAPES: Dictionary = {
	"challenge": [[-14, -6], [-10, -10], [-8, -10], [-8, -12], [8, -12], [8, -10], [10, -10], [14, -6], [14, 6], [10, 10], [8, 10], [8, 12], [-8, 12], [-8, 10], [-10, 10], [-14, 6]],
	"shop": [[-8, -7], [8, -7], [10, -5], [10, 5], [8, 7], [-8, 7], [-10, 5], [-10, -5]],
	"item": [[-6, -10], [6, -10], [10, -6], [10, 6], [6, 10], [-6, 10], [-10, 6], [-10, -6]],
	"boss": [[-14, -14], [14, -14], [14, -10], [18, -10], [18, 10], [14, 10], [14, 14], [-14, 14], [-14, 10], [-18, 10], [-18, -10], [-14, -10]],
}

## Special rooms. Fixed pieces are [kind, x, z, yaw in degrees] for the east side and are mirrored west.
const SPECIAL: Dictionary = {
	"sign": ["OUTFITTER", Color("ffc060")],
	"lights": {"shop": Color(1.0, 0.78, 0.48), "item": Color(0.5, 0.8, 1.0), "boss": Color(1.0, 0.45, 0.35)},
	"heap": Vector3(1.4, 1.5, 0.9),
	"post": Vector2(4.6, 4.6), "pillar": Vector2(9.0, 6.5),
	"low": ["cover", 9.4],
	"shop": [["shop-shelf-small", 5.6, -6.55, 0.0], ["shop-heap", 7.4, -6.3, 0.0], ["shop-shelf", 9.55, -3.3, -90.0], ["shop-shelf", 9.55, 3.3, -90.0]],
	"item": [["console2", 4.2, -9.3, 0.0], ["comms", 9.35, -4.2, -90.0]],
	"boss": [["tanks", 7.0, -13.2, 0.0], ["console", 10.8, -13.3, 0.0], ["cargo", 17.1, -6.8, -90.0], ["cover", 7.5, 13.5, 180.0]],
	"lit": {"shop": [Vector2(8.2, 3.0)], "item": [Vector2(7.8, -4.2)], "boss": [Vector2(8.5, -11.0), Vector2(15.0, -6.8)]},
	"props": {
		"shop": [["crates", -6.9, 6.3, 0.0], ["drums", -5.3, 6.35, 0.0], ["sacks", -3.9, 6.4, -0.1], ["crate", 3.4, 6.4, 0.0]],
		"item": [["cells", -5.0, 9.3, 0.0], ["crate", -3.6, 9.35, 0.1], ["sacks", 5.0, 9.3, 0.0], ["pot", 3.6, 9.4, 0.0], ["crates", 9.4, 4.2, -1.57], ["drums", -9.4, 4.2, 1.57], ["tripod", 7.4, 7.4, 0.0], ["pot", -7.4, 7.4, 0.0]],
	},
}
