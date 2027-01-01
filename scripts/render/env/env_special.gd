extends RefCounted
## The shop, item room and boss arena of each floor. Wares, the merchant and the
## item choices keep the same places everywhere, and every piece stays clear of the four doorways.
## Forge: smithy stall, armory vault, blast furnace arena.
## Undercity: smugglers' stall, strongbox crypt, sluice cistern.
## Clinic: pharmacy, specimen lab, quarantine theatre.
## Server vault: parts exchange, data core, overclocked mainframe.

const Props := preload("res://scripts/render/test_prop_models.gd")
const Vault := preload("res://scripts/render/env/env_vault.gd")
const Challenge := preload("res://scripts/render/env/env_challenge.gd")
const STEM: Dictionary = {"forge": "forge", "undercity": "sewer", "clinic": "clinic", "vault": "vault"}
const SIGNS: Dictionary = {"forge": ["SMITHY", Color("ffd45a")], "undercity": ["BLACK MARKET", Color("e8b860")], "clinic": ["PHARMACY", Color("7cf0a0")], "vault": ["EXCHANGE", Color("ffb030")]}
## Light thrown by each room's own fittings.
const LIGHTS: Dictionary = {
	"forge": {"shop": Color(1.0, 0.8, 0.48), "item": Color(0.4, 0.82, 1.0), "boss": Color(1.0, 0.4, 0.24)},
	"undercity": {"shop": Color(1.0, 0.6, 0.26), "item": Color(1.0, 0.58, 0.24), "boss": Color(0.75, 0.95, 0.5)},
	"clinic": {"shop": Color(0.7, 1.0, 0.85), "item": Color(0.45, 0.9, 1.0), "boss": Color(1.0, 0.4, 0.4)},
	"vault": {"shop": Color(1.0, 0.72, 0.4), "item": Color(0.35, 0.75, 1.0), "boss": Color(1.0, 0.32, 0.28)},
}
## Collision sizes of the models, in metres.
const SIZES: Dictionary = {
	"shop-counter": Vector3(3.1, 1.05, 0.9), "shop-counter-wide": Vector3(3.6, 1.05, 0.9),
	"shop-shelf": Vector3(2.5, 2.2, 0.7), "shop-shelf-wide": Vector3(3.6, 2.2, 0.7), "shop-shelf-small": Vector3(2.0, 2.2, 0.7),
	"item-post": Vector3(1.0, 2.5, 1.0), "item-shrine": Vector3(3.0, 2.3, 0.9),
	"boss-pillar": Vector3(2.0, 3.2, 2.0), "boss-gate": Vector3(6.8, 3.0, 1.3), "boss-low": Vector3(6.4, 0.85, 1.0),
}
const HEAPS: Dictionary = {"forge": Vector3(1.4, 1.6, 1.1), "undercity": Vector3(2.2, 1.3, 0.9), "clinic": Vector3(1.2, 2.0, 0.8), "vault": Vector3(1.0, 2.0, 0.7)}
const POSTS: Dictionary = {
	"forge": [Vector2(4.7, 4.7), Vector2(-4.7, 4.7), Vector2(4.7, -4.7), Vector2(-4.7, -4.7)],
	"undercity": [Vector2(5.2, 5.2), Vector2(-5.2, 5.2), Vector2(5.2, -5.2), Vector2(-5.2, -5.2)],
	"clinic": [Vector2(4.8, 4.8), Vector2(-4.8, 4.8), Vector2(4.8, -4.8), Vector2(-4.8, -4.8)],
	"vault": [Vector2(5.0, 5.0), Vector2(-5.0, 5.0), Vector2(5.0, -5.0), Vector2(-5.0, -5.0)],
}
const PILLARS: Dictionary = {
	"forge": [Vector2(8.5, 6.0), Vector2(-8.5, 6.0), Vector2(8.5, -6.0), Vector2(-8.5, -6.0)],
	"undercity": [Vector2(9.5, 6.5), Vector2(-9.5, 6.5), Vector2(9.5, -6.5), Vector2(-9.5, -6.5)],
	"clinic": [Vector2(7.5, 6.5), Vector2(-7.5, 6.5), Vector2(7.5, -6.5), Vector2(-7.5, -6.5)],
	"vault": [Vector2(10.0, 6.0), Vector2(-10.0, 6.0), Vector2(10.0, -6.0), Vector2(-10.0, -6.0)],
}
## Breakables with a set place, as [kind, x, z, yaw].
const PROPS: Dictionary = {
	"forge": {
		"shop": [["forge-cargo", -8.9, 6.3, 0.0], ["boxes-c", -7.3, 6.35, 0.1], ["forge-ingots", -5.8, 6.3, 0.0], ["oil-barrel", -4.6, 6.4, 0.0], ["forge-toolbox", -3.4, 6.45, 0.0], ["forge-drums", 8.6, 6.35, 0.0], ["forge-coil", 3.6, 6.3, 0.0]],
		"item": [["forge-cargo", -5.2, 9.3, 0.0], ["boxes-c", -3.6, 9.35, 0.1], ["forge-ingots", 5.2, 9.25, 0.0], ["forge-toolbox", 3.6, 9.4, 0.0], ["forge-gas", 9.4, 4.2, -1.57], ["forge-coil", -9.25, 4.2, 1.57], ["forge-generator", -9.3, 6.4, 1.57], ["forge-welder", 9.3, 6.3, -1.57]],
	},
	"undercity": {
		"shop": [["wood-stack", -4.3, 6.2, 0.1], ["wood-crate", -3.2, 6.3, -0.2], ["wood-pile", -7.8, 4.0, 0.8], ["wood-tall", 8.0, 3.9, 0.3], ["wood-crate", 7.3, 4.7, -0.4]],
		"item": [["wood-stack", -7.6, 4.6, 0.7], ["wood-crate", -6.6, 5.8, 0.5], ["wood-pile", 7.6, 4.6, -0.7], ["wood-crate", 6.6, 5.8, -0.6]],
	},
	"clinic": {
		"shop": [["clinic-boxes", -7.2, 6.3, 0.0], ["clinic-totes", -6.0, 6.35, 0.0], ["clinic-box", -4.9, 6.4, 0.15], ["clinic-cart", 3.4, 6.4, 0.0]],
		"item": [["clinic-cold", -7.3, 6.0, 1.57], ["clinic-box", -7.3, 7.3, 0.0], ["clinic-totes", 7.3, 6.2, -1.57], ["clinic-monitor", 7.4, 7.4, -1.57]],
	},
	"vault": {
		"shop": [["vault-boxes", -7.0, 6.3, 0.0], ["vault-flight", -5.7, 6.35, 0.1], ["vault-drives", -4.4, 6.4, -0.1], ["vault-ups", -3.3, 6.4, 0.0]],
		"item": [["vault-battery", -8.8, 5.3, 0.0], ["vault-case", -7.4, 5.4, 0.2], ["vault-blades", 8.8, 5.3, 0.0], ["vault-drives", 7.5, 5.4, -0.2]],
	},
}
## Furniture along the walls of the item room, as [kind, x, z, yaw in degrees].
const ITEM_DRESSING: Dictionary = {
	"forge": [["control", -8.7, -7.6, 0.0], ["control", 8.7, -7.6, 0.0], ["stock", -9.45, -4.2, 90.0], ["stock", 9.45, -4.2, -90.0]],
	"undercity": [["pipe", -6.6, -6.6, 45.0], ["pipe", 6.6, -6.6, -45.0]],
	"clinic": [["fridge", -5.0, -7.45, 0.0], ["cabinet", 5.0, -7.5, 0.0], ["pod", -7.0, -6.4, 0.0], ["pod", 7.0, -6.4, 0.0]],
	"vault": [["console", -8.0, -5.4, 0.0], ["console", 8.0, -5.4, 0.0], ["cooler", -4.0, -9.35, 0.0], ["cooler", 4.0, -9.35, 0.0]],
}
const GLOW := {"energy": 1.8, "reach": 5.4}
const WIDE_GLOW := {"energy": 2.0, "reach": 7.0}

