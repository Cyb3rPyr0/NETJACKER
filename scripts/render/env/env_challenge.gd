extends RefCounted
## Each floor's challenge room: its name, its trigger and the furniture set round its floor mark.
## `walls` holds [kind, wall, offset] for the east half and is mirrored west. A piece is pushed out to that
## wall and faces into the room. `open` holds [kind, x, z, yaw] for pieces standing free, mirrored the same way.

const ROOMS: Dictionary = {
	"forge": {
		"name": "THE CRUCIBLE", "verb": "PULL", "use": "PULL THE LEVER", "act": "pull", "sound": "crusher-lift",
		"colour": Color("ff7a20"), "light": Color(1.0, 0.52, 0.24),
		"walls": [["furnace", "n", 4.4], ["ladle", "e", -4.6], ["control", "e", 4.8], ["bench", "s", 4.4]],
		"open": [["boss-pillar", 10.0, 0.0, 0.0]],
	},
	"undercity": {
		"name": "THE SUMP", "verb": "TURN", "use": "TURN THE VALVE", "act": "spin", "sound": "flood",
		"colour": Color("ffb030"), "light": Color(1.0, 0.6, 0.28),
		"walls": [["pipe-pump", "n", 0.0], ["pipe-manifold", "n", 10.0], ["pipe-riser", "e", 0.0], ["valve", "n", 4.6], ["hatch", "s", 4.0]],
		"open": [["item-post", 6.2, -6.2, 0.0], ["firebarrel", 6.2, 6.2, 0.0]],
	},
	"clinic": {
		"name": "CLINICAL TRIAL", "verb": "START", "use": "START THE TRIAL", "act": "press", "sound": "foe-heal",
		"colour": Color("ff4a3a"), "light": Color(1.0, 0.5, 0.5),
		"walls": [["item-shrine", "n", 0.0], ["pod", "n", 4.4], ["equip", "n", 8.0], ["fridge", "e", -4.4], ["cabinet", "e", 4.4], ["medcounter", "s", 4.0]],
		"open": [["surgery", 8.6, 0.0, 90.0], ["item-post", 6.2, -6.2, 0.0]],
	},
	"vault": {
		"name": "BREACH PROTOCOL", "verb": "HACK", "use": "BREACH THE CORE", "act": "spin", "sound": "firewall",
		"colour": Color("ff4a68"), "light": Color(1.0, 0.38, 0.5),
		"walls": [["item-shrine", "n", 0.0]],
		"open": [["boss-pillar", 7.0, -7.0, 0.0]],
	},
	"casino": {
		"name": "HIGH STAKES", "verb": "PULL", "use": "PULL THE LEVER", "act": "pull", "sound": "slots",
		"colour": Color("ff4ab8"), "light": Color(1.0, 0.45, 0.8),
		"walls": [["wheel", "n", 0.0], ["slots", "n", 5.4], ["cage", "n", 11.0], ["bar", "e", -3.4], ["rope", "s", 5.0]],
		"open": [["boss-pillar", 7.4, -5.6, 0.0], ["roulette", 8.6, 4.6, 0.0]],
	},
	"transit": {
		"name": "RUSH HOUR", "verb": "PRESS", "use": "TRIP THE SIGNAL", "act": "press", "sound": "train-horn",
		"colour": Color("ff6a2a"), "light": Color(1.0, 0.5, 0.32),
		"walls": [["board", "n", 0.0], ["tickets", "n", 5.6], ["vend", "n", 9.6], ["power", "e", -3.6], ["bench", "s", 6.0], ["planter", "s", 10.0]],
		"open": [["clock", 9.6, -4.4, 0.0], ["seats", 10.4, 4.2, 0.0]],
	},
	"station": {
		"name": "LOCKDOWN", "verb": "START", "use": "START LOCKDOWN", "act": "spin", "sound": "boss-rage",
		"colour": Color("ff8a30"), "light": Color(1.0, 0.55, 0.3),
		"walls": [["console", "n", 0.0], ["suits", "n", 5.4], ["tanks", "n", 12.0], ["engine", "e", -3.6], ["cover", "s", 5.0]],
		"open": [["core", 7.6, -5.4, 0.0], ["cover", 8.0, 5.0, 45.0]],
	},
	"dojo": {
		"name": "TRIAL OF THREE", "verb": "STRIKE", "use": "STRIKE THE GONG", "act": "swing", "sound": "ding",
		"colour": Color("ff5a3a"), "light": Color(1.0, 0.5, 0.36),
		"walls": [["alcove", "n", 0.0], ["armour", "n", 3.8], ["taiko", "n", 6.4], ["swords", "e", -5.0], ["spears", "e", 5.0], ["fence", "s", 6.0]],
		"open": [["tree", 9.4, -9.4, 0.0], ["toro", 6.4, -6.4, 0.0], ["toro", 6.4, 6.4, 0.0]],
	},
	"plant": {
		"name": "LINE FAULT", "verb": "PULL", "use": "PULL THE LEVER", "act": "pull", "sound": "crusher-lift",
		"colour": Color("35d6ff"), "light": Color(0.4, 0.85, 1.0),
		"walls": [["console", "n", 0.0], ["rack", "n", 5.2], ["frame", "e", -4.2], ["arm", "e", 4.4], ["belt", "s", 5.0]],
		"open": [["boss-pillar", 8.2, -6.4, 0.0], ["tank", 8.0, 6.2, 0.0]],
	},
	"market": {
		"name": "FIGHT CLUB", "verb": "PLAY", "use": "PRESS START", "act": "press", "sound": "party-pop",
		"colour": Color("ff3aa8"), "light": Color(1.0, 0.4, 0.75),
		"walls": [["billboard", "n", 0.0], ["arcade", "n", 4.4], ["arcade", "n", 6.7], ["noodle", "n", 11.0], ["vend", "e", 7.0], ["barrier", "s", 5.0]],
		"open": [["lamp", 7.0, -6.0, 0.0], ["barrier", 8.4, 5.4, 45.0]],
	},
}

static func of(biome: String) -> Dictionary:
	return ROOMS.get(biome, ROOMS.forge)

static func colour(biome: String) -> Color:
	return of(biome).colour

## Where a ray from `from` along `way` meets the outline, as {at, inward}.
static func wall(outline: PackedVector2Array, from: Vector2, way: Vector2) -> Dictionary:
	var best := {}
	var near := INF
	for i in outline.size():
		var a := outline[i]
		var b := outline[(i + 1) % outline.size()]
		var hit: Variant = Geometry2D.segment_intersects_segment(from, from + way * 60.0, a, b)
		if hit != null and from.distance_to(hit) < near:
			near = from.distance_to(hit)
			best = {"at": hit, "inward": EnvWalls.inward_of(a, b, outline)}
	return best
