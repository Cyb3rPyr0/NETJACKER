class_name EnvBiome
extends RefCounted
## Floor looks for Undercity, Clinic and Server vault. The Forge keeps the old panels.

const IDS: Array[String] = ["forge", "undercity", "clinic", "vault"]
const NAMES: Dictionary = {"forge": "THE FORGE", "undercity": "UNDERCITY", "clinic": "CLINIC", "vault": "SERVER VAULT"}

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

static var _floors: Dictionary = {}
static var _walls: Dictionary = {}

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
	var parts: Array = [[Vector3(0.0, 0.046, 0.0), Vector3(2.0, 0.092, 2.0), "gun"]]
	match biome:
		"undercity":
			parts.append([Vector3(0.0, 0.1, 0.0), Vector3(1.7, 0.03, 1.7), "polymer"])
			if id == "b" or id == "4x4-a" or id == "2x4-b":
				parts.append([Vector3(0.0, 0.12, 0.62), Vector3(1.4, 0.03, 0.16), "orange" if lit else "dark"])
			elif id in ["c", "e", "4x4-b"]:
				for i in 4:
					parts.append([Vector3(-0.6 + i * 0.4, 0.115, 0.0), Vector3(0.12, 0.02, 1.5), "dark"])
			else:
				parts.append([Vector3(0.0, 0.11, 0.0), Vector3(0.7, 0.02, 0.7), "metal"])
		"clinic":
			parts.append([Vector3(0.0, 0.1, 0.0), Vector3(1.84, 0.025, 1.84), "gunlight"])
			parts.append([Vector3(0.0, 0.115, 0.0), Vector3(0.08, 0.02, 1.5), "metal"])
			parts.append([Vector3(0.0, 0.115, 0.0), Vector3(1.5, 0.02, 0.08), "metal"])
			if lit or id == "b":
				parts.append([Vector3(0.0, 0.12, 0.7), Vector3(1.2, 0.025, 0.08), "orange" if lit else "dark"])
		"vault":
			parts.append([Vector3(0.0, 0.1, 0.0), Vector3(1.76, 0.02, 1.76), "dark"])
			parts.append([Vector3(-0.45, 0.115, 0.0), Vector3(0.08, 0.02, 1.6), "metal"])
			parts.append([Vector3(0.45, 0.115, 0.0), Vector3(0.08, 0.02, 1.6), "metal"])
			if lit or id == "b" or id == "4x4-a":
				parts.append([Vector3(0.0, 0.12, 0.0), Vector3(0.1, 0.025, 1.5), "orange" if lit else "gunlight"])
	return EnvPanels.boxes(parts)

static func _wall(biome: String, id: String, lit: bool) -> ArrayMesh:
	var parts: Array = [[Vector3(0.0, 1.2, 0.0), Vector3(2.0, 2.4, 0.16), "gun"]]
	parts.append([Vector3(0.0, 2.32, 0.02), Vector3(2.0, 0.16, 0.2), "gunlight"])
	parts.append([Vector3(0.0, 0.1, 0.02), Vector3(2.0, 0.2, 0.2), "dark"])
	match biome:
		"undercity":
			parts.append([Vector3(0.0, 1.55, 0.12), Vector3(1.7, 0.22, 0.16), "metal"])
			parts.append([Vector3(0.0, 0.85, 0.12), Vector3(1.7, 0.16, 0.14), "polymer"])
			if id == "a" or id == "c":
				parts.append([Vector3(0.0, 1.9, 0.1), Vector3(1.1, 0.08, 0.06), "orange" if lit else "dark"])
		"clinic":
			parts.append([Vector3(0.0, 1.3, 0.1), Vector3(1.6, 0.06, 0.05), "metal"])
			parts.append([Vector3(0.0, 1.3, 0.11), Vector3(0.06, 0.7, 0.05), "metal"])
			if id == "a" or id == "c":
				parts.append([Vector3(0.0, 2.05, 0.1), Vector3(1.3, 0.07, 0.05), "orange" if lit else "dark"])
		"vault":
			for i in 5:
				parts.append([Vector3(0.0, 0.55 + i * 0.32, 0.1), Vector3(1.5, 0.06, 0.04), "dark"])
			if id == "a" or id == "c":
				parts.append([Vector3(0.7, 1.2, 0.11), Vector3(0.08, 1.4, 0.04), "orange" if lit else "gunlight"])
	if id == "b" or id == "d":
		parts.append([Vector3(0.0, 1.2, 0.1), Vector3(0.7, 1.1, 0.04), "polymer"])
	return EnvPanels.boxes(parts)