static var _root: Node3D
static var _biome: String
static var _theme: String
static var _solid: Array[Dictionary]
static var _lamps: Array[Dictionary]
const INLAY: Shader = preload("res://scripts/render/env/env_inlay.gdshader")
const INLAYS: Dictionary = {
	"forge-shop-pad": Vector2(1.9, 1.9), "forge-item-floor": Vector2(8.0, 8.0), "forge-boss-floor": Vector2(11.2, 11.2), "forge-shop-rug": Vector2(6.3, 1.4),
	"sewer-shop-pad": Vector2(1.9, 1.9), "sewer-item-floor": Vector2(8.0, 8.0), "sewer-boss-floor": Vector2(11.2, 11.2), "sewer-shop-rug": Vector2(8.16, 2.4),
	"clinic-shop-pad": Vector2(1.9, 1.9), "clinic-item-floor": Vector2(7.39, 7.39), "clinic-boss-floor": Vector2(10.35, 10.35), "clinic-shop-rug": Vector2(8.0, 2.4),
	"vault-shop-pad": Vector2(1.9, 1.9), "vault-item-floor": Vector2(7.39, 7.39), "vault-boss-floor": Vector2(10.35, 10.35), "vault-shop-rug": Vector2(8.0, 2.4),
}
## Arena pieces are drawn larger than modelled.
const GROW: Dictionary = {"boss-pillar": 1.15, "boss-gate": 1.2, "item-post": 1.1}
## The Forge's own models for shared pieces, as [file, size, scale].
const FORGE_PIECES: Dictionary = {
	"shop-counter": ["shop-counter-28", Vector3(2.8, 1.0, 0.8), 1.15], "shop-counter-wide": ["shop-counter-32", Vector3(3.2, 1.0, 0.8), 1.15],
	"shop-shelf": ["shop-rack-22", Vector3(2.2, 2.0, 0.6), 1.15], "shop-shelf-wide": ["shop-rack-32", Vector3(3.2, 2.0, 0.6), 1.15],
	"shop-shelf-small": ["shop-rack-18", Vector3(1.8, 2.0, 0.6), 1.15],
	"item-post": ["item-pylon", Vector3(1.0, 2.5, 1.0), 1.15], "item-shrine": ["forge-item-shrine", Vector3(3.0, 2.3, 0.9), 1.15],
	"item-locker": ["item-locker", Vector3(2.8, 2.0, 0.7), 1.1], "boss-reactor": ["boss-reactor", Vector3(6.4, 2.6, 1.2), 1.15], "item-low": ["forge-item-low", Vector3(2.6, 0.8, 0.9), 1.1],
	"boss-pillar": ["boss-pillar", Vector3(1.6, 2.6, 1.6), 1.3], "boss-low": ["shop-counter-50", Vector3(5.0, 1.0, 0.84), 1.25],
}
## Inlays of the later floors all share these sizes.
const LATER_INLAYS: Dictionary = {"shop-pad": Vector2(1.9, 1.9), "shop-rug": Vector2(8.0, 2.4), "item-floor": Vector2(8.0, 8.0), "boss-floor": Vector2(11.2, 11.2), "challenge-floor": Vector2(10.0, 10.0)}
const MOLTEN := Color(1.0, 0.5, 0.18)

