extends RefCounted
## Futuristic dojo: dark timber, vermilion lacquer and paper screens, lit by neon.

const NAME := "FUTURISTIC DOJO"
const TONES: Dictionary = {
	"white": "b8b0a4", "grey": "6a6a6c", "steel": "80848a", "dark": "30323a", "black": "1a1a1e",
	"teal": "3a6e6a", "red": "a82e2a", "green": "4e7a40", "yellow": "b8902e", "blue": "2e3e6a", "orange": "b0602a",
	"cardboard": "a08a58", "glow_cyan": "40d0ff", "glow_green": "ff5aa8", "glow_amber": "ffb050", "screen": "1c3e5a",
	"glass": "1e3e54", "purple": "b06a90", "chrome": "b0b6bc",
	"iron": "4a342a", "rust": "6e4a34", "brass": "b08a3a", "stone": "b8ac94", "sewage": "8a867c",
	"verdigris": "3a5a34", "paintred": "9a2e24", "cloth": "d89aae",
}
const LAMP: Array = [Color("ffc890"), Color(1.0, 0.78, 0.58)]
const MOOD: Dictionary = {"baked": Vector3(1.0, 0.97, 1.0), "edge": 0.26, "ambient": [Color(0.3, 0.28, 0.33), 0.7],
	"key": [Color(1.0, 0.93, 0.9), 0.5], "shade": 0.9, "fill": [Color(1.0, 0.85, 0.9), 1.2], "lamps": 1.15, "bloom": 0.45}
const HATCH: Array = ["4a342a", "30323a", "b08a3a", "1a1a1e", "0a0a0c", "40d0ff", 0.011, 0.05, [
	[0.28, 0.0, 0.3, 0.3, 2, 0.785], [0.28, 0.0, 0.18, 0.18, 3, 0.785], [0.28, 0.0, 0.5, 0.05, 5, 0.785],
	[0.28, 0.0, 0.5, 0.05, 5, -0.785], [0.28, 0.42, 0.4, 0.05, 2], [0.28, -0.42, 0.4, 0.05, 2],
]]

const LOOK: Dictionary = {
	"walk": {"half": 1.2, "hub": 2.0, "always": true, "round": 0.3, "repeat": 4.0, "shape": 0.0, "chase": 3.0},
	"base": [[0, 50], [1, 40], [2, 3], [3, 5]],
	"rooms": {"shop": [[13, 10]], "item": [[14, 10]], "boss": [[11, 12], [12, 1]], "cache": [[9, 3], [12, 1]]},
	"zones": {
		"pond": [[10], 0.8, true], "garden": [[6], 0.8, true], "tree": [[10], 0.8, true],
		"dummies": [[9], 0.8, true], "tea": [[4], 0.8, true], "forge": [[8], 0.8, true],
		"armoury": [[9], 1.4], "armour": [[9], 1.2], "swords": [[4], 1.4], "console": [[8], 1.4],
		"cabinet": [[4], 1.2], "taiko": [[9], 1.4], "spears": [[4], 1.2], "bamboo": [[7], 1.4], "alcove": [[4], 1.4],
		"boss-pillar": [[15], 0.4, true],
	},
	"rim": 5, "rims": {"boss": 15, "shop": -1, "item": -1}, "patches": [4], "turn_zones": false,
	"chase": "glow_green", "wear": 0.08, "wall_light": 0.6, "lamp_off": "brass",
	"plaza": Rect2(-6.8, -3.6, 13.6, 7.4),
	"glows": {
		"pond": [Color(0.4, 0.8, 1.0), 0.0, 1.2], "tree": [Color(1.0, 0.55, 0.75), 0.0, 1.2],
		"forge": [Color(1.0, 0.7, 0.4), 0.0, 1.2], "console": [Color(0.4, 0.8, 1.0), 1.4, 1.3],
		"armoury": [Color(1.0, 0.7, 0.5), 1.4, 1.3], "swords": [Color(0.6, 0.75, 1.0), 1.3, 1.2],
		"taiko": [Color(1.0, 0.7, 0.4), 1.4, 1.2], "alcove": [Color(1.0, 0.75, 0.5), 1.3, 1.2],
		"toro": [Color(1.0, 0.72, 0.42), 0.0, 1.0],
	},
}

