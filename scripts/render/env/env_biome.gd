class_name EnvBiome
extends RefCounted
## Floor looks for Undercity, Clinic and Server vault. The Forge keeps the old panels.

const IDS: Array[String] = ["forge", "undercity", "clinic", "vault"]
const NAMES: Dictionary = {"forge": "THE FORGE", "undercity": "UNDERCITY", "clinic": "CLINIC", "vault": "SERVER VAULT"}
const Toon := preload("res://scripts/render/test_toon.gd")
const Culvert := preload("res://scripts/render/env/env_culvert.gd")
const MODELS: Dictionary = {
	"furnace": "forge-furnace", "press": "forge-press",
	"bed": "clinic-bed", "cabinet": "clinic-cabinet", "surgery": "clinic-surgery", "pod": "clinic-pod",
	"curtain": "clinic-curtain", "shelf": "clinic-shelf", "equip": "clinic-equip", "fridge": "clinic-fridge", "lockers": "clinic-lockers", "medcounter": "clinic-counter", "curtain-open": "clinic-curtain-open",
	"row": "vault-row", "cooler": "vault-cooler", "console": "vault-console", "pipe": "sewer-pipe", "pipe-bend": "sewer-pipe-bend", "pipe-riser": "sewer-pipe-riser", "pipe-manifold": "sewer-pipe-manifold", "pipe-pump": "sewer-pipe-pump",
	"bench": "forge-bench", "stock": "forge-stock", "lathe": "forge-lathe", "ladle": "forge-ladle", "control": "forge-control", "hatch": "sewer-hatch", "firebarrel": "sewer-firebarrel", "valve": "sewer-valve", "server": "vault-rack",
	"counter-28": "shop-counter-28", "counter-32": "shop-counter-32", "counter-50": "shop-counter-50",
	"rack-18": "shop-rack-18", "rack-22": "shop-rack-22", "rack-32": "shop-rack-32",
	"pylon": "item-pylon", "locker": "item-locker", "pillar": "boss-pillar", "reactor": "boss-reactor",
}

const TONES: Dictionary = {
	"undercity": {
		"polymer": ["1a1612", "2a241c", "3a3228", "4c4234"],
		"gun": ["161310", "26211b", "383028", "4a4034"],
		"gunlight": ["242018", "383228", "4e4638", "665c4a"],
		"metal": ["1c1814", "2e2820", "423a2e", "564c3c"],
		"dark": ["0c0a08", "14110e", "1c1814", "26211c"],
		"ink": ["050403", "050403", "050403", "050403"],
		"black": ["040403", "070605", "0a0908", "0d0c0a"],
		"orange": ["c4a15a", "c4a15a", "c4a15a", "c4a15a"],
		"water": ["07140e", "0c2218", "123024", "1a4030"],
	},
	"clinic": {
		"polymer": ["2a3030", "3c4444", "525c5c", "6a7474"],
		"gun": ["243032", "364648", "4a5c5e", "627678"],
		"gunlight": ["3a4848", "516262", "6a7c7c", "869696"],
		"metal": ["2c3838", "405050", "566868", "6e8080"],
		"dark": ["141a1a", "1c2424", "263030", "323c3c"],
		"ink": ["070909", "070909", "070909", "070909"],
		"black": ["060808", "0a0c0c", "0e1212", "121616"],
		"orange": ["35d6ff", "35d6ff", "35d6ff", "35d6ff"],
	},
	"vault": {
		"polymer": ["0a0c10", "12161c", "1c222c", "283040"],
		"gun": ["0c1016", "161c26", "222a38", "303a4c"],
		"gunlight": ["161c26", "242c3a", "343e50", "465268"],
		"metal": ["10141c", "1a2230", "283244", "38445a"],
		"dark": ["06080c", "0a0e14", "10141c", "161c26"],
		"ink": ["020304", "020304", "020304", "020304"],
		"black": ["020304", "040608", "06080c", "080a10"],
		"orange": ["35d6ff", "35d6ff", "35d6ff", "35d6ff"],
	},
}

## Solid Clinic and Server vault furniture, sized in model units.
const FITTINGS: Dictionary = {
	"bed": Vector3(2.0, 0.9, 0.95), "cabinet": Vector3(1.15, 1.85, 0.6), "surgery": Vector3(1.9, 0.9, 0.8), "pod": Vector3(1.2, 2.0, 1.2),
	"curtain": Vector3(2.5, 1.8, 0.2), "shelf": Vector3(1.75, 1.9, 0.65), "equip": Vector3(1.65, 1.75, 0.7), "fridge": Vector3(1.2, 1.95, 0.7), "lockers": Vector3(1.5, 1.9, 0.55), "medcounter": Vector3(1.65, 1.45, 0.7), "curtain-open": Vector3(2.5, 1.8, 0.2),
	"server": Vector3(0.8, 2.0, 0.8), "row": Vector3(2.45, 2.0, 0.8), "cooler": Vector3(1.5, 1.5, 0.9), "console": Vector3(1.8, 1.0, 0.8),
	"pipe-bend": Vector3(1.8, 1.0, 1.8), "pipe-riser": Vector3(1.5, 1.8, 1.0), "pipe-manifold": Vector3(2.4, 1.1, 1.1), "pipe-pump": Vector3(2.7, 1.2, 1.0),
	"bench": Vector3(1.9, 1.0, 0.8), "stock": Vector3(2.0, 2.0, 0.75),
	"lathe": Vector3(2.2, 1.3, 0.8), "ladle": Vector3(1.7, 1.6, 1.3), "control": Vector3(1.5, 2.0, 0.7),
	"pipe": Vector3(2.5, 1.0, 0.7), "hatch": Vector3(1.6, 0.6, 1.6), "valve": Vector3(0.9, 1.5, 0.8),
	"firebarrel": Vector3(1.1, 1.2, 1.1),
}
const Props := preload("res://scripts/render/test_prop_models.gd")
const PropLava := preload("res://scripts/render/env/env_prop_lava.gd")
const Layout := preload("res://scripts/render/env/env_layout.gd")