## Large unbreakable forge machines. Their places change with the room seed.
static func forge(root: Node3D, outline: PackedVector2Array, doors: Array, seed_value: int, solid: Array[Dictionary], lamps: Array[Dictionary]) -> void:
	if outline.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value + 404
	var kinds: Array[String] = ["furnace", "press", "crucible", "tank"]
	var want: int = 3
	var placed: Array[Vector2] = []
	var middle := Vector2.ZERO
	for point in outline:
		middle += point
	middle /= float(outline.size())
	for n in want:
		var kind: String = kinds[(rng.randi() + n) % kinds.size()]
		var radius: float = 1.7 if kind == "press" else 1.35
		for _try in 80:
			var at := middle + Vector2(rng.randf_range(-7.5, 7.5), rng.randf_range(-6.0, 6.0))
			if not Geometry2D.is_point_in_polygon(at, outline):
				continue
			if at.distance_to(middle) < 3.2:
				continue
			var clear := true
			for door in doors:
				if at.distance_to(door.position) < 3.6 + radius:
					clear = false
			for other in placed:
				if at.distance_to(other) < radius + 2.2:
					clear = false
			if not clear:
				continue
			var yaw: float = float(rng.randi_range(0, 3)) * 90.0
			_stand(root, _forge_piece(kind), Vector3(at.x, 0.0, at.y), yaw, _forge_size(kind), solid)
			if kind == "furnace" or kind == "crucible":
				lamps.append({"at": Vector3(at.x, 1.4, at.y), "kind": {"energy": 0.7, "reach": 3.6}})
			placed.append(at)
			break

static func _forge_size(kind: String) -> Vector3:
	match kind:
		"press":
			return Vector3(2.8, 2.3, 1.5)
		"furnace":
			return Vector3(2.2, 2.4, 1.6)
		"tank":
			return Vector3(2.2, 1.3, 1.3)
		_:
			return Vector3(1.6, 1.8, 1.6)

static func _forge_piece(kind: String) -> Array:
	match kind:
		"furnace":
			return [
				[Vector3(0.0, 1.15, 0.0), Vector3(2.4, 2.3, 1.8), "gun"],
				[Vector3(0.0, 2.4, 0.0), Vector3(2.55, 0.2, 1.95), "gunlight"],
				[Vector3(0.55, 2.85, 0.0), Vector3(0.38, 0.8, 0.38), "metal"],
				[Vector3(0.0, 0.75, 0.92), Vector3(1.2, 0.9, 0.08), "dark"],
				[Vector3(0.0, 0.75, 0.98), Vector3(0.85, 0.55, 0.05), "orange"],
				[Vector3(0.0, 1.7, 0.92), Vector3(1.7, 0.1, 0.06), "orange"],
				[Vector3(0.0, 2.54, 0.0), Vector3(1.4, 0.06, 0.18), "orange"],
			]
		"press":
			return [
				[Vector3(0.0, 0.28, 0.0), Vector3(3.0, 0.56, 1.7), "gunlight"],
				[Vector3(-1.2, 1.35, 0.0), Vector3(0.36, 2.2, 0.36), "gun"],
				[Vector3(1.2, 1.35, 0.0), Vector3(0.36, 2.2, 0.36), "gun"],
				[Vector3(0.0, 2.4, 0.0), Vector3(2.9, 0.36, 1.5), "gun"],
				[Vector3(0.0, 1.45, 0.0), Vector3(0.85, 1.1, 0.85), "metal"],
				[Vector3(0.0, 2.05, 0.78), Vector3(1.6, 0.1, 0.06), "orange"],
				[Vector3(0.0, 2.62, 0.0), Vector3(1.8, 0.06, 0.16), "orange"],
			]
		"tank":
			return [
				[Vector3(0.0, 0.7, 0.0), Vector3(2.4, 1.4, 1.5), "metal"],
				[Vector3(0.0, 1.46, 0.0), Vector3(2.55, 0.14, 1.65), "gunlight"],
				[Vector3(0.0, 0.85, 0.78), Vector3(1.7, 0.1, 0.05), "orange"],
				[Vector3(0.7, 1.7, 0.0), Vector3(0.22, 0.4, 0.22), "gun"],
				[Vector3(0.0, 1.56, 0.0), Vector3(1.5, 0.05, 0.16), "orange"],
			]
		_:
			return [
				[Vector3(0.0, 0.32, 0.0), Vector3(1.8, 0.64, 1.8), "gunlight"],
				[Vector3(0.0, 1.2, 0.0), Vector3(1.3, 1.15, 1.3), "gun"],
				[Vector3(0.0, 1.88, 0.0), Vector3(1.55, 0.2, 1.55), "metal"],
				[Vector3(0.0, 1.35, 0.68), Vector3(0.6, 0.1, 0.06), "orange"],
				[Vector3(0.0, 2.02, 0.0), Vector3(0.9, 0.05, 0.14), "orange"],
			]