## Furniture groups, each [full, small]. Pieces stand side by side; a number leaves a gap and "a|b" picks one.
const GROUPS: Dictionary = {
	"lead": [[["armoury", "stand|jars"], ["armour", "stand"]]],
	"walls": [
		[["swords", "chest"], ["swords"]],
		[["console", "scrolls"], ["console"]],
		[["cabinet", "scrolls|jars"], ["cabinet"]],
		[["andon", "taiko", "andon"], ["taiko"]],
		[["spears", "sticks|target"], ["spears"]],
		[["bamboo", "bonsai"], ["bamboo"]],
		[["alcove", "jars"], ["alcove"]],
		[["armour", 0.3, "armour", "chest"], ["armour"]],
	],
	"open": [
		[["pond"], ["pond"], true],
		[["garden", "bonsai"], ["garden"], true],
		[["tree", "toro"], ["tree"], true],
		[["dummies", "sticks|target"], ["dummies"], true],
		[["tea", "andon"], ["tea"], true],
		[["forge", "stand"], ["forge"], true],
	],
	"arena": [
		[["armour", "armour"], ["armour"]], [["taiko"], ["toro"]], [["spears", "sticks"], ["toro"]],
		[["swords"], ["armour"]], [["fence"], ["fence"]],
	],
	"store": ["chests", "casks", "scrolls", "stand"],
	"small": ["chest", "jars", "andon", "bonsai", "sticks", "target"],
	"arena_small": ["chest", "jars", "andon", "sticks"],
	"hazard": "keg",
	"mimic": ["chest", "chests", "casks", "scrolls"],
}

const SHAPES: Dictionary = {
	"shop": [[-8, -7], [8, -7], [10, -5], [10, 5], [8, 7], [-8, 7], [-10, 5], [-10, -5]],
	"item": [[-6, -10], [6, -10], [10, -6], [10, 6], [6, 10], [-6, 10], [-10, 6], [-10, -6]],
	"boss": [[-14, -14], [14, -14], [14, -10], [18, -10], [18, 10], [14, 10], [14, 14], [-14, 14], [-14, 10], [-18, 10], [-18, -10], [-14, -10]],
}

## Special rooms. Fixed pieces are [kind, x, z, yaw in degrees] for the east side and are mirrored west.
const SPECIAL: Dictionary = {
	"sign": ["ARMOURER", Color("ffc060")],
	"lights": {"shop": Color(1.0, 0.78, 0.48), "item": Color(0.5, 0.8, 1.0), "boss": Color(1.0, 0.42, 0.35)},
	"heap": Vector3(1.4, 1.5, 0.9),
	"post": Vector2(4.6, 4.6), "pillar": Vector2(9.0, 6.5),
	"low": ["fence", 9.4],
	"shop": [["shop-shelf-small", 5.6, -6.55, 0.0], ["shop-heap", 7.4, -6.3, 0.0], ["shop-shelf", 9.55, -3.3, -90.0], ["shop-shelf", 9.55, 3.3, -90.0]],
	"item": [["armour", 4.2, -9.3, 0.0], ["swords", 9.4, -4.2, -90.0]],
	"boss": [["armoury", 7.0, -13.2, 0.0], ["taiko", 10.8, -13.2, 0.0], ["swords", 17.4, -6.8, -90.0], ["fence", 7.5, 13.5, 180.0]],
	"lit": {"shop": [Vector2(8.2, 3.0)], "item": [Vector2(7.8, -4.2)], "boss": [Vector2(8.5, -11.0), Vector2(15.0, -6.8)]},
	"props": {
		"shop": [["chests", -6.9, 6.3, 0.0], ["casks", -5.3, 6.35, 0.0], ["jars", -3.9, 6.4, -0.1], ["chest", 3.4, 6.4, 0.0]],
		"item": [["scrolls", -5.0, 9.3, 0.0], ["chest", -3.6, 9.35, 0.1], ["stand", 5.0, 9.3, 0.0], ["andon", 3.6, 9.4, 0.0], ["chests", 9.4, 4.2, -1.57], ["casks", -9.4, 4.2, 1.57], ["bonsai", 7.4, 7.4, 0.0], ["jars", -7.4, 7.4, 0.0]],
	},
}