## Where fire extinguishers may go in the current room: {kind, at, turn}.
static var mounts: Array[Dictionary] = []
## Furniture standing in the current room, as {kind, at, turn, size}.
static var fittings: Array[Dictionary] = []

static var _floors: Dictionary = {}
static var _walls: Dictionary = {}

static func title(id: String) -> String:
	return Props.Later.FLOORS[id].NAME if Props.Later.FLOORS.has(id) else NAMES.get(id, "THE FORGE")

static func tones(id: String) -> Dictionary:
	return TONES.get(id, {})

static func floor_mesh(biome: String, id: String, lit: bool) -> ArrayMesh:
	var key := "%s-%s-%s" % [biome, id, lit]
	if not _floors.has(key):
		_floors[key] = _floor(biome, id, lit)
	return _floors[key]

static func wall_mesh(biome: String, id: String, lit: bool) -> ArrayMesh:
	var key := "%s-%s-%s" % [biome, id, lit]
	if not _walls.has(key):
		_walls[key] = _wall(biome, id, lit)
	return _walls[key]

static func _floor(biome: String, id: String, lit: bool) -> ArrayMesh:
	if id == "lake":
		return Culvert.water()
	if id == "bridge":
		var deck := Culvert.bridge()
		var st := SurfaceTool.new()
		# Banks under both ends of the deck. The channel's water runs beneath.
		var under: Array[int] = [0, 2]
		st.create_from(Culvert.curb(under, false), 0)
		st.append_from(deck, 0, Transform3D.IDENTITY)
		return st.commit()
	if id.begins_with("rim-"):
		return _rim(id)
	var span := Vector2(2.0, 2.0)
	if id.begins_with("4x4"):
		span = Vector2(4.0, 4.0)
	elif id.begins_with("2x4"):
		span = Vector2(2.0, 4.0)
	if biome == "undercity":
		return Culvert.slab(span)
	var parts: Array = [[Vector3(0.0, 0.046, 0.0), Vector3(span.x, 0.092, span.y), "dark"]]
	var cols: int = int(span.x / 2.0)
	var rows: int = int(span.y / 2.0)
	for x in cols:
		for z in rows:
			var at := Vector3((float(x) - float(cols - 1) * 0.5) * 2.0, 0.0, (float(z) - float(rows - 1) * 0.5) * 2.0)
			_tile(parts, biome, id, lit and x == 0 and z == 0, at)
	return EnvPanels.boxes(parts)

## One 2 m cell of the biome floor. `at` is the cell centre.
static func _tile(parts: Array, biome: String, id: String, lit: bool, at: Vector3) -> void:
	match biome:
		"clinic":
			parts.append([at + Vector3(0.0, 0.1, 0.0), Vector3(1.9, 0.028, 1.9), "gunlight"])
			if id in ["c", "4x4-b"]:
				parts.append([at + Vector3(0.0, 0.12, 0.0), Vector3(0.7, 0.02, 0.08), "metal"])
				parts.append([at + Vector3(0.0, 0.12, 0.0), Vector3(0.08, 0.02, 0.7), "metal"])
			elif lit or id == "b":
				parts.append([at + Vector3(0.0, 0.12, 0.72), Vector3(1.3, 0.02, 0.07), "orange" if lit else "metal"])
		"vault":
			parts.append([at + Vector3(0.0, 0.1, 0.0), Vector3(1.78, 0.03, 1.78), "gun"])
			parts.append([at + Vector3(0.0, 0.118, 0.0), Vector3(1.5, 0.016, 1.5), "polymer"])
			if id in ["e", "4x4-b"]:
				parts.append([at + Vector3(-0.4, 0.13, 0.0), Vector3(0.08, 0.016, 1.3), "metal"])
				parts.append([at + Vector3(0.4, 0.13, 0.0), Vector3(0.08, 0.016, 1.3), "metal"])
			elif lit or id == "b" or id == "4x4-a":
				parts.append([at + Vector3(0.0, 0.13, 0.0), Vector3(0.08, 0.016, 1.2), "orange" if lit else "gunlight"])

## Floor beside water. The id names which local sides drop: rim-1 is +Z, rim-c is a corner.
static func _rim(id: String) -> ArrayMesh:
	var sides: Array[int] = []
	match id:
		"rim-1":
			sides = [0]
		"rim-c":
			sides = [0, 1]
		"rim-2":
			sides = [0, 2]
		"rim-3":
			sides = [0, 1, 2]
		_:
			sides = [0, 1, 2, 3]
	return Culvert.curb(sides)