## Solid dressing for a fight room. Keeps the middle and the doors clear.
static func dress(root: Node3D, biome: String, outline: PackedVector2Array, doors: Array, solid: Array[Dictionary]) -> void:
	if biome == "forge":
		return
	var spots: Array[Vector3] = _wall_spots(outline, doors)
	for i in spots.size():
		var at: Vector3 = spots[i]
		var yaw: float = rad_to_deg(atan2(-at.x, -at.z))
		match biome:
			"undercity":
				_stand(root, _pipe() if i % 2 == 0 else _hatch(), at, yaw, Vector3(1.6, 1.2, 0.7), solid)
			"clinic":
				_stand(root, _bed() if i % 2 == 0 else _cabinet(), at, yaw, Vector3(1.8, 1.1, 0.9), solid)
			"vault":
				_stand(root, _rack(), at, yaw, Vector3(1.2, 2.2, 0.7), solid)

static func special(root: Node3D, biome: String, theme: String, free: Array[Vector2i], solid: Array[Dictionary]) -> void:
	if biome == "forge":
		return
	for side in free:
		var at := Vector3(side.x * 7.2, 0.0, side.y * 6.4)
		var yaw: float = rad_to_deg(atan2(-float(side.x), -float(side.y)))
		match biome:
			"undercity":
				_stand(root, _pipe(), at, yaw, Vector3(2.4, 1.2, 0.7), solid)
			"clinic":
				_stand(root, _bed() if theme != "shop" else _cabinet(), at, yaw, Vector3(2.0, 1.1, 1.0), solid)
			"vault":
				_stand(root, _rack(), at, yaw, Vector3(1.6, 2.2, 0.7), solid)

static func _wall_spots(outline: PackedVector2Array, doors: Array) -> Array[Vector3]:
	var spots: Array[Vector3] = []
	var bounds := Rect2(outline[0], Vector2.ZERO)
	for point in outline:
		bounds = bounds.expand(point)
	var candidates: Array[Vector2] = [
		Vector2(bounds.position.x + 2.4, bounds.position.y + 2.4),
		Vector2(bounds.end.x - 2.4, bounds.position.y + 2.4),
		Vector2(bounds.position.x + 2.4, bounds.end.y - 2.4),
		Vector2(bounds.end.x - 2.4, bounds.end.y - 2.4),
	]
	for at in candidates:
		if not Geometry2D.is_point_in_polygon(at, outline):
			continue
		var clear := true
		for door in doors:
			if at.distance_to(door.position) < 3.2:
				clear = false
		if clear and at.length() > 3.0:
			spots.append(Vector3(at.x, 0.0, at.y))
	return spots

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

static func _stand(root: Node3D, parts: Array, at: Vector3, yaw: float, size: Vector3, solid: Array[Dictionary]) -> void:
	root.add_child(EnvPanels.single(EnvPanels.boxes(parts), Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), at)))
	EnvWalls.box(root, at + Vector3.UP * size.y * 0.5, size, deg_to_rad(yaw))
	solid.append({"at": at, "radius": maxf(size.x, size.z) * 0.45})
