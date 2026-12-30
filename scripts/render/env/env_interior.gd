class_name EnvInterior
extends RefCounted
## Fixed furniture for the shop, the item room, the boss arena and locked rooms. Built from plain boxes in the wall paints.
## Doors can be on any side, so every piece keeps clear of the four doorways.

const SignFont: FontFile = preload("res://assets/fonts/menu_bold.ttf")
const Merchant := preload("res://scripts/render/test_merchant.gd")
const SIDES: Array[Vector2i] = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]

const SHOP_SLOTS := 5
const SHOP_SPACING := 2.5
const MARKET_SPOT := Vector3(5.8, 0.0, 4.6)
const REROLL_SPOT := Vector3(6.2, 0.0, -2.4)
const COUNTER_Z := -4.4
const RACK_Z := -6.6
const MERCHANT_Z := -5.3
const ITEM_SPREAD := 2.1
const PYLON := 4.6
const PILLAR := Vector2(8.0, 5.6)
const PILLAR_RADIUS := 0.9
## Flat inlays stay under the glow on the floor below the player.
const INLAY := 0.02
const INLAY_Y := -0.002

const PYLON_LIGHT := {"energy": 1.7, "reach": 5.0}
const PILLAR_LIGHT := {"energy": 1.9, "reach": 5.6}
const COUNTER_LIGHT := {"energy": 1.5, "reach": 4.4}
static var biome: String = "forge"

## Crates and barrels with a set place, as [kind, x, z, yaw].
const PROPS: Dictionary = {
	"shop": [["boxes-b", -6.6, 5.6, 0.7], ["boxes-c", -8.3, 4.0, 0.9], ["oil-barrel", -5.0, 6.0, 0.0]],
	"cache": [],
	"item": [["boxes-c", 7.0, 3.4, -0.8], ["boxes-a", -7.0, 3.4, 0.8], ["oil-barrel", -3.4, 7.0, 0.0]],
}

## Returns {at, radius} for everything solid. Adds its own lights to `lamps`.
## A `shell` has its own floor markings, so only the shop keeps the pads under its wares.
static func build(parent: Node3D, theme: String, doors: Array, lamps: Array[Dictionary], shell: bool = false, outline: PackedVector2Array = PackedVector2Array(), seed_value: int = 1) -> Array[Dictionary]:
	var solid: Array[Dictionary] = []
	EnvBiome.mounts.clear()
	EnvBiome.Layout.clear()
	# The lounge keeps only its own furniture.
	if theme == "lounge":
		return solid
	if not theme in EnvShapes.SPECIAL:
		var room := Node3D.new()
		room.name = "EnvInterior"
		parent.add_child(room)
		if biome == "forge":
			EnvBiome.forge(room, outline, doors, seed_value, solid, lamps)
			if theme == "fight" and not outline.is_empty():
				EnvBiome.Layout.build(room, biome, outline, doors, solid, seed_value)
		else:
			EnvBiome.dress(room, biome, outline, doors, solid, seed_value)
		return solid
	var root := Node3D.new()
	root.name = "EnvInterior"
	parent.add_child(root)
	var free: Array[Vector2i] = SIDES.filter(func(side: Vector2i) -> bool: return not doors.any(func(door: Dictionary) -> bool: return door.dir == side))
	match theme:
		"shop":
			_shop(root, free, solid, lamps)
		"item":
			_vault(root, free, solid, lamps, shell)
		"boss":
			if biome == "forge":
				_arena(root, free, solid, lamps, shell)
			else:
				_biome_boss(root, free, solid, lamps)
		"cache":
			if not shell:
				_lay(root, _pad(), Vector3.ZERO, 0.0)
	EnvBiome.special(root, biome, theme, free, solid)
	if theme == "boss" and EnvBiome.Layout.has(biome) and not outline.is_empty():
		EnvBiome.Layout.build(root, biome, outline, doors, solid, seed_value, true)
	return solid

## Wares stand in a shallow arc in front of the counter.
static func shop_slot(index: int) -> Vector3:
	var x: float = (index - (SHOP_SLOTS - 1) * 0.5) * SHOP_SPACING
	return Vector3(x, 0.0, 2.2 - 0.05 * x * x)