static var _inlays: Dictionary = {}
## The later floor's own dressing, empty on the first four floors.
static var _own: Dictionary = {}
## The outline and doors of the challenge room being built.
static var outline := PackedVector2Array()
static var doors: Array = []

static func _stem() -> String:
	return STEM.get(_biome, _biome)

static func _four(at: Vector2) -> Array:
	return [at, Vector2(-at.x, at.y), Vector2(at.x, -at.y), -at]

## The later floors' fixed pieces, mirrored across the middle.
static func _dress() -> void:
	for side in [-1.0, 1.0]:
		for p in _own.get(_theme, []):
			var at := Vector2(side * float(p[1]), p[2])
			var yaw: float = side * float(p[3])
			if SIZES.has(p[0]) or p[0] == "shop-heap":
				_put(p[0], at, yaw)
			else:
				_fit("%s-%s" % [_biome, p[0]], at, yaw)
		for at: Vector2 in _own.get("lit", {}).get(_theme, []):
			_light(Vector2(side * at.x, at.y), 1.8, GLOW)

static func has(biome: String, theme: String) -> bool:
	return (STEM.has(biome) or EnvPanels.Later.has(biome)) and theme in ["shop", "item", "boss", "challenge"]

static func props(biome: String, theme: String) -> Array:
	if EnvPanels.Later.has(biome):
		var own: Array = EnvPanels.Later.LOOKS[biome].SPECIAL.props.get(theme, [])
		return own.map(func(p: Array) -> Array: return ["%s-%s" % [biome, p[0]], p[1], p[2], p[3]])
	return PROPS.get(biome, {}).get(theme, [])