static func _wall(biome: String, id: String, lit: bool) -> ArrayMesh:
	if id == "culvert":
		return Culvert.wall()
	if biome == "undercity":
		return _stone_wall(id, lit)
	var parts: Array = [
		[Vector3(0.0, 1.2, 0.0), Vector3(2.0, 2.4, 0.16), "gun"],
		[Vector3(0.0, 2.32, 0.02), Vector3(2.0, 0.16, 0.22), "gunlight"],
		[Vector3(0.0, 0.1, 0.02), Vector3(2.0, 0.2, 0.22), "dark"],
	]
	for side in [-1.0, 1.0]:
		parts.append([Vector3(side * 0.9, 1.2, 0.07), Vector3(0.14, 2.16, 0.1), "metal"])
		parts.append([Vector3(side * 0.9, 2.08, 0.13), Vector3(0.08, 0.08, 0.04), "gunlight"])
		parts.append([Vector3(side * 0.9, 0.36, 0.13), Vector3(0.08, 0.08, 0.04), "gunlight"])
	parts.append([Vector3(0.0, 2.16, 0.1), Vector3(1.62, 0.08, 0.06), "gunlight"])
	parts.append([Vector3(0.0, 0.3, 0.1), Vector3(1.62, 0.08, 0.06), "dark"])
	if biome == "clinic":
		_clinic_face(parts, id, lit)
	elif biome == "vault":
		_vault_face(parts, id, lit)
	return EnvPanels.boxes(parts)

## Clinic wall faces. `a` and `c` carry the long lamp.
static func _clinic_face(parts: Array, id: String, lit: bool) -> void:
	var lamp := "orange" if lit else "dark"
	match id:
		"a":
			parts.append([Vector3(0.0, 2.02, 0.11), Vector3(1.46, 0.16, 0.06), "dark"])
			parts.append([Vector3(0.0, 2.02, 0.14), Vector3(1.28, 0.07, 0.04), lamp])
			parts.append([Vector3(-0.28, 1.42, 0.11), Vector3(0.92, 0.78, 0.06), "metal"])
			parts.append([Vector3(-0.28, 1.42, 0.14), Vector3(0.74, 0.58, 0.04), "polymer"])
			parts.append([Vector3(-0.28, 1.52, 0.16), Vector3(0.52, 0.06, 0.03), lamp])
			parts.append([Vector3(-0.28, 1.36, 0.16), Vector3(0.4, 0.04, 0.03), "gunlight"])
			parts.append([Vector3(-0.28, 1.24, 0.16), Vector3(0.46, 0.04, 0.03), "metal"])
			parts.append([Vector3(0.52, 1.46, 0.11), Vector3(0.28, 0.86, 0.06), "dark"])
			for i in 4:
				parts.append([Vector3(0.52, 1.74 - i * 0.18, 0.14), Vector3(0.12, 0.08, 0.04), lamp if i == 0 else "gunlight"])
			parts.append([Vector3(0.0, 0.86, 0.11), Vector3(1.5, 0.08, 0.05), "metal"])
			parts.append([Vector3(-0.42, 0.62, 0.11), Vector3(0.7, 0.28, 0.05), "dark"])
			for i in 4:
				parts.append([Vector3(-0.42, 0.72 - i * 0.06, 0.14), Vector3(0.58, 0.025, 0.03), "gunlight"])
			parts.append([Vector3(0.46, 0.62, 0.11), Vector3(0.46, 0.28, 0.05), "polymer"])
			parts.append([Vector3(0.46, 0.62, 0.14), Vector3(0.16, 0.08, 0.03), "metal"])
		"b":
			parts.append([Vector3(-0.08, 1.28, 0.11), Vector3(1.18, 1.42, 0.06), "metal"])
			parts.append([Vector3(-0.08, 1.28, 0.14), Vector3(1.02, 1.26, 0.04), "polymer"])
			parts.append([Vector3(-0.08, 1.72, 0.16), Vector3(0.7, 0.08, 0.03), "gunlight"])
			parts.append([Vector3(0.34, 1.28, 0.17), Vector3(0.08, 0.28, 0.04), "metal"])
			for hinge_y in [1.78, 0.82]:
				parts.append([Vector3(-0.52, hinge_y, 0.16), Vector3(0.1, 0.12, 0.04), "gunlight"])
			parts.append([Vector3(0.62, 1.3, 0.11), Vector3(0.16, 1.5, 0.06), "dark"])
			parts.append([Vector3(0.62, 1.7, 0.14), Vector3(0.08, 0.7, 0.04), "metal"])
			parts.append([Vector3(0.62, 0.7, 0.14), Vector3(0.1, 0.1, 0.04), "orange" if lit else "gunlight"])
			parts.append([Vector3(-0.08, 0.52, 0.11), Vector3(1.18, 0.22, 0.05), "dark"])
			for i in 3:
				parts.append([Vector3(-0.08, 0.58 - i * 0.06, 0.14), Vector3(1.0, 0.025, 0.03), "gunlight"])
		"c":
			parts.append([Vector3(0.0, 2.02, 0.11), Vector3(1.46, 0.16, 0.06), "dark"])
			parts.append([Vector3(0.0, 2.02, 0.14), Vector3(1.28, 0.07, 0.04), lamp])
			parts.append([Vector3(0.0, 1.78, 0.11), Vector3(1.46, 0.1, 0.06), "metal"])
			for i in 3:
				var x: float = -0.46 + i * 0.46
				parts.append([Vector3(x, 1.28, 0.12), Vector3(0.28, 0.9, 0.08), "polymer"])
				parts.append([Vector3(x, 1.62, 0.16), Vector3(0.18, 0.1, 0.04), "metal"])
				parts.append([Vector3(x, 1.28, 0.16), Vector3(0.16, 0.06, 0.03), lamp if i == 1 else "gunlight"])
				parts.append([Vector3(x, 0.92, 0.16), Vector3(0.12, 0.12, 0.04), "dark"])
			parts.append([Vector3(0.0, 0.74, 0.11), Vector3(1.5, 0.08, 0.05), "metal"])
			parts.append([Vector3(-0.4, 0.54, 0.11), Vector3(0.62, 0.22, 0.05), "dark"])
			parts.append([Vector3(0.42, 0.54, 0.11), Vector3(0.5, 0.22, 0.05), "polymer"])
			parts.append([Vector3(0.42, 0.54, 0.14), Vector3(0.22, 0.08, 0.03), "metal"])
		_:
			parts.append([Vector3(-0.36, 1.3, 0.11), Vector3(0.7, 1.46, 0.06), "metal"])
			parts.append([Vector3(0.36, 1.3, 0.11), Vector3(0.7, 1.46, 0.06), "metal"])
			parts.append([Vector3(-0.36, 1.3, 0.14), Vector3(0.56, 1.3, 0.04), "polymer"])
			parts.append([Vector3(0.36, 1.3, 0.14), Vector3(0.56, 1.3, 0.04), "polymer"])
			parts.append([Vector3(-0.12, 1.3, 0.17), Vector3(0.07, 0.26, 0.04), "gunlight"])
			parts.append([Vector3(0.12, 1.3, 0.17), Vector3(0.07, 0.26, 0.04), "gunlight"])
			parts.append([Vector3(0.0, 1.86, 0.16), Vector3(0.28, 0.08, 0.03), "metal"])
			parts.append([Vector3(0.0, 1.86, 0.18), Vector3(0.08, 0.22, 0.03), "metal"])
			parts.append([Vector3(-0.36, 0.52, 0.11), Vector3(0.7, 0.22, 0.05), "dark"])
			parts.append([Vector3(0.36, 0.52, 0.11), Vector3(0.7, 0.22, 0.05), "dark"])
			for i in 3:
				parts.append([Vector3(-0.36, 0.58 - i * 0.06, 0.14), Vector3(0.54, 0.025, 0.03), "gunlight"])
				parts.append([Vector3(0.36, 0.58 - i * 0.06, 0.14), Vector3(0.54, 0.025, 0.03), "gunlight"])

