extends RefCounted
## Colours the player picks for the robot and for every weapon. Choices live in Run.records.paint
## as {"body": {channel: "rrggbb"}, "weapon": {...}}. A missing channel keeps the model's own colour.

const Order := preload("res://scripts/render/weapons/weapon_paint.gd")

## Channel -> label and the colour shown while it is unset.
const CHANNELS: Dictionary = {
	"body": {"primary": ["PRIMARY", "707284"], "secondary": ["SECONDARY", "5c5e74"], "frame": ["FRAME", "2e2e3e"],
		"joints": ["JOINTS", "626472"], "light": ["LIGHT", "1fb8da"]},
	"weapon": {"primary": ["PRIMARY", "3c3c4c"], "secondary": ["SECONDARY", "555568"], "trim": ["TRIM", "41414f"],
		"light": ["LIGHT", "1fb8da"]},
}
const BODY: Dictionary = {"primary": ["shell"], "secondary": ["plate"], "frame": ["frame", "trim"], "joints": ["steel"], "light": ["cyan"]}
const LIT: Array[String] = ["cyan", "orange", "amber", "violet", "ice", "olive", "red", "green", "lime", "magenta", "teal", "yellow", "pink", "blue"]
const SWATCHES: Array[String] = ["d8dae2", "9a9eac", "5a5e6e", "2e303a", "b02a30", "d0602a", "d8a028", "7a9a30",
	"2e8a50", "1e8a8a", "2a6ac0", "3a3a90", "7a40b0", "c0408a", "8a5a34", "b8a080"]
const LIGHTS: Array[String] = ["1fb8da", "3a7aff", "8a50ff", "d040ff", "ff3a9a", "ff3030", "ff7a1a", "ffc020",
	"f0f040", "90f030", "30e060", "20e0b0", "60e8ff", "e8f0ff", "ff9ac8", "b090ff"]
## Weapons are drawn brighter than the robot, so their paint is scaled down to match.
const WEAPON_DIM := 0.62

## Counts changes, so cached pictures know when to redraw.
static var stamp := 0

## The playable character whose colours the robot wears. Switching is not in the build yet.
static func character_id() -> String:
	var tree := Engine.get_main_loop() as SceneTree
	var run: Node = tree.root.get_node_or_null("Run") if tree != null else null
	if run != null:
		var picked: Variant = run.get("character")
		if picked != null and str(picked) != "":
			return str(picked)
	return "basic"

static func chosen(what: String) -> Dictionary:
	var tree := Engine.get_main_loop() as SceneTree
	var run: Node = tree.root.get_node_or_null("Run") if tree != null else null
	return run.records.paint.get(what, {}) if run != null else {}

static func colour(what: String, channel: String) -> Color:
	return Color(str(chosen(what).get(channel, CHANNELS[what][channel][1])))

static func ramp(c: Color, k := 1.0) -> Array:
	var out: Array = []
	for f: float in [0.55, 0.78, 1.0, 1.2]:
		var m := f * k
		out.append(Color(minf(c.r * m, 1.0), minf(c.g * m, 1.0), minf(c.b * m, 1.0)).to_html(false))
	return out

static func flat(hex: String) -> Array:
	return [hex, hex, hex, hex]

static func body(tones: Dictionary) -> Dictionary:
	var mine := chosen("body")
	if mine.is_empty():
		return tones
	var out := tones.duplicate()
	for channel: String in mine:
		for key: String in BODY.get(channel, []):
			out[key] = flat(mine[channel]) if channel == "light" else ramp(Color(str(mine[channel])))
	return out

static func weapon(id: String, tones: Dictionary) -> Dictionary:
	var mine := chosen("weapon")
	if mine.is_empty():
		return tones
	var out := tones.duplicate()
	var order: Array = Order.ORDER.get(id, ["gun", "gunlight", "polymer", "metal", "dark"])
	for i in order.size():
		var channel: String = ["primary", "secondary", "trim"][mini(i, 2)]
		if mine.has(channel):
			# Smaller pieces vary a little, so detail stays readable.
			var vary: float = [1.0, 0.75, 1.2][(i - 2) % 3] if i > 2 else 1.0
			out[order[i]] = ramp(Color(str(mine[channel])), WEAPON_DIM * vary)
	if mine.has("light"):
		for key in LIT:
			out[key] = flat(mine.light)
	return out

static var _shot_hex := ""
static var _shot := Color.WHITE

## True once the player has picked a light colour for weapons.
static func dyed() -> bool:
	return chosen("weapon").has("light")

## The colour of what a weapon fires: the light picked at the weapons bench, or the weapon's own.
static func shot(own: Color) -> Color:
	var hex := str(chosen("weapon").get("light", ""))
	if hex == "":
		return own
	if hex != _shot_hex:
		_shot_hex = hex
		_shot = Color(hex)
		# Shots must stay visible, however dark the pick.
		if _shot.v < 0.7:
			_shot = Color.from_hsv(_shot.h, _shot.s, 0.7)
	return _shot