static func build(root: Node3D, biome: String, theme: String, free: Array[Vector2i], solid: Array[Dictionary], lamps: Array[Dictionary]) -> void:
	_root = root
	_biome = biome
	_theme = theme
	_solid = solid
	_lamps = lamps
	_own = EnvPanels.Later.LOOKS[biome].SPECIAL if EnvPanels.Later.has(biome) else {}
	var before := lamps.size()
	match theme:
		"shop":
			_shop(free)
		"item":
			_item(free)
		"boss":
			_boss(free)
		"challenge":
			_challenge()
	if biome == "forge":
		# The fittings' own lamps come first, so lower light settings keep them.
		var own: Array[Dictionary] = lamps.slice(before)
		var rest: Array[Dictionary] = lamps.slice(0, before)
		lamps.assign(own + rest)
	if biome == "undercity":
		# Torchlight, like the rest of the Undercity.
		for lamp in lamps:
			if not lamp.has("colour"):
				lamp["colour"] = Color(1.0, 0.45, 0.22) if theme == "boss" else Color(1.0, 0.62, 0.3)
	_root = null
	_solid = []
	_lamps = []

static func _shop(free: Array[Vector2i]) -> void:
	var closed: bool = free.has(Vector2i(0, -1))
	var back := -6.55
	for side in [-1.0, 1.0]:
		_put("shop-counter", Vector2(side * 3.35, EnvInterior.COUNTER_Z), 0.0)
		_put("shop-shelf", Vector2(side * 3.15, back), 0.0)
		_light(Vector2(side * 3.3, EnvInterior.COUNTER_Z + 1.2), 1.8, GLOW)
	if closed:
		_put("shop-counter-wide", Vector2(0.0, EnvInterior.COUNTER_Z), 0.0)
		_put("shop-shelf-wide", Vector2(0.0, back), 0.0)
	EnvInterior._merchant(_root, Vector3(0.0 if closed else -3.3, 0.0, EnvInterior.MERCHANT_Z), _solid)
	# In the Forge a lava tube runs in front of the counter, so the mat lies beyond it.
	_inlay("shop-rug", Vector2(0.0, -0.5 if _biome == "forge" else -2.2))
	for i in EnvInterior.SHOP_SLOTS:
		var slot: Vector3 = EnvInterior.shop_slot(i)
		_inlay("shop-pad", Vector2(slot.x, slot.z))
	_inlay("shop-pad", Vector2(EnvInterior.MARKET_SPOT.x, EnvInterior.MARKET_SPOT.z))
	for side in [-1.0, 1.0]:
		match _biome:
			"forge":
				_put("shop-heap", Vector2(side * 5.6, -6.3), 0.0)
				_lamps.append({"at": Vector3(side * 5.6, 1.4, -4.9), "kind": GLOW, "colour": MOLTEN})
				_fit("lathe" if side < 0.0 else "stock", Vector2(side * 8.1, -6.4), 0.0)
				_put("lamp", Vector2(side * 5.6, -4.4), 0.0)
				_put("shop-shelf-small", Vector2(side * 9.55, -4.1), -side * 90.0)
				_put("shop-shelf-small", Vector2(side * 9.55, 3.0), -side * 90.0)
				_light(Vector2(side * 8.2, 2.6), 1.8, GLOW)
			"undercity":
				_put("shop-shelf-wide", Vector2(side * 7.65, -4.65), -side * 45.0)
				_put("lamp", Vector2(side * 5.6, -4.6), 0.0)
				_light(Vector2(side * 6.6, -3.4), 1.8, GLOW)
			"clinic":
				_put("shop-shelf-small", Vector2(side * 9.55, -3.2), -side * 90.0)
				_put("shop-shelf-small", Vector2(side * 9.55, 2.9), -side * 90.0)
				_fit("fridge", Vector2(side * 5.4, -6.5), 0.0)
				_put("shop-heap", Vector2(side * 7.1, -6.5), 0.0)
			"vault":
				_put("shop-shelf", Vector2(side * 9.55, -3.3), -side * 90.0)
				_put("shop-shelf", Vector2(side * 9.55, 3.3), -side * 90.0)
				_put("shop-shelf-small", Vector2(side * 5.6, back), 0.0)
				_put("shop-heap", Vector2(side * 7.4, -6.5), 0.0)
	if _biome == "vault":
		_pad(Vector2(0.0, -6.0), Vector2i(8, 1), Vault.VENT)
	if _biome == "undercity":
		for side in [Vector2i(1, 0), Vector2i(-1, 0)]:
			if free.has(side):
				_put("shop-shelf-wide", Vector2(side.x * 9.55, 0.0), -side.x * 90.0)
		_put("shop-heap", Vector2(-6.1, 5.7), 45.0)
	_dress()
	var title: Array = SIGNS.get(_biome, _own.get("sign", []))
	EnvInterior._sign(_root, title[0], Vector3(0.0, 2.95, -7.5), title[1])