## Vault wall faces. `a` and `c` carry the status column.
static func _vault_face(parts: Array, id: String, lit: bool) -> void:
	var lamp := "orange" if lit else "gunlight"
	match id:
		"a":
			parts.append([Vector3(-0.12, 1.28, 0.11), Vector3(1.28, 1.56, 0.06), "dark"])
			for row in 4:
				var y: float = 1.86 - row * 0.36
				parts.append([Vector3(-0.12, y, 0.14), Vector3(1.12, 0.28, 0.04), "polymer"])
				for slot in 4:
					parts.append([Vector3(-0.48 + slot * 0.24, y, 0.16), Vector3(0.16, 0.04, 0.03), "metal"])
				parts.append([Vector3(0.4, y, 0.16), Vector3(0.08, 0.08, 0.03), lamp if row == 0 else "gunlight"])
			parts.append([Vector3(0.64, 1.28, 0.12), Vector3(0.16, 1.56, 0.06), "dark"])
			for i in 6:
				parts.append([Vector3(0.64, 1.88 - i * 0.24, 0.15), Vector3(0.08, 0.1, 0.03), lamp if i < 2 else "metal"])
			parts.append([Vector3(-0.12, 0.46, 0.11), Vector3(1.28, 0.16, 0.05), "metal"])
		"b":
			parts.append([Vector3(0.0, 1.32, 0.11), Vector3(1.5, 1.5, 0.06), "metal"])
			parts.append([Vector3(0.0, 1.32, 0.14), Vector3(1.32, 1.32, 0.04), "polymer"])
			for row in 3:
				parts.append([Vector3(-0.28, 1.72 - row * 0.28, 0.16), Vector3(0.62, 0.16, 0.03), "dark"])
				parts.append([Vector3(0.28, 1.72 - row * 0.28, 0.16), Vector3(0.28, 0.1, 0.03), "orange" if lit and row == 0 else "gunlight"])
			parts.append([Vector3(0.0, 0.86, 0.16), Vector3(1.1, 0.08, 0.03), "metal"])
			parts.append([Vector3(0.42, 1.32, 0.17), Vector3(0.08, 0.24, 0.04), "gunlight"])
			parts.append([Vector3(-0.62, 1.32, 0.12), Vector3(0.14, 1.5, 0.06), "dark"])
			parts.append([Vector3(-0.62, 1.7, 0.15), Vector3(0.08, 0.7, 0.04), "metal"])
			parts.append([Vector3(0.0, 0.5, 0.11), Vector3(1.5, 0.16, 0.05), "dark"])
			for i in 5:
				parts.append([Vector3(-0.48 + i * 0.24, 0.5, 0.14), Vector3(0.1, 0.08, 0.03), "metal"])
		"c":
			parts.append([Vector3(-0.16, 1.4, 0.11), Vector3(1.2, 1.28, 0.06), "dark"])
			parts.append([Vector3(-0.16, 1.4, 0.14), Vector3(0.92, 0.92, 0.04), "metal"])
			parts.append([Vector3(-0.16, 1.4, 0.16), Vector3(0.7, 0.08, 0.03), "gunlight"])
			parts.append([Vector3(-0.16, 1.4, 0.16), Vector3(0.08, 0.7, 0.03), "gunlight"])
			parts.append([Vector3(-0.16, 1.4, 0.18), Vector3(0.16, 0.16, 0.03), lamp])
			parts.append([Vector3(-0.16, 0.7, 0.11), Vector3(1.2, 0.36, 0.05), "metal"])
			for i in 6:
				parts.append([Vector3(-0.16, 0.56 + i * 0.06, 0.14), Vector3(1.08, 0.025, 0.03), "gunlight"])
			parts.append([Vector3(0.62, 1.3, 0.12), Vector3(0.16, 1.56, 0.06), "dark"])
			for i in 5:
				parts.append([Vector3(0.62, 1.84 - i * 0.26, 0.15), Vector3(0.08, 0.12, 0.03), lamp if i == 0 else "metal"])
			parts.append([Vector3(-0.16, 2.0, 0.11), Vector3(1.2, 0.12, 0.05), "gunlight"])
		_:
			parts.append([Vector3(-0.5, 1.28, 0.11), Vector3(0.18, 1.56, 0.06), "dark"])
			parts.append([Vector3(0.5, 1.28, 0.11), Vector3(0.18, 1.56, 0.06), "dark"])
			parts.append([Vector3(-0.5, 1.28, 0.14), Vector3(0.08, 1.4, 0.04), "metal"])
			parts.append([Vector3(0.5, 1.28, 0.14), Vector3(0.08, 1.4, 0.04), "metal"])
			for i in 4:
				parts.append([Vector3(0.0, 1.86 - i * 0.34, 0.11), Vector3(1.16, 0.1, 0.05), "gunlight"])
				parts.append([Vector3(0.0, 1.86 - i * 0.34, 0.14), Vector3(0.9, 0.04, 0.03), "metal"])
			parts.append([Vector3(0.0, 1.2, 0.12), Vector3(0.7, 0.7, 0.06), "polymer"])
			parts.append([Vector3(0.0, 1.2, 0.15), Vector3(0.5, 0.5, 0.04), "dark"])
			parts.append([Vector3(0.0, 1.2, 0.17), Vector3(0.22, 0.08, 0.03), "orange" if lit else "gunlight"])
			parts.append([Vector3(0.0, 0.48, 0.11), Vector3(1.5, 0.16, 0.05), "metal"])
			for i in 4:
				parts.append([Vector3(-0.42 + i * 0.28, 0.48, 0.14), Vector3(0.12, 0.08, 0.03), "dark"])