static func _shop(root: Node3D, free: Array[Vector2i], solid: Array[Dictionary], lamps: Array[Dictionary]) -> void:
	for side in [-1.0, 1.0]:
		EnvBiome._place(root, "counter-28", Vector3(side * 3.0, 0.0, COUNTER_Z), 0.0, Vector3(2.8, 1.0, 0.8), solid, biome)
		EnvBiome._place(root, "rack-22", Vector3(side * 2.75, 0.0, RACK_Z), 0.0, Vector3(2.2, 2.0, 0.6), solid, biome)
		lamps.append({"at": Vector3(side * 3.0, 1.5, COUNTER_Z + 1.0), "kind": COUNTER_LIGHT})
		for end in [-1.0, 1.0]:
			EnvBiome._place(root, "rack-18", Vector3(side * 9.6, 0.0, end * 2.7), -side * 90.0, Vector3(1.8, 2.0, 0.6), solid, biome)
	if free.has(Vector2i(0, -1)):
		EnvBiome._place(root, "counter-32", Vector3(0.0, 0.0, COUNTER_Z), 0.0, Vector3(3.2, 1.0, 0.8), solid, biome)
		EnvBiome._place(root, "rack-32", Vector3(0.0, 0.0, RACK_Z), 0.0, Vector3(3.2, 2.0, 0.6), solid, biome)
	# The middle counter is missing when the north door is there, so he works the left one, clear of its till.
	_merchant(root, Vector3(0.0 if free.has(Vector2i(0, -1)) else -3.3, 0.0, MERCHANT_Z), solid)
	for i in SHOP_SLOTS:
		_lay(root, _pad(), shop_slot(i), 0.0)
	_lay(root, _pad(), MARKET_SPOT, 0.0)
	_sign(root, "SHOP", Vector3(0.0, 2.84, -7.5))

static func _merchant(root: Node3D, at: Vector3, solid: Array[Dictionary]) -> void:
	var model: Node3D = Merchant.build()
	root.add_child(model)
	model.position = at
	_post(root, at, Merchant.RADIUS, Merchant.HEIGHT)
	solid.append({"at": at, "radius": Merchant.RADIUS})

static func _vault(root: Node3D, free: Array[Vector2i], solid: Array[Dictionary], lamps: Array[Dictionary], shell: bool) -> void:
	var dais: Array = [
		[Vector3(0.0, INLAY_Y, 0.0), Vector3(6.6, INLAY, 6.6), "gunlight", 45.0],
		[Vector3(0.0, INLAY_Y + 0.003, 0.0), Vector3(5.7, INLAY, 5.7), "polymer", 45.0],
	]
	for i in 3:
		for yaw in [45.0, 135.0]:
			dais.append([Basis(Vector3.UP, deg_to_rad(yaw)) * Vector3(0.0, 0.0, (i - 1) * 1.42) + Vector3.UP * (INLAY_Y + 0.006), Vector3(5.7, INLAY, 0.07), "ink", yaw])
	for i in 4:
		var yaw: float = 45.0 + 90.0 * i
		var out := Basis(Vector3.UP, deg_to_rad(yaw)) * Vector3.BACK
		dais.append([out * 3.08 + Vector3.UP * 0.01, Vector3(4.6, 0.03, 0.10), "orange", yaw])
		dais.append([out * 4.6 + Vector3.UP * 0.02, Vector3(0.16, 0.06, 2.6), "metal", yaw])
	if not shell:
		_lay(root, dais, Vector3.ZERO, 0.0)
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			var at := Vector3(x * PYLON, 0.0, z * PYLON)
			EnvBiome._place(root, "pylon", at, 45.0, Vector3(0.8, 2.4, 0.8), solid, biome)
			lamps.append({"at": at * 0.78 + Vector3.UP * 1.5, "kind": PYLON_LIGHT})
	for side in free:
		EnvBiome._place(root, "locker", Vector3(side.x, 0.0, side.y) * 9.65, _facing_in(side), Vector3(2.8, 2.0, 0.7), solid, biome)

static func _arena(root: Node3D, free: Array[Vector2i], solid: Array[Dictionary], lamps: Array[Dictionary], shell: bool) -> void:
	var seal: Array = []
	for i in 8:
		var yaw: float = 45.0 * i
		var out := Basis(Vector3.UP, deg_to_rad(yaw)) * Vector3.BACK
		seal.append([out * 5.0 + Vector3.UP * INLAY_Y, Vector3(4.05, INLAY, 0.42), "gunlight", yaw])
		seal.append([out * 2.6 + Vector3.UP * INLAY_Y, Vector3(2.1, INLAY, 0.30), "metal", yaw])
		seal.append([out * 3.8 + Vector3.UP * (INLAY_Y - 0.003), Vector3(0.24, INLAY, 2.2), "metal", yaw])
	if not shell:
		_lay(root, seal, Vector3.ZERO, 0.0)
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			var at := Vector3(x * PILLAR.x, 0.0, z * PILLAR.y)
			EnvBiome._place(root, "pillar", at, 0.0, Vector3(1.6, 2.6, 1.6), solid, biome)
			_post(root, at, PILLAR_RADIUS, 2.6)
			solid.append({"at": at, "radius": PILLAR_RADIUS})
			lamps.append({"at": at + Vector3(-x * 1.3, 1.6, -z * 0.9), "kind": PILLAR_LIGHT})
	for side in free:
		var reach := Vector3(side.x * 17.3, 0.0, side.y * 13.3)
		# The south one would hide the fight from the camera, so it stays low.
		if side == Vector2i(0, 1):
			EnvBiome._place(root, "counter-50", reach, 180.0, Vector3(5.0, 1.0, 0.8), solid, biome)
			continue
		EnvBiome._place(root, "reactor", reach, _facing_in(side), Vector3(6.4, 2.6, 1.2), solid, biome)