static func _item(free: Array[Vector2i]) -> void:
	_inlay("item-floor", Vector2.ZERO)
	for at: Vector2 in (POSTS[_biome] if _own.is_empty() else _four(_own.post)):
		_put("item-post", at, 0.0)
		if _biome == "undercity":
			EnvLights.flame(_root, Vector3(at.x, 2.36, at.y), 1.9)
		_light(at * 0.8, 2.0, GLOW)
	for side in free:
		var way := Vector2(side)
		var yaw := rad_to_deg(atan2(-way.x, -way.y))
		if side == Vector2i(0, 1):
			# Kept low, so it never hides the room from the camera.
			if _biome == "forge":
				_put("item-low", way * 9.4, yaw)
			elif _biome == "undercity":
				_fit("hatch", way * 8.6, 0.0)
			elif not _own.is_empty():
				_fit("%s-%s" % [_biome, _own.low[0]], way * float(_own.low[1]), yaw)
			else:
				_fit("medcounter" if _biome == "clinic" else "console", way * 9.45, yaw)
			continue
		_put("item-shrine", way * (9.35 if _biome == "forge" else 9.45), yaw)
		_light(way * 8.0, 1.8, GLOW)
	if _biome == "forge":
		for side in [-1.0, 1.0]:
			_put("item-locker", Vector2(side * 4.4, -9.5), 0.0)
			_light(Vector2(side * 4.4, -8.2), 1.8, GLOW)
	for piece in ITEM_DRESSING.get(_biome, []):
		_fit(piece[0], Vector2(piece[1], piece[2]), piece[3])
	_dress()
	if _biome == "vault":
		for side in [-1.0, 1.0]:
			_pad(Vector2(side * 8.0, -5.0), Vector2i(2, 1), Vault.MAT)
			_pad(Vector2(side * 4.0, -9.0), Vector2i(2, 1), Vault.VENT)
			_pad(Vector2(side * 5.0, 5.0), Vector2i(1, 1), Vault.VENT)
			_pad(Vector2(side * 5.0, -5.0), Vector2i(1, 1), Vault.VENT)