static func _stone_wall(id: String, lit: bool) -> ArrayMesh:
	if id == "corner":
		return Culvert.corner()
	if not id.begins_with("door"):
		return Culvert.plain_wall()
	var doorway: ArrayMesh = Culvert.doorway(EnvPanels.DOOR_OPENING, EnvPanels.DOOR_HEIGHT, EnvPanels.VOID_DEPTH)
	if not lit:
		return doorway
	var st := SurfaceTool.new()
	st.create_from(doorway, 0)
	st.append_from(EnvPanels.boxes([[Vector3(0.0, 2.22, 0.1), Vector3(0.9, 0.06, 0.04), "orange"]]), 0, Transform3D.IDENTITY)
	return st.commit()

static func edge_mesh(id: String, depth: float) -> ArrayMesh:
	var key := "edge-" + id
	if not _walls.has(key):
		match id:
			"straight-4m":
				_walls[key] = Culvert.border(4.0, depth, 0.18)
			"corner":
				_walls[key] = Culvert.border(depth, depth, 0.18)
			"door":
				_walls[key] = Culvert.border(2.0, depth, 0.115)
			_:
				_walls[key] = Culvert.border(2.0, depth, 0.18)
	return _walls[key]

## Large unbreakable forge machines. Their places change with the room seed.
static func forge(root: Node3D, outline: PackedVector2Array, doors: Array, seed_value: int, solid: Array[Dictionary], lamps: Array[Dictionary]) -> void:
	if outline.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value + 404
	for at in EnvFloor.crushers:
		_place(root, "press", Vector3(at.x, 0.0, at.y), 0.0, _forge_size("press"), solid, "forge")
	preload("res://scripts/render/env/env_crushers.gd").drive(root)
	var spot: Dictionary = Layout.wall_spot(outline, doors, _forge_size("furnace"), rng)
	if not spot.is_empty():
		var hearth: Vector2 = spot.at
		var yaw: float = spot.yaw
		_place(root, "furnace", Vector3(hearth.x, 0.0, hearth.y), rad_to_deg(yaw), _forge_size("furnace"), solid, "forge")
		var glow: Vector2 = hearth + Vector2(sin(yaw), cos(yaw)) * 1.8
		lamps.append({"at": Vector3(glow.x, 1.4, glow.y), "kind": {"energy": 0.7, "reach": 3.6}})

static func _forge_size(kind: String) -> Vector3:
	match kind:
		"press":
			return Vector3(3.0, 2.6, 1.7)
		"furnace":
			return Vector3(2.7, 3.2, 2.2)
		"tank":
			return Vector3(2.4, 1.6, 1.6)
		"conveyor":
			return Vector3(3.2, 1.2, 1.3)
		"boiler":
			return Vector3(1.8, 2.6, 1.8)
		"anvil":
			return Vector3(2.0, 1.3, 1.2)
		"rack":
			return Vector3(2.4, 1.8, 1.1)
		_:
			return Vector3(1.8, 2.1, 1.8)

static func _forge_piece(kind: String) -> Array:
	match kind:
		"furnace":
			return _furnace()
		"press":
			return _press()
		"tank":
			return _tank()
		"conveyor":
			return _conveyor()
		"boiler":
			return _boiler()
		"anvil":
			return _anvil()
		"rack":
			return _ingot_rack()
		_:
			return _crucible()

static func _feet(parts: Array, span: Vector2) -> void:
	for x in [-span.x, span.x]:
		for z in [-span.y, span.y]:
			parts.append([Vector3(x, 0.12, z), Vector3(0.28, 0.24, 0.28), "dark"])