static func _biome_boss(root: Node3D, free: Array[Vector2i], solid: Array[Dictionary], lamps: Array[Dictionary]) -> void:
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			var at := Vector3(x * 8.0, 0.0, z * 5.6)
			var kind: String = "row" if biome == "vault" else ("bed" if biome == "clinic" else ("pipe-pump" if z < 0.0 else "pipe-manifold"))
			if biome == "vault":
				at = EnvBiome.vault_pad(at, 0.0)
			EnvBiome._place(root, kind, at, 0.0, Vector3(1.6, 2.0, 1.0), solid, biome)
			lamps.append({"at": at + Vector3(0.0, 1.6, 0.0), "kind": PILLAR_LIGHT})
	for side in free:
		if side == Vector2i(0, 1):
			continue
		var reach := Vector3(side.x * 12.0, 0.0, side.y * 10.0)
		var extra: String = "cabinet" if biome == "clinic" else ("hatch" if biome == "undercity" else "row")
		if biome == "vault":
			reach = EnvBiome.vault_pad(reach, deg_to_rad(_facing_in(side)))
		EnvBiome._place(root, extra, reach, _facing_in(side), Vector3(1.4, 1.6, 0.8), solid, biome)

static func _facing_in(side: Vector2i) -> float:
	return rad_to_deg(atan2(-float(side.x), -float(side.y)))

static func _counter(width: float) -> Array:
	return [
		[Vector3(0.0, 0.44, 0.0), Vector3(width, 0.88, 0.66), "gun"],
		[Vector3(0.0, 0.93, 0.0), Vector3(width + 0.02, 0.10, 0.84), "gunlight"],
		[Vector3(0.0, 0.36, 0.34), Vector3(width - 0.3, 0.46, 0.04), "dark"],
		[Vector3(0.0, 0.76, 0.35), Vector3(width - 0.4, 0.075, 0.04), "orange"],
		[Vector3(width * 0.5 - 0.5, 1.12, -0.08), Vector3(0.52, 0.30, 0.34), "metal"],
		[Vector3(width * 0.5 - 0.5, 1.14, 0.10), Vector3(0.40, 0.18, 0.02), "ink"],
	]

static func _rack(width: float) -> Array:
	var parts: Array = [[Vector3(0.0, 1.0, -0.22), Vector3(width, 2.0, 0.08), "dark"]]
	for side in [-1.0, 1.0]:
		parts.append([Vector3(side * (width * 0.5 - 0.05), 1.0, 0.0), Vector3(0.10, 2.0, 0.52), "gun"])
	var goods: Array[String] = ["metal", "gunlight", "gun", "polymer"]
	var count: int = roundi(width / 0.5)
	for level in 3:
		var y: float = 0.22 + level * 0.66
		parts.append([Vector3(0.0, y, 0.0), Vector3(width - 0.1, 0.06, 0.52), "gunlight"])
		for i in count:
			var pick: int = (i * 7 + level * 5) % 11
			if pick == 3:
				continue
			var size := Vector3(0.24 + 0.02 * (pick % 5), 0.20 + 0.04 * (pick % 6), 0.30)
			var x: float = ((i + 0.5) / count - 0.5) * (width - 0.3)
			parts.append([Vector3(x, y + 0.03 + size.y * 0.5, 0.04), size, goods[pick % goods.size()]])
	parts.append([Vector3(0.0, 1.97, 0.24), Vector3(width - 0.3, 0.075, 0.05), "orange"])
	return parts

static func _pad() -> Array:
	return [
		[Vector3(0.0, INLAY_Y, 0.0), Vector3(1.9, INLAY, 1.9), "gunlight"],
		[Vector3(0.0, INLAY_Y + 0.003, 0.0), Vector3(1.5, INLAY, 1.5), "dark"],
		[Vector3(0.0, 0.01, 0.86), Vector3(1.4, 0.03, 0.09), "orange"],
	]

static func _pylon() -> Array:
	var parts: Array = [
		[Vector3(0.0, 0.16, 0.0), Vector3(1.0, 0.32, 1.0), "gunlight"],
		[Vector3(0.0, 1.25, 0.0), Vector3(0.58, 2.0, 0.58), "gun"],
		[Vector3(0.0, 2.32, 0.0), Vector3(0.80, 0.18, 0.80), "gunlight"],
	]
	for i in 4:
		var yaw: float = 90.0 * i
		parts.append([Vector3(0.0, 1.28, 0.0) + Basis(Vector3.UP, deg_to_rad(yaw)) * Vector3(0.0, 0.0, 0.29), Vector3(0.11, 1.5, 0.05), "orange", yaw])
	return parts

