class_name EnvDoors
extends RefCounted
## Doors into the shop, the item room, the boss arena and locked rooms. Each has its own leaf, frame and colour.
## Doors stand open most of the time, so the frame and the floor strip carry the look as well.
## Built facing the room: x along the wall, y up, z into the room.

## When two special rooms share a door, the first of these wins.
const KINDS: Array[String] = ["boss", "cache", "challenge", "item", "shop", "malware"]
const KEYHOLE := Color("ff4303")
const LEAVES: Dictionary = {"boss": "boss", "cache": "locked", "item": "item", "shop": "shop", "challenge": "boss", "malware": "item"}
static var biome: String = "forge"

## Inside the shop every door shows what is beyond it, so the way back to a fight is a plain door.
static func kind_between(room: String, beyond: String) -> String:
	if room == "shop":
		return beyond if KINDS.has(beyond) else ""
	for kind in KINDS:
		if kind == room or kind == beyond:
			return kind
	return ""

static func material(kind: String) -> ShaderMaterial:
	var paint: ShaderMaterial = EnvPanels.material().duplicate() as ShaderMaterial
	paint.set_shader_parameter("lamp", EnvLights.colours(kind)[0])
	return paint

## The keyhole is orange, so it stands out from the green frame around the locked door.
static func leaf_material(kind: String) -> ShaderMaterial:
	var paint: ShaderMaterial = material(kind)
	if kind == "cache":
		paint.set_shader_parameter("lamp", KEYHOLE)
	return paint

static func leaf(kind: String) -> ArrayMesh:
	if kind == "malware":
		var parts: Array = [
			[Vector3(0.0, 1.04, 0.0), Vector3(1.08, 2.08, 0.08), "gun"],
			[Vector3(0.0, 1.04, 0.05), Vector3(0.86, 1.7, 0.03), "dark"],
			[Vector3(0.0, 1.72, 0.07), Vector3(0.62, 0.04, 0.03), "orange"],
			[Vector3(0.0, 0.42, 0.07), Vector3(0.62, 0.04, 0.03), "orange"],
			[Vector3(-0.28, 1.04, 0.07), Vector3(0.05, 1.2, 0.03), "metal"],
			[Vector3(0.28, 1.04, 0.07), Vector3(0.05, 1.2, 0.03), "metal"],
		]
		for y in [0.4, 1.04, 1.68]:
			parts.append([Vector3(-0.42, y, 0.07), Vector3(0.06, 0.06, 0.04), "gunlight"])
			parts.append([Vector3(0.42, y, 0.07), Vector3(0.06, 0.06, 0.04), "gunlight"])
		return EnvPanels.boxes(parts)
	return EnvPanels.door_mesh(LEAVES[kind])

## Dark metal door paint, so a malware door does not take the floor's wall colours.
static func malware_material() -> ShaderMaterial:
	var tones := PackedColorArray()
	var rows: Array = [
		["0e0e0e", "181818", "242424", "323232"],
		["121212", "202020", "303030", "444444"],
		["1e1e1e", "303030", "444444", "5c5c5c"],
		["161616", "242424", "343434", "484848"],
		["080808", "0e0e0e", "161616", "202020"],
		["030303", "030303", "030303", "030303"],
		["020202", "020202", "020202", "020202"],
		["fba21c", "fba21c", "fba21c", "fba21c"],
		["1a2420", "1a2420", "1a2420", "1a2420"],
	]
	for row in rows:
		for tone in row:
			tones.append(Color(str(tone)))
	var paint := ShaderMaterial.new()
	paint.shader = EnvPanels.SHADER
	paint.set_shader_parameter("tones", tones)
	paint.set_shader_parameter("lamp", Color("39ff8a"))
	paint.set_shader_parameter("self_light", 0.22)
	return paint