static func _boss(free: Array[Vector2i]) -> void:
	_inlay("boss-floor", Vector2.ZERO, _own.get("inlay", 1.1 if _biome == "forge" else 1.15))
	# Themed bosses need the floor open, so only the lamps and pads of the old pillars stay.
	for at: Vector2 in (PILLARS[_biome] if _own.is_empty() else _four(_own.pillar)):
		_light(at - at.normalized() * 1.8, 2.2, WIDE_GLOW)
		if _biome == "vault":
			_pad(at, Vector2i(2, 2), 13)
	for side in free:
		var way := Vector2(side)
		var yaw := rad_to_deg(atan2(-way.x, -way.y))
		var reach: Vector2 = _own.get("reach", Vector2(18.0, 14.0))
		var wall := Vector2(way.x * reach.x, way.y * reach.y)
		if _own.has("gates") and not _own.gates.has(side):
			continue
		if side == Vector2i(0, 1):
			_put("boss-low", wall - way * 0.6, yaw)
			continue
		# The Transit gate reads as a carriage parked in front of the boss.
		if _biome == "transit" and side.y < 0:
			_light(wall - way * 3.6, 2.4, WIDE_GLOW)
			continue
		# The Forge keeps its blast furnace on the north wall and reactors on the sides.
		_put("boss-reactor" if _biome == "forge" and side.x != 0 else "boss-gate", wall - way * 0.85, yaw)
		_light(wall - way * 3.6, 2.4, WIDE_GLOW)
		if _biome == "vault":
			_pad(wall - way, Vector2i(4, 1) if side.x == 0 else Vector2i(1, 4), Vault.VENT)
	if _biome == "forge":
		for side in [-1.0, 1.0]:
			var hearth := Vector3(side * 8.6, 0.0, -12.6)
			EnvBiome._place(_root, "furnace", hearth, 0.0, EnvBiome._forge_size("furnace"), _solid, _biome)
			_lamps.append({"at": hearth + Vector3(0.0, 1.8, 2.6), "kind": WIDE_GLOW, "colour": MOLTEN})
			_fit("control", Vector2(side * 5.6, -13.45), 0.0)
			_fit("ladle", Vector2(side * 16.6, -6.4), -side * 90.0)
			_lamps.append({"at": Vector3(side * 15.2, 1.8, -6.4), "kind": GLOW, "colour": MOLTEN})
			_fit("stock", Vector2(side * 17.45, 6.3), -side * 90.0)
			_fit("lathe", Vector2(side * 8.4, 13.4), 180.0)
			_light(Vector2(side * 8.4, 12.0), 1.8, GLOW)
	_dress()
	if _biome == "undercity":
		for side in [-1.0, 1.0]:
			_put("lamp", Vector2(side * 6.0, -13.4), 0.0)
			_lamps.append({"at": Vector3(side * 6.0, 2.0, -12.4), "kind": GLOW, "colour": Color(1.0, 0.6, 0.26)})

