class_name EnvShell
extends RefCounted
## One-piece walls for the special rooms. Their floor is laid from tiles. The shell leaves a gap at each of the four door spots,
## and every gap takes a wall piece: plain, or with a doorway.

const DIR := "res://assets/models/rooms/"
const FILES: Dictionary = {"shop": "shop", "item": "item", "boss": "boss", "cache": "locked"}
## Sinks the raised floor plates level with the ground, so pads and inlays lie on top of them.
const DROP := 0.032
## Side of the pieces the shell is cut into. The web build lights each piece with a limited number of lamps
## (max_lights_per_object), and one that needs more shows a hard edge in the light.
const CHUNK := 4.0
## Border in front of a gap, matching the one built into the shell.
const SKIRT_HEIGHT := 0.16
const LIP := 0.08
## Lamps higher than this are on a wall.
const WALL_LAMP_FROM := 1.0

static var _meshes: Dictionary = {}

static func has(theme: String) -> bool:
	return FILES.has(theme) and ResourceLoader.exists(DIR + FILES[theme] + ".glb")

## `ways` are the open doors, moved out to the wall line. Returns the lamps.
static func build(parent: Node3D, theme: String, outline: PackedVector2Array, ways: Array) -> Array[Dictionary]:
	var root := Node3D.new()
	root.name = "EnvShell"
	parent.add_child(root)
	var parts: Dictionary = _parts(theme)
	_put(root, parts.shell, Transform3D(Basis.IDENTITY, Vector3.DOWN * DROP))
	var lamps: Array[Dictionary] = []
	for at in parts.lamps:
		lamps.append(_lamp(at))
	for side in EnvInterior.SIDES:
		var out := Vector2(side)
		var here: Array = ways.filter(func(way: Dictionary) -> bool: return way.dir == side)
		var open: bool = not here.is_empty()
		var gap: Vector2 = out * _reach(outline, out)
		var turn := Basis(Vector3.UP, atan2(-out.x, -out.y))
		var wall: Vector2 = gap + out * (EnvEdge.DEPTH + EnvPanels.WALL_THICK * 0.5)
		if open and str(here[0].get("kind", "")) == "":
			var plain: MeshInstance3D = EnvPanels.single(EnvPanels.door_wall_mesh(here[0].style, true), Transform3D(turn, Vector3(wall.x, 0.0, wall.y)))
			plain.material_override = EnvDoors.material(here[0].glow)
			root.add_child(plain)
		else:
			_put(root, parts.wall_door if open else parts.wall_plug, Transform3D(turn, Vector3(wall.x, -DROP, wall.y)))
		var border: Vector2 = gap + out * EnvEdge.DEPTH * 0.5
		root.add_child(EnvPanels.single(EnvPanels.boxes(_threshold() if open else _skirt()), Transform3D(turn, Vector3(border.x, -DROP, border.y))))
	for way in ways:
		var front: Vector2 = way.position - Vector2(way.dir) * 0.7
		lamps.append({"at": Vector3(front.x, 1.9, front.y), "kind": EnvLights.DOOR, "theme": str(way.get("glow", ""))})
	return lamps

static func _put(root: Node3D, meshes: Array[ArrayMesh], place: Transform3D) -> void:
	for mesh in meshes:
		root.add_child(EnvPanels.single(mesh, place))

static func _reach(outline: PackedVector2Array, out: Vector2) -> float:
	var reach: float = 0.0
	for point in outline:
		reach = maxf(reach, point.dot(out))
	return reach

static func _lamp(at: Vector3) -> Dictionary:
	if at.y < WALL_LAMP_FROM:
		return {"at": Vector3(at.x, 0.7, at.z), "kind": EnvLights.FLOOR}
	var inward := -Vector3(at.x, 0.0, at.z)
	inward = Vector3(signf(inward.x), 0.0, 0.0) if absf(inward.x) > absf(inward.z) else Vector3(0.0, 0.0, signf(inward.z))
	return {"at": Vector3(at.x, 1.9, at.z) + inward * 0.7, "kind": EnvLights.WALL}

static func _skirt() -> Array:
	return [
		[Vector3(0.0, SKIRT_HEIGHT * 0.5, 0.0), Vector3(EnvPanels.TILE, SKIRT_HEIGHT, EnvEdge.DEPTH), "gun"],
		[Vector3(0.0, SKIRT_HEIGHT + 0.015, 0.04 - EnvEdge.DEPTH * 0.5), Vector3(EnvPanels.TILE, 0.03, LIP), "gunlight"],
	]

## Flat step through the doorway, with the border on both sides and darkness beyond the door.
static func _threshold() -> Array:
	var side: float = (EnvPanels.TILE - EnvPanels.DOOR_OPENING) * 0.5
	var parts: Array = [[Vector3(0.0, 0.0, -0.2), Vector3(EnvPanels.DOOR_OPENING, 0.05, EnvEdge.DEPTH + 0.4), "gunlight"]]
	for i in 3:
		parts.append([Vector3(0.0, 0.028, 0.12 - i * 0.12), Vector3(EnvPanels.DOOR_OPENING - 0.1, 0.012, 0.03), "ink"])
	for x in [-1.0, 1.0]:
		parts.append([Vector3(x * (EnvPanels.TILE - side) * 0.5, SKIRT_HEIGHT * 0.5, 0.0), Vector3(side, SKIRT_HEIGHT, EnvEdge.DEPTH), "gun"])
	var beyond: float = EnvEdge.DEPTH * 0.5 + EnvPanels.WALL_THICK + EnvPanels.VOID_DEPTH
	parts.append([Vector3(0.0, EnvPanels.DOOR_HEIGHT * 0.5, -beyond), Vector3(EnvPanels.TILE, EnvPanels.DOOR_HEIGHT + 0.1, 0.02), "ink"])
	return parts

static func _parts(theme: String) -> Dictionary:
	if not _meshes.has(theme):
		var scene: Node = (load(DIR + FILES[theme] + ".glb") as PackedScene).instantiate()
		var parts: Dictionary = {}
		for id in ["shell", "wall_plug", "wall_door"]:
			var source: Mesh = (scene.find_child(id, true, false) as MeshInstance3D).mesh
			parts[id] = EnvPanels.outlined(source, CHUNK, EnvShapes.outline(theme)) if id == "shell" else EnvPanels.outlined(source)
			if id == "shell":
				parts["lamps"] = EnvPanels.lamp_spots(source)
		scene.free()
		_meshes[theme] = parts
	return _meshes[theme]