static func _furnace() -> Array:
	var parts: Array = []
	_feet(parts, Vector2(0.95, 0.7))
	parts.append_array([
		[Vector3(0.0, 1.15, 0.0), Vector3(2.3, 2.0, 1.7), "gun"],
		[Vector3(0.0, 2.28, 0.0), Vector3(2.5, 0.22, 1.9), "gunlight"],
		[Vector3(0.0, 0.28, 0.0), Vector3(2.5, 0.28, 1.9), "gunlight"],
		[Vector3(-0.7, 1.2, 0.88), Vector3(0.55, 1.3, 0.08), "dark"],
		[Vector3(0.7, 1.2, 0.88), Vector3(0.55, 1.3, 0.08), "dark"],
		[Vector3(0.0, 0.85, 0.9), Vector3(0.9, 0.7, 0.1), "dark"],
		[Vector3(0.0, 0.85, 0.96), Vector3(0.62, 0.42, 0.05), "orange"],
		[Vector3(0.0, 1.7, 0.9), Vector3(1.5, 0.08, 0.05), "orange"],
		[Vector3(0.85, 2.7, -0.2), Vector3(0.32, 0.7, 0.32), "metal"],
		[Vector3(0.85, 3.1, -0.2), Vector3(0.42, 0.12, 0.42), "gunlight"],
		[Vector3(-0.9, 1.5, 0.2), Vector3(0.12, 1.1, 0.12), "metal"],
		[Vector3(-1.15, 1.9, 0.2), Vector3(0.4, 0.12, 0.12), "metal"],
	])
	for i in 4:
		parts.append([Vector3(-0.75 + i * 0.5, 2.05, 0.88), Vector3(0.16, 0.16, 0.05), "orange"])
	return parts

static func _press() -> Array:
	var parts: Array = []
	_feet(parts, Vector2(1.2, 0.65))
	parts.append_array([
		[Vector3(0.0, 0.32, 0.0), Vector3(2.9, 0.4, 1.6), "gunlight"],
		[Vector3(-1.15, 1.4, 0.0), Vector3(0.32, 2.1, 0.32), "gun"],
		[Vector3(1.15, 1.4, 0.0), Vector3(0.32, 2.1, 0.32), "gun"],
		[Vector3(0.0, 2.5, 0.0), Vector3(2.8, 0.32, 1.4), "gun"],
		[Vector3(0.0, 2.72, 0.0), Vector3(2.2, 0.12, 1.1), "gunlight"],
		[Vector3(0.0, 1.7, 0.0), Vector3(0.7, 1.2, 0.7), "metal"],
		[Vector3(0.0, 1.05, 0.0), Vector3(1.1, 0.16, 0.9), "dark"],
		[Vector3(0.0, 2.2, 0.72), Vector3(1.3, 0.08, 0.05), "orange"],
		[Vector3(-1.15, 1.4, 0.2), Vector3(0.08, 1.4, 0.05), "orange"],
		[Vector3(1.15, 1.4, 0.2), Vector3(0.08, 1.4, 0.05), "orange"],
		[Vector3(0.9, 0.7, 0.7), Vector3(0.4, 0.3, 0.3), "dark"],
	])
	return parts

static func _tank() -> Array:
	var parts: Array = []
	_feet(parts, Vector2(0.9, 0.55))
	parts.append_array([
		[Vector3(0.0, 0.75, 0.0), Vector3(2.3, 1.2, 1.45), "metal"],
		[Vector3(0.0, 1.42, 0.0), Vector3(2.45, 0.14, 1.6), "gunlight"],
		[Vector3(0.0, 0.28, 0.0), Vector3(2.45, 0.16, 1.6), "gun"],
		[Vector3(0.0, 0.9, 0.74), Vector3(1.5, 0.1, 0.05), "orange"],
		[Vector3(0.75, 1.7, 0.0), Vector3(0.2, 0.45, 0.2), "gun"],
		[Vector3(0.75, 1.98, 0.0), Vector3(0.32, 0.1, 0.32), "gunlight"],
		[Vector3(-0.8, 1.15, 0.74), Vector3(0.12, 0.5, 0.05), "dark"],
	])
	for i in 3:
		parts.append([Vector3(-0.7 + i * 0.7, 0.75, 0.74), Vector3(0.08, 0.9, 0.04), "dark"])
	return parts

static func _crucible() -> Array:
	var parts: Array = []
	_feet(parts, Vector2(0.6, 0.6))
	parts.append_array([
		[Vector3(0.0, 0.3, 0.0), Vector3(1.7, 0.36, 1.7), "gunlight"],
		[Vector3(0.0, 1.05, 0.0), Vector3(1.25, 1.15, 1.25), "gun"],
		[Vector3(0.0, 1.7, 0.0), Vector3(1.5, 0.18, 1.5), "metal"],
		[Vector3(0.0, 1.82, 0.0), Vector3(1.05, 0.08, 1.05), "orange"],
		[Vector3(0.85, 1.15, 0.0), Vector3(0.16, 0.7, 0.16), "metal"],
		[Vector3(1.05, 1.45, 0.0), Vector3(0.4, 0.12, 0.12), "metal"],
		[Vector3(0.0, 1.15, 0.64), Vector3(0.45, 0.08, 0.05), "orange"],
	])
	return parts

static func _boiler() -> Array:
	var parts: Array = []
	_feet(parts, Vector2(0.55, 0.55))
	parts.append_array([
		[Vector3(0.0, 0.35, 0.0), Vector3(1.6, 0.4, 1.6), "gunlight"],
		[Vector3(0.0, 1.35, 0.0), Vector3(1.35, 1.6, 1.35), "gun"],
		[Vector3(0.0, 2.25, 0.0), Vector3(1.5, 0.2, 1.5), "metal"],
		[Vector3(0.0, 2.55, 0.0), Vector3(0.35, 0.45, 0.35), "metal"],
		[Vector3(0.7, 1.5, 0.0), Vector3(0.14, 1.1, 0.14), "dark"],
		[Vector3(0.0, 1.2, 0.7), Vector3(0.4, 0.4, 0.06), "orange"],
		[Vector3(0.0, 1.7, 0.7), Vector3(0.9, 0.08, 0.05), "orange"],
	])
	for i in 3:
		parts.append([Vector3(0.0, 0.8 + i * 0.4, 0.7), Vector3(1.1, 0.06, 0.04), "dark"])
	return parts