static func frame(kind: String) -> ArrayMesh:
	if kind != "malware" and EnvPanels.Later.has(biome):
		var frame_kind := "boss" if kind == "challenge" else kind
		return EnvPanels.Later.mesh(biome, "frame-" + frame_kind)
	var heavy: bool = kind in ["boss", "cache", "challenge"]
	var post: float = 0.24 if heavy else 0.16
	var parts: Array = []
	for side in [-1.0, 1.0]:
		var x: float = side * (0.58 + post * 0.5)
		parts.append([Vector3(x, 1.12, 0.12), Vector3(post, 2.24, 0.24), "gunlight"])
		parts.append([Vector3(x, 1.12, 0.245), Vector3(0.07, 1.7, 0.03), "orange"])
	var width: float = 1.16 + post * 2.0
	parts.append([Vector3(0.0, 2.32, 0.12), Vector3(width + 0.08, 0.24, 0.30), "gun"])
	parts.append([Vector3(0.0, 2.45, 0.12), Vector3(width - 0.2, 0.04, 0.09), "orange"])
	# Lies on the floor in front, where it shows from every side of the room.
	parts.append([Vector3(0.0, 0.012, 0.62), Vector3(1.10, 0.03, 0.10), "orange"])
	if biome == "undercity":
		parts.append([Vector3(0.0, 2.62, 0.16), Vector3(0.7, 0.12, 0.12), "metal"])
	elif biome == "clinic":
		parts.append([Vector3(0.0, 2.58, 0.28), Vector3(0.34, 0.08, 0.05), "orange"])
		parts.append([Vector3(0.0, 2.58, 0.28), Vector3(0.08, 0.34, 0.05), "orange"])
	elif biome == "vault":
		for i in 3:
			parts.append([Vector3((i - 1) * 0.22, 2.58, 0.2), Vector3(0.12, 0.12, 0.08), "gunlight"])
	match kind:
		"shop":
			for i in 5:
				parts.append([Vector3((i - 2) * 0.30, 2.16, 0.38), Vector3(0.29, 0.05, 0.36), "orange" if i % 2 == 0 else "metal", _pitch(24.0)])
		"item":
			parts.append([Vector3(0.0, 2.34, 0.28), Vector3(0.22, 0.22, 0.05), "orange", _roll(45.0)])
		"boss":
			for i in 5:
				parts.append([Vector3((i - 2) * 0.36, 2.50, 0.14), Vector3(0.20, 0.20, 0.16), "gunlight", _roll(45.0)])
			for side in [-1.0, 1.0]:
				parts.append([Vector3(side * 0.24, 2.32, 0.28), Vector3(0.26, 0.07, 0.04), "orange", _roll(side * 24.0)])
		"challenge":
			# One mark for each wave.
			for i in 3:
				parts.append([Vector3((i - 1) * 0.42, 2.32, 0.29), Vector3(0.2, 0.2, 0.05), "orange", _roll(45.0)])
				parts.append([Vector3((i - 1) * 0.4, 0.014, 0.95), Vector3(0.26, 0.03, 0.26), "orange", 45.0])
		"cache":
			parts.append([Vector3(0.0, 2.32, 0.30), Vector3(0.34, 0.20, 0.10), "gunlight"])
			_keyhole(parts, Vector3(0.0, 2.33, 0.36), 0.5)
		"malware":
			parts.append([Vector3(0.0, 2.34, 0.28), Vector3(0.28, 0.08, 0.06), "orange"])
			parts.append([Vector3(0.0, 2.34, 0.28), Vector3(0.08, 0.28, 0.06), "orange"])
			parts.append([Vector3(0.0, 2.48, 0.22), Vector3(0.72, 0.08, 0.1), "gunlight"])
			parts.append([Vector3(0.0, 2.48, 0.28), Vector3(0.42, 0.03, 0.04), "orange"])
			for side in [-1.0, 1.0]:
				parts.append([Vector3(side * 0.78, 1.12, 0.28), Vector3(0.08, 1.9, 0.06), "metal"])
				parts.append([Vector3(side * 0.78, 1.7, 0.32), Vector3(0.04, 0.9, 0.03), "orange"])
				for y in [0.42, 1.12, 1.82]:
					parts.append([Vector3(side * 0.78, y, 0.33), Vector3(0.05, 0.05, 0.04), "gunlight"])
				parts.append([Vector3(side * 0.52, 0.08, 0.42), Vector3(0.16, 0.06, 0.16), "ink"])
				parts.append([Vector3(side * 0.52, 0.12, 0.42), Vector3(0.08, 0.04, 0.08), "gunlight"])
			for i in 4:
				parts.append([Vector3((i - 1.5) * 0.16, 2.18, 0.3), Vector3(0.08, 0.04, 0.04), "ink"])
			parts.append([Vector3(0.0, 0.02, 0.7), Vector3(1.2, 0.03, 0.16), "gun"])
			parts.append([Vector3(0.0, 0.035, 0.7), Vector3(0.9, 0.02, 0.06), "orange"])
	return EnvPanels.boxes(parts)

static func _keyhole(parts: Array, at: Vector3, size: float) -> void:
	_disc(parts, at + Vector3(0.0, 0.08, 0.0) * size, 0.24 * size, 0.03, "ink")
	for step in 3:
		parts.append([at + Vector3(0.0, -0.05 - step * 0.055, 0.0) * size, Vector3((0.10 + step * 0.035) * size, 0.07 * size, 0.03), "ink"])

## An eight-sided plate facing the room.
static func _disc(parts: Array, at: Vector3, width: float, depth: float, paint: String) -> void:
	for i in 4:
		parts.append([at, Vector3(width, width * EnvPanels.OCTAGON_SIDE, depth), paint, _roll(45.0 * i)])

static func _roll(degrees: float) -> Basis:
	return Basis(Vector3.BACK, deg_to_rad(degrees))

static func _pitch(degrees: float) -> Basis:
	return Basis(Vector3.RIGHT, deg_to_rad(degrees))
