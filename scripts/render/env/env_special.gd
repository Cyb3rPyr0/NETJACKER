extends RefCounted
## The shop, item room and boss arena of each floor after the Forge. Wares, the merchant and the
## item choices keep the Forge's places, and every piece stays clear of the four doorways.
## Undercity: smugglers' stall, strongbox crypt, sluice cistern.
## Clinic: pharmacy, specimen lab, quarantine theatre.
## Server vault: parts exchange, data core, overclocked mainframe.

const Props := preload("res://scripts/render/test_prop_models.gd")
const Vault := preload("res://scripts/render/env/env_vault.gd")
const STEM: Dictionary = {"undercity": "sewer", "clinic": "clinic", "vault": "vault"}
const SIGNS: Dictionary = {"undercity": ["BLACK MARKET", Color("e8b860")], "clinic": ["PHARMACY", Color("7cf0a0")], "vault": ["EXCHANGE", Color("ffb030")]}
## Light thrown by each room's own fittings.
const LIGHTS: Dictionary = {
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
const HEAPS: Dictionary = {"undercity": Vector3(2.2, 1.3, 0.9), "clinic": Vector3(1.2, 2.0, 0.8), "vault": Vector3(1.0, 2.0, 0.7)}
const POSTS: Dictionary = {
	"undercity": [Vector2(5.2, 5.2), Vector2(-5.2, 5.2), Vector2(5.2, -5.2), Vector2(-5.2, -5.2)],
	"clinic": [Vector2(4.8, 4.8), Vector2(-4.8, 4.8), Vector2(4.8, -4.8), Vector2(-4.8, -4.8)],
	"vault": [Vector2(5.0, 5.0), Vector2(-5.0, 5.0), Vector2(5.0, -5.0), Vector2(-5.0, -5.0)],
}
const PILLARS: Dictionary = {
	"undercity": [Vector2(9.5, 6.5), Vector2(-9.5, 6.5), Vector2(9.5, -6.5), Vector2(-9.5, -6.5)],
	"clinic": [Vector2(7.5, 6.5), Vector2(-7.5, 6.5), Vector2(7.5, -6.5), Vector2(-7.5, -6.5)],
	"vault": [Vector2(10.0, 6.0), Vector2(-10.0, 6.0), Vector2(10.0, -6.0), Vector2(-10.0, -6.0)],
}
## Breakables with a set place, as [kind, x, z, yaw].
const PROPS: Dictionary = {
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
	"sewer-shop-pad": Vector2(1.9, 1.9), "sewer-item-floor": Vector2(8.0, 8.0), "sewer-boss-floor": Vector2(11.2, 11.2), "sewer-shop-rug": Vector2(8.16, 2.4),
	"clinic-shop-pad": Vector2(1.9, 1.9), "clinic-item-floor": Vector2(7.39, 7.39), "clinic-boss-floor": Vector2(10.35, 10.35), "clinic-shop-rug": Vector2(8.0, 2.4),
	"vault-shop-pad": Vector2(1.9, 1.9), "vault-item-floor": Vector2(7.39, 7.39), "vault-boss-floor": Vector2(10.35, 10.35), "vault-shop-rug": Vector2(8.0, 2.4),
}
## Arena pieces are drawn larger than modelled.
const GROW: Dictionary = {"boss-pillar": 1.15, "boss-gate": 1.2, "item-post": 1.1}

static var _inlays: Dictionary = {}

static func has(biome: String, theme: String) -> bool:
	return STEM.has(biome) and theme in ["shop", "item", "boss"]

static func props(biome: String, theme: String) -> Array:
	return PROPS.get(biome, {}).get(theme, [])

static func build(root: Node3D, biome: String, theme: String, free: Array[Vector2i], solid: Array[Dictionary], lamps: Array[Dictionary]) -> void:
	_root = root
	_biome = biome
	_theme = theme
	_solid = solid
	_lamps = lamps
	match theme:
		"shop":
			_shop(free)
		"item":
			_item(free)
		"boss":
			_boss(free)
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
	_inlay("shop-rug", Vector2(0.0, -2.2))
	for i in EnvInterior.SHOP_SLOTS:
		var slot: Vector3 = EnvInterior.shop_slot(i)
		_inlay("shop-pad", Vector2(slot.x, slot.z))
	_inlay("shop-pad", Vector2(EnvInterior.MARKET_SPOT.x, EnvInterior.MARKET_SPOT.z))
	for side in [-1.0, 1.0]:
		match _biome:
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
	EnvInterior._sign(_root, SIGNS[_biome][0], Vector3(0.0, 2.95, -7.5), SIGNS[_biome][1])

static func _item(free: Array[Vector2i]) -> void:
	_inlay("item-floor", Vector2.ZERO)
	for at: Vector2 in POSTS[_biome]:
		_put("item-post", at, 0.0)
		if _biome == "undercity":
			EnvLights.flame(_root, Vector3(at.x, 2.36, at.y), 1.9)
		_light(at * 0.8, 2.0, GLOW)
	for side in free:
		var way := Vector2(side)
		var yaw := rad_to_deg(atan2(-way.x, -way.y))
		if side == Vector2i(0, 1):
			# Kept low, so it never hides the room from the camera.
			if _biome == "undercity":
				_fit("hatch", way * 8.6, 0.0)
			else:
				_fit("medcounter" if _biome == "clinic" else "console", way * 9.45, yaw)
			continue
		_put("item-shrine", way * 9.45, yaw)
		_light(way * 8.0, 1.8, GLOW)
	for piece in ITEM_DRESSING[_biome]:
		_fit(piece[0], Vector2(piece[1], piece[2]), piece[3])
	if _biome == "vault":
		for side in [-1.0, 1.0]:
			_pad(Vector2(side * 8.0, -5.0), Vector2i(2, 1), Vault.MAT)
			_pad(Vector2(side * 4.0, -9.0), Vector2i(2, 1), Vault.VENT)
			_pad(Vector2(side * 5.0, 5.0), Vector2i(1, 1), Vault.VENT)
			_pad(Vector2(side * 5.0, -5.0), Vector2i(1, 1), Vault.VENT)

static func _boss(free: Array[Vector2i]) -> void:
	_inlay("boss-floor", Vector2.ZERO, 1.15)
	for at: Vector2 in PILLARS[_biome]:
		_put("boss-pillar", at, 0.0)
		_light(at - at.normalized() * 1.8, 2.2, WIDE_GLOW)
		if _biome == "vault":
			_pad(at, Vector2i(2, 2), 13)
	for side in free:
		var way := Vector2(side)
		var yaw := rad_to_deg(atan2(-way.x, -way.y))
		var wall := Vector2(way.x * 18.0, way.y * 14.0)
		if side == Vector2i(0, 1):
			_put("boss-low", wall - way * 0.6, yaw)
			continue
		_put("boss-gate", wall - way * 0.85, yaw)
		_light(wall - way * 3.6, 2.4, WIDE_GLOW)
		if _biome == "vault":
			_pad(wall - way, Vector2i(4, 1) if side.x == 0 else Vector2i(1, 4), Vault.VENT)
	if _biome == "undercity":
		for side in [-1.0, 1.0]:
			_put("lamp", Vector2(side * 6.0, -13.4), 0.0)
			_lamps.append({"at": Vector3(side * 6.0, 2.0, -12.4), "kind": GLOW, "colour": Color(1.0, 0.6, 0.26)})

static func _pad(at: Vector2, span: Vector2i, tile: int) -> void:
	var area := Rect2i(Vector2i(((at - Vault.origin) / Vault.TILE - Vector2(span) * 0.5).round()), span)
	for x in range(area.position.x, area.end.x):
		for y in range(area.position.y, area.end.y):
			Vault.laid[Vector2i(x, y)] = tile

static func _model(kind: String) -> Node3D:
	var packed: PackedScene = load("res://assets/models/props/%s-%s.glb" % [STEM[_biome], kind])
	return packed.instantiate() as Node3D

static func _put(kind: String, at: Vector2, yaw: float) -> void:
	var model := _model(kind)
	Props.paint_kit(model, _biome == "vault")
	var spot := Vector3(at.x, 0.0, at.y)
	var turn := deg_to_rad(yaw)
	var grow: float = GROW.get(kind, 1.0)
	model.position = spot
	model.rotation.y = turn
	model.scale = Vector3.ONE * grow
	_root.add_child(model)
	var size: Vector3 = SIZES.get(kind, HEAPS[_biome] if kind == "shop-heap" else Vector3(0.5, 2.3, 0.5)) * grow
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
	EnvBiome._place(_root, kind, Vector3(at.x, 0.0, at.y), yaw, EnvBiome.FITTINGS[kind], _solid, _biome)

static func _light(at: Vector2, height: float, kind: Dictionary) -> void:
	_lamps.append({"at": Vector3(at.x, height, at.y), "kind": kind, "colour": LIGHTS[_biome][_theme]})

## Flat floor markings, just above the floor.
static func _inlay(kind: String, at: Vector2, grow: float = 1.0) -> void:
	var id := "%s-%s" % [STEM[_biome], kind]
	if not _inlays.has(id):
		var paint := ShaderMaterial.new()
		paint.shader = INLAY
		paint.set_shader_parameter("art", load("res://assets/textures/inlays/%s.png" % id))
		_inlays[id] = paint
	var plane := PlaneMesh.new()
	plane.size = INLAYS[id] * grow
	var mesh := MeshInstance3D.new()
	mesh.mesh = plane
	mesh.material_override = _inlays[id]
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The Undercity's stone stands a little higher than tiled floors.
	mesh.position = Vector3(at.x, 0.026 if _biome == "undercity" else 0.011, at.y)
	_root.add_child(mesh)