static func _conveyor() -> Array:
	var parts: Array = [
		[Vector3(0.0, 0.55, 0.0), Vector3(3.1, 0.16, 1.05), "gun"],
		[Vector3(0.0, 0.7, 0.0), Vector3(2.9, 0.08, 0.8), "dark"],
		[Vector3(-1.35, 0.4, 0.0), Vector3(0.22, 0.7, 1.15), "gunlight"],
		[Vector3(1.35, 0.4, 0.0), Vector3(0.22, 0.7, 1.15), "gunlight"],
		[Vector3(0.0, 0.78, 0.48), Vector3(2.6, 0.06, 0.05), "orange"],
	]
	for i in 5:
		parts.append([Vector3(-1.0 + i * 0.5, 0.78, 0.0), Vector3(0.18, 0.1, 0.55), "metal"])
	_feet(parts, Vector2(1.3, 0.4))
	return parts

static func _anvil() -> Array:
	var parts: Array = []
	_feet(parts, Vector2(0.7, 0.4))
	parts.append_array([
		[Vector3(0.0, 0.35, 0.0), Vector3(1.9, 0.4, 1.05), "gunlight"],
		[Vector3(0.0, 0.7, 0.0), Vector3(1.3, 0.3, 0.7), "gun"],
		[Vector3(0.15, 1.0, 0.0), Vector3(1.7, 0.28, 0.55), "metal"],
		[Vector3(0.95, 0.95, 0.0), Vector3(0.45, 0.16, 0.28), "metal"],
		[Vector3(0.0, 1.16, 0.0), Vector3(0.7, 0.05, 0.12), "orange"],
		[Vector3(-0.7, 0.85, 0.4), Vector3(0.2, 0.5, 0.2), "dark"],
	])
	return parts

static func _ingot_rack() -> Array:
	var parts: Array = [
		[Vector3(-1.0, 0.85, 0.0), Vector3(0.12, 1.7, 0.9), "gun"],
		[Vector3(1.0, 0.85, 0.0), Vector3(0.12, 1.7, 0.9), "gun"],
		[Vector3(0.0, 0.45, 0.0), Vector3(2.1, 0.08, 0.85), "gunlight"],
		[Vector3(0.0, 1.05, 0.0), Vector3(2.1, 0.08, 0.85), "gunlight"],
		[Vector3(0.0, 1.6, 0.0), Vector3(2.1, 0.08, 0.85), "gunlight"],
	]
	for row in 3:
		for i in 3:
			parts.append([Vector3(-0.6 + i * 0.55, 0.58 + row * 0.58, 0.0), Vector3(0.4, 0.16, 0.55), "metal"])
	parts.append([Vector3(0.0, 1.72, 0.4), Vector3(1.2, 0.06, 0.05), "orange"])
	return parts

## Solid dressing for a fight room. Keeps the middle and the doors clear.
static func dress(root: Node3D, biome: String, outline: PackedVector2Array, doors: Array, solid: Array[Dictionary], seed_value: int = 1) -> void:
	if biome == "forge":
		return
	if Layout.has(biome):
		Layout.build(root, biome, outline, doors, solid, seed_value)

static func special(root: Node3D, biome: String, theme: String, free: Array[Vector2i], solid: Array[Dictionary]) -> void:
	if biome == "forge":
		return
	for side in free:
		var at := Vector3(side.x * 7.2, 0.0, side.y * 6.4)
		var yaw: float = rad_to_deg(atan2(-float(side.x), -float(side.y)))
		match biome:
			"undercity":
				_place(root, "pipe", at, yaw, Vector3(2.2, 1.0, 0.5), solid, biome)
			"clinic":
				_place(root, "bed" if theme != "shop" else "cabinet", at, yaw, Vector3(1.8, 0.8, 0.9), solid, biome)

static func _pipe() -> Array:
	return [
		[Vector3(0.0, 0.45, 0.0), Vector3(2.2, 0.28, 0.28), "metal"],
		[Vector3(0.0, 0.85, 0.0), Vector3(2.2, 0.22, 0.22), "gunlight"],
		[Vector3(-0.9, 0.45, 0.0), Vector3(0.16, 0.9, 0.16), "dark"],
		[Vector3(0.9, 0.45, 0.0), Vector3(0.16, 0.9, 0.16), "dark"],
	]

static func _hatch() -> Array:
	return [
		[Vector3(0.0, 0.08, 0.0), Vector3(1.3, 0.16, 1.3), "gunlight"],
		[Vector3(0.0, 0.18, 0.0), Vector3(1.0, 0.08, 1.0), "dark"],
		[Vector3(0.0, 0.24, 0.0), Vector3(0.18, 0.06, 0.18), "orange"],
	]

static func _bed() -> Array:
	return [
		[Vector3(0.0, 0.42, 0.0), Vector3(1.8, 0.16, 0.8), "metal"],
		[Vector3(0.0, 0.58, 0.0), Vector3(1.7, 0.12, 0.7), "gunlight"],
		[Vector3(-0.7, 0.22, 0.28), Vector3(0.1, 0.44, 0.1), "dark"],
		[Vector3(0.7, 0.22, 0.28), Vector3(0.1, 0.44, 0.1), "dark"],
		[Vector3(-0.7, 0.22, -0.28), Vector3(0.1, 0.44, 0.1), "dark"],
		[Vector3(0.7, 0.22, -0.28), Vector3(0.1, 0.44, 0.1), "dark"],
		[Vector3(0.55, 0.7, 0.0), Vector3(0.4, 0.1, 0.5), "polymer"],
	]