static func _challenge() -> void:
	var room: Dictionary = Challenge.of(_biome)
	_inlay("challenge-floor", Vector2.ZERO)
	_light(Vector2.ZERO, 2.6, WIDE_GLOW)
	for p in room.walls:
		var kind: String = p[0]
		var off: float = p[2]
		for side in ([1.0] if off == 0.0 and p[1] != "e" else [1.0, -1.0]):
			var from := Vector2(side * off, 0.0)
			var way := Vector2(0.0, -1.0 if p[1] == "n" else 1.0)
			if p[1] == "e":
				from = Vector2(0.0, off)
				way = Vector2(side, 0.0)
			var hit := Challenge.wall(outline, from, way)
			if hit.is_empty():
				continue
			var inward: Vector2 = hit.inward
			var size := _challenge_size(kind)
			var at: Vector2 = hit.at + inward * (size.y * 0.5 + 0.12)
			if _challenge_piece(kind, at, atan2(inward.x, inward.y)) and p[1] != "s":
				_light(at + inward * 1.6, 1.8, GLOW)
	for p in room.open:
		for side in ([1.0] if p[1] == 0.0 else [1.0, -1.0]):
			var at := Vector2(side * float(p[1]), p[2])
			if _challenge_piece(p[0], at, deg_to_rad(side * float(p[3]))):
				if _biome == "undercity" and p[0] == "item-post":
					EnvLights.flame(_root, Vector3(at.x, 2.36, at.y), 1.9)
				if p[0] != "firebarrel":
					_light(at - at.normalized() * 1.6, 2.0, GLOW)
				if _biome == "vault":
					_pad(at, Vector2i(2, 2), 13)
	var top := Challenge.wall(outline, Vector2.ZERO, Vector2.UP)
	if not top.is_empty():
		EnvInterior._sign(_root, room.name, Vector3(0.0, 3.1, top.at.y - 0.5), room.colour)

static func _challenge_size(kind: String) -> Vector2:
	var size: Vector3
	if _biome == "forge" and FORGE_PIECES.has(kind):
		size = FORGE_PIECES[kind][1] * float(FORGE_PIECES[kind][2])
	elif SIZES.has(kind):
		size = SIZES[kind] * float(GROW.get(kind, 1.0))
	elif kind == "furnace":
		size = EnvBiome._forge_size(kind) * 1.15
	else:
		size = (EnvBiome.FITTINGS[kind] if _own.is_empty() else Props.Later.FITTINGS["%s-%s" % [_biome, kind]]) * (1.0 if _biome == "plant" else 1.15)
	return Vector2(size.x, size.z)

## Stands one piece unless it would crowd the doorway or the way in from it.
static func _challenge_piece(kind: String, at: Vector2, turn: float) -> bool:
	var size := _challenge_size(kind)
	for door in doors:
		var d: Vector2 = door.position
		if at.distance_to(d) < 2.2 + size.x * 0.5 or EnvFloor.on_path(at, doors, Vector2.ZERO, maxf(size.x, size.y) * 0.5):
			return false
	var yaw := rad_to_deg(turn)
	if SIZES.has(kind):
		_put(kind, at, yaw)
	elif kind == "furnace":
		EnvBiome._place(_root, kind, Vector3(at.x, 0.0, at.y), yaw, EnvBiome._forge_size(kind), _solid, _biome)
	else:
		var before := _solid.size()
		_fit(kind if _own.is_empty() else "%s-%s" % [_biome, kind], at, yaw)
		if size.x > size.y * 1.6:
			_solid.resize(before)
			var n := ceili(size.x / size.y)
			for i in n:
				var off := Vector3((i + 0.5) / n * size.x - size.x * 0.5, 0.0, 0.0).rotated(Vector3.UP, turn)
				_solid.append({"at": Vector3(at.x, 0.0, at.y) + off, "radius": size.y * 0.55})
	return true

static func _pad(at: Vector2, span: Vector2i, tile: int) -> void:
	var area := Rect2i(Vector2i(((at - Vault.origin) / Vault.TILE - Vector2(span) * 0.5).round()), span)
	for x in range(area.position.x, area.end.x):
		for y in range(area.position.y, area.end.y):
			Vault.laid[Vector2i(x, y)] = tile