static func _locker() -> Array:
	var parts: Array = [
		[Vector3(0.0, 1.0, 0.0), Vector3(2.8, 2.0, 0.6), "gun"],
		[Vector3(0.0, 2.04, 0.0), Vector3(2.9, 0.12, 0.72), "gunlight"],
	]
	for i in [-1, 0, 1]:
		parts.append([Vector3(i * 0.9, 0.98, 0.30), Vector3(0.76, 1.64, 0.05), "dark"])
		parts.append([Vector3(i * 0.9 - 0.2, 0.98, 0.33), Vector3(0.09, 1.3, 0.03), "orange"])
		parts.append([Vector3(i * 0.9 + 0.2, 0.98, 0.34), Vector3(0.07, 0.34, 0.05), "metal"])
	return parts

static func _pillar() -> Array:
	var parts: Array = []
	for yaw in [0.0, 45.0, 90.0, 135.0]:
		for ring in [[0.18, 1.80, 0.36, "gunlight"], [1.30, 1.30, 2.0, "gun"], [2.38, 1.60, 0.24, "gunlight"]]:
			parts.append([Vector3(0.0, ring[0], 0.0), Vector3(ring[1], ring[2], ring[1] * EnvPanels.OCTAGON_SIDE), ring[3], yaw])
	for i in 4:
		var yaw: float = 90.0 * i
		parts.append([Vector3(0.0, 1.30, 0.0) + Basis(Vector3.UP, deg_to_rad(yaw)) * Vector3(0.0, 0.0, 0.66), Vector3(0.13, 1.5, 0.05), "orange", yaw])
	return parts

static func _reactor() -> Array:
	var parts: Array = [
		[Vector3(0.0, 1.05, -0.05), Vector3(4.6, 2.1, 1.0), "polymer"],
		[Vector3(0.0, 2.18, 0.0), Vector3(4.8, 0.16, 1.12), "gunlight"],
		[Vector3(0.0, 0.12, 0.10), Vector3(6.4, 0.24, 1.2), "gun"],
	]
	for side in [-1.0, 1.0]:
		parts.append([Vector3(side * 2.75, 1.35, 0.0), Vector3(0.9, 2.7, 1.1), "gun"])
		parts.append([Vector3(side * 2.75, 1.35, 0.56), Vector3(0.14, 1.9, 0.05), "orange"])
		parts.append([Vector3(side * 2.75, 2.76, 0.0), Vector3(1.0, 0.14, 1.2), "gunlight"])
		parts.append([Vector3(side * 1.45, 1.10, 0.46), Vector3(1.1, 1.5, 0.05), "dark"])
		for row in 4:
			parts.append([Vector3(side * 1.45, 0.62 + row * 0.32, 0.50), Vector3(0.84, 0.10, 0.05), "metal"])
	parts.append([Vector3(0.0, 1.10, 0.47), Vector3(1.3, 1.6, 0.07), "gunlight"])
	parts.append([Vector3(0.0, 1.10, 0.52), Vector3(1.0, 1.3, 0.05), "ink"])
	parts.append([Vector3(0.0, 1.10, 0.55), Vector3(0.16, 1.1, 0.05), "orange"])
	return parts

static func _sign(root: Node3D, text: String, at: Vector3) -> void:
	var label := Label3D.new()
	label.text = text
	label.font = SignFont
	label.font_size = 96
	label.pixel_size = 0.0062
	label.outline_size = 14
	label.outline_modulate = Color(0.03, 0.02, 0.03, 1.0)
	label.modulate = EnvLights.COLOURS["shop"][0]
	label.position = at + Vector3(0.0, 0.0, 0.10)
	label.rotation_degrees.x = -28.0
	root.add_child(label)

static func _lay(root: Node3D, parts: Array, at: Vector3, yaw: float) -> void:
	root.add_child(EnvPanels.single(EnvPanels.boxes(parts), Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), at)))

static func _stand(root: Node3D, parts: Array, at: Vector3, yaw: float, size: Vector3, solid: Array[Dictionary]) -> void:
	_lay(root, parts, at, yaw)
	EnvWalls.box(root, at + Vector3.UP * size.y * 0.5, size, deg_to_rad(yaw))
	solid.append({"at": at, "radius": maxf(size.x, size.z) * 0.5})

static func _post(root: Node3D, at: Vector3, radius: float, height: float) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var post := CylinderShape3D.new()
	post.radius = radius
	post.height = height
	shape.shape = post
	body.add_child(shape)
	body.position = at + Vector3.UP * height * 0.5
	root.add_child(body)