static func _cabinet() -> Array:
	return [
		[Vector3(0.0, 0.7, 0.0), Vector3(0.9, 1.4, 0.5), "gun"],
		[Vector3(0.0, 1.42, 0.0), Vector3(0.96, 0.08, 0.54), "gunlight"],
		[Vector3(0.0, 0.85, 0.26), Vector3(0.7, 0.7, 0.04), "dark"],
		[Vector3(0.22, 0.85, 0.29), Vector3(0.06, 0.28, 0.03), "orange"],
	]

static func _rack() -> Array:
	var parts: Array = [
		[Vector3(0.0, 1.1, 0.0), Vector3(1.1, 2.2, 0.6), "gun"],
		[Vector3(0.0, 2.22, 0.0), Vector3(1.16, 0.08, 0.64), "gunlight"],
	]
	for row in 6:
		parts.append([Vector3(0.0, 0.35 + row * 0.3, 0.31), Vector3(0.9, 0.08, 0.03), "dark"])
		parts.append([Vector3(0.38, 0.35 + row * 0.3, 0.33), Vector3(0.06, 0.06, 0.03), "orange"])
	return parts

static var _outlined: Dictionary = {}

## Same paints and ink as the room panels, so a prop matches the floor it stands on.
static func _panel_paint(root: Node3D) -> void:
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.mesh == null:
			continue
		var source: Mesh = mesh.mesh
		if EnvPanels.biome == "undercity" and root.find_child("flame", true, false) == null:
			source = mesh.mesh.duplicate()
			for surface in source.get_surface_count():
				var paint := source.surface_get_material(surface)
				if paint != null and paint.resource_name == "orange":
					var dull := paint.duplicate()
					dull.resource_name = "gun"
					source.surface_set_material(surface, dull)
		var key := [mesh.mesh, source != mesh.mesh]
		if not _outlined.has(key):
			_outlined[key] = EnvPanels.outlined(source)
		var made: Array[ArrayMesh] = _outlined[key]
		if made.is_empty():
			continue
		mesh.mesh = made[0]
		mesh.material_override = EnvPanels.material()
		for i in range(1, made.size()):
			var extra := MeshInstance3D.new()
			extra.mesh = made[i]
			extra.material_override = EnvPanels.material()
			mesh.add_child(extra)

static func _place(root: Node3D, kind: String, at: Vector3, yaw: float, size: Vector3, solid: Array[Dictionary], biome: String) -> void:
	if Props.Later.FITTINGS.has(kind):
		var piece: Node3D = Props.later(kind)
		var grow: float = 1.0 if kind.begins_with("plant-") else 1.15
		var full: Vector3 = Props.Later.FITTINGS[kind] * grow
		piece.scale = Vector3.ONE * grow
		piece.position = at
		piece.rotation.y = deg_to_rad(yaw)
		root.add_child(piece)
		fittings.append({"kind": kind, "at": Vector2(at.x, at.z), "turn": deg_to_rad(yaw), "size": Vector2(full.x, full.z)})
		var block: StaticBody3D = EnvWalls.box(root, at + Vector3.UP * full.y * 0.5, full, deg_to_rad(yaw))
		if kind == "casino-wheel":
			block.set_script(load("res://scripts/render/env/casino_wheel.gd"))
			block.call("bind", piece)
		solid.append({"at": at, "radius": maxf(full.x, full.z) * 0.45})
		return
	var packed: PackedScene = preload("res://scripts/render/mesh_join.gd").scene("res://assets/models/props/%s.glb" % MODELS[kind])
	var model: Node3D = packed.instantiate() as Node3D
	if FITTINGS.has(kind):
		Props.paint_kit(model, str(MODELS[kind]).begins_with("vault"), biome == "forge")
		size = FITTINGS[kind]
	else:
		Props.paint_kit(model, false, true)
	PropLava.add(model, MODELS[kind])
	if kind == "firebarrel":
		EnvLights.flame(model, Vector3(0.0, 1.2, 0.0), 1.5, at)
		EnvLights.flame(model, Vector3(0.1, 1.2, 0.08), 1.0, at + Vector3(3.0, 0.0, 1.0))
	model.scale = Vector3.ONE * 1.15
	var grown: Vector3 = size * 1.15
	fittings.append({"kind": kind, "at": Vector2(at.x, at.z), "turn": deg_to_rad(yaw), "size": Vector2(grown.x, grown.z)})
	if kind.begins_with("curtain"):
		# Cloth hangs between the beds and stops nobody.
		model.position = at
		model.rotation.y = deg_to_rad(yaw)
		root.add_child(model)
		return
	model.position = at
	model.rotation.y = deg_to_rad(yaw)
	root.add_child(model)
	EnvWalls.box(root, at + Vector3.UP * grown.y * 0.5, grown, deg_to_rad(yaw))
	solid.append({"at": at, "radius": maxf(grown.x, grown.z) * 0.45})

static func _stand(root: Node3D, parts: Array, at: Vector3, yaw: float, size: Vector3, solid: Array[Dictionary]) -> void:
	root.add_child(EnvPanels.single(EnvPanels.boxes(parts), Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), at)))
	EnvWalls.box(root, at + Vector3.UP * size.y * 0.5, size, deg_to_rad(yaw))
	solid.append({"at": at, "radius": maxf(size.x, size.z) * 0.45})