static func _put(kind: String, at: Vector2, yaw: float) -> void:
	var file := "%s-%s" % [_stem(), kind]
	var grow: float = 1.0 if _biome == "plant" else GROW.get(kind, 1.0)
	var base: Vector3 = SIZES.get(kind, HEAPS.get(_biome, _own.get("heap", Vector3.ONE)) if kind == "shop-heap" else Vector3(0.5, 2.3, 0.5))
	if _biome == "forge" and FORGE_PIECES.has(kind):
		file = FORGE_PIECES[kind][0]
		base = FORGE_PIECES[kind][1]
		grow = FORGE_PIECES[kind][2]
	var model: Node3D
	if _own.is_empty():
		model = preload("res://scripts/render/mesh_join.gd").scene("res://assets/models/props/%s.glb" % file).instantiate() as Node3D
		Props.paint_kit(model, _biome == "vault", _biome == "forge")
	else:
		model = Props.later(file)
	EnvBiome.PropLava.add(model, file)
	var spot := Vector3(at.x, 0.0, at.y)
	var turn := deg_to_rad(yaw)
	model.position = spot
	model.rotation.y = turn
	model.scale = Vector3.ONE * grow
	_root.add_child(model)
	var size: Vector3 = base * grow
	EnvBiome.fittings.append({"kind": kind, "at": at, "turn": turn, "size": Vector2(size.x, size.z)})
	if kind in ["item-post", "boss-pillar", "lamp"]:
		EnvInterior._post(_root, spot, size.x * 0.5, size.y)
		_solid.append({"at": spot, "radius": size.x * 0.5})
		return
	EnvWalls.box(_root, spot + Vector3.UP * size.y * 0.5, size, turn)
	# Long furniture is covered by a chain of circles.
	var n: int = maxi(1, ceili(size.x / (size.z * 1.4)))
	for i in n:
		var off := Vector3((i + 0.5) / n * size.x - size.x * 0.5, 0.0, 0.0).rotated(Vector3.UP, turn)
		_solid.append({"at": spot + off, "radius": maxf(size.z, size.x / n) * 0.55})

static func _fit(kind: String, at: Vector2, yaw: float) -> void:
	EnvBiome._place(_root, kind, Vector3(at.x, 0.0, at.y), yaw, EnvBiome.FITTINGS.get(kind, Vector3.ONE), _solid, _biome)

static func _light(at: Vector2, height: float, kind: Dictionary) -> void:
	if _theme == "challenge":
		_lamps.append({"at": Vector3(at.x, height, at.y), "kind": kind, "colour": Challenge.of(_biome).light})
		return
	_lamps.append({"at": Vector3(at.x, height, at.y), "kind": kind, "colour": LIGHTS.get(_biome, _own.get("lights", {}))[_theme]})

## Flat floor markings, just above the floor.
static func _inlay(kind: String, at: Vector2, grow: float = 1.0) -> void:
	var id := "%s-%s" % [_stem(), kind]
	if _biome == "plant":
		return
	if not _inlays.has(id):
		var paint := ShaderMaterial.new()
		paint.shader = INLAY
		paint.set_shader_parameter("art", load("res://assets/textures/inlays/%s.webp" % id))
		if _biome == "forge":
			# The Forge's dark steel needs a lift to read against its floor.
			paint.set_shader_parameter("self_light", 0.9)
		_inlays[id] = paint
	var plane := PlaneMesh.new()
	plane.size = INLAYS.get(id, LATER_INLAYS[kind]) * grow
	var mesh := MeshInstance3D.new()
	mesh.mesh = plane
	mesh.material_override = _inlays[id]
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The Undercity's stone stands a little higher than tiled floors.
	mesh.position = Vector3(at.x, 0.026 if _biome == "undercity" else 0.014 if _biome == "forge" else 0.011, at.y)
	_root.add_child(mesh)
