class_name EnvRoom
extends RefCounted
## Builds one room from data. Gameplay nodes stay outside this builder.

const Batch := preload("res://scripts/render/env/env_batch.gd")
const DoorMark := preload("res://scripts/render/env/env_door_mark.gd")
const DoorGlow := preload("res://scripts/render/env/env_door_glow.gd")
const Tiles := preload("res://scripts/render/env/env_tiles.gd")
const DOOR_STYLES: Array[String] = ["a", "b"]
## Set by the tutorial fight room so the press is moved before the room is baked.
static var tutorial_clear_press := false

## Assembly-plant kit for fight rooms, the Line Heap arena, the workshop, and side wings.
## Other plant special rooms keep the later-floor shell.
static func _factory_shell(biome: String, theme: String = "fight") -> bool:
	if biome == "plant" and theme in EnvShapes.SPECIAL and theme != "boss":
		return false
	return biome == "plant" or biome in ["armoury", "archive"]

static func rectangle(width: float, depth: float) -> PackedVector2Array:
	var half := Vector2(width, depth) * 0.5
	return PackedVector2Array([-half, Vector2(half.x, -half.y), half, Vector2(-half.x, half.y)])

static func clear(parent: Node3D) -> void:
	for child in parent.get_children():
		var node_name := str(child.name)
		if node_name.begins_with("Env") or node_name.begins_with("@"):
			child.free()

## Returns the doors, the room's middle and stash corner, and everything on the floor that is in the way.
## A door may name the `kind` of special room it belongs to.
static func build(parent: Node3D, outline: PackedVector2Array, doors: Array, seed_value: int, theme: String = "fight", biome: String = "forge") -> Dictionary:
	_hide_old(parent)
	EnvFloor.drains.clear()
	EnvBiome.fittings.clear()
	EnvPanels.use_biome(biome)
	EnvPanels.Later.arena = EnvPanels.Later.look(biome).get("arena_walls", "") if theme == "boss" and EnvPanels.Later.has(biome) else ""
	EnvInterior.biome = biome
	EnvInterior.theme = theme
	EnvDoors.biome = biome
	EnvPanels.Later.Path.clear()
	EnvPanels.set_lamps((EnvPanels.Later.HOMES[biome].LAMP if theme == "lounge" and EnvLights.own_home(biome) else EnvLights.colours(theme))[0])
	var walls: PackedVector2Array = EnvEdge.outer(outline)
	var ways: Array = []
	for door in doors:
		var way: Dictionary = door.duplicate()
		# Special doors bring their own frame and lamps, so they get the doorway without one.
		way.style = "b" if str(way.get("kind", "")) != "" else DOOR_STYLES[(seed_value + ways.size()) % DOOR_STYLES.size()]
		way.glow = str(way.get("kind", ""))
		if way.glow == "" and EnvShapes.SPECIAL.has(theme):
			way.style = "a"
			way.glow = biome if EnvPanels.Later.has(biome) else "fight"
		way.position = door.position + Vector2(door.dir) * EnvEdge.DEPTH
		ways.append(way)
	_fit_floor(parent, walls)
	var middle: Vector2 = EnvShapes.middle(outline)
	var spots: Dictionary = {"middle": middle, "stash": EnvShapes.stash(outline, doors, middle)}
	EnvEdge.solids(parent, outline, doors)
	EnvWalls.solids(parent, walls, ways)
	var lamps: Array[Dictionary] = []
	var blocked: Array[Dictionary] = []
	var floor_lamps: Array = []
	# The malware room keeps its own floor, walls and props, whatever floor it sits on.
	if theme == "malware":
		EnvLights.build(parent, lamps, theme, biome, outline)
		var own_doors: Array = []
		for i in range(ways.size()):
			own_doors.append(_door(parent, ways[i], i))
		EnvLights.bake(parent)
		Batch.merge(parent)
		return {"doors": own_doors, "blocked": blocked, "middle": middle, "stash": spots.stash}
	var shell: bool = biome == "forge" and EnvShell.has(theme)
	EnvFloor.crushers.clear()
	EnvFloor.tube_cells.clear()
	EnvFloor.pad = Rect2()
	if shell:
		lamps = EnvShell.build(parent, theme, outline, ways)
		EnvFloor.build(parent, outline, doors, seed_value, theme, spots, biome)
		# Sunk a little, so the pads under the wares cover the tile details.
		(parent.get_node("EnvFloor") as Node3D).position.y = -0.016
	else:
		var ground: Dictionary = EnvFloor.build(parent, outline, doors, seed_value, theme, spots, biome)
		blocked = ground.holes
		floor_lamps = ground.lamps.duplicate()
		if _factory_shell(biome, theme):
			# The plant, and the rooms off the workshop, keep the tutorial factory walls and floor.
			var Plant := preload("res://scripts/render/env/plant_kit.gd")
			Plant.floor(parent.get_node("EnvFloor"), outline, seed_value)
			lamps = Plant.walls(parent, walls, ways, seed_value)
		else:
			EnvEdge.build(parent, outline, doors, EnvFloor.drains)
			var culverts: Array = []
			for drain in EnvFloor.drains:
				culverts.append({"position": drain.at + drain.out * EnvEdge.DEPTH, "culvert": true})
			lamps = EnvWalls.build(parent, walls, ways + culverts, seed_value)
		lamps.append_array(ground.lamps)
	EnvBiome.Layout.holes = blocked.duplicate()
	Tiles.Vault.clear()
	if biome == "vault":
		Tiles.Vault.plan(outline, doors, middle, theme in ["vault", "boss", "challenge"])
	if EnvPanels.Later.has(biome):
		EnvPanels.Later.plan(biome, theme, outline, doors, middle, seed_value)
	blocked.append_array(EnvInterior.build(parent, theme, doors, lamps, shell, outline, seed_value))
	if biome == "plant" and theme != "factory":
		blocked.append_array(preload("res://scripts/render/env/plant_kit.gd").dress(parent, outline, doors, theme, blocked, middle, seed_value))
	# Textured floors follow the furniture, so they are laid after it.
	if Tiles.has(biome) and parent.has_node("EnvFloor"):
		Tiles.build(parent.get_node("EnvFloor"), biome, theme, outline, doors, middle, floor_lamps, EnvBiome.fittings, seed_value)
	if not _factory_shell(biome, theme) and EnvPanels.Later.has(biome) and parent.has_node("EnvFloor"):
		EnvPanels.Later.floor_build(parent.get_node("EnvFloor"), biome, theme, outline, EnvBiome.fittings, seed_value)
		if EnvPanels.Later.arena != "":
			preload("res://scripts/render/env/env_ride.gd").build(parent, doors)
	var outer_ways: Array = ways.duplicate()
	for drain in EnvFloor.drains:
		outer_ways.append({"position": drain.at + drain.out * EnvEdge.DEPTH, "culvert": true})
	lamps.append_array(EnvOuter.build(parent, walls, outer_ways, biome, seed_value))
	EnvLights.build(parent, lamps, theme, biome, outline)
	var built: Array = []
	for i in range(ways.size()):
		built.append(_door(parent, ways[i], i))
	if tutorial_clear_press:
		_shift_tutorial_press(parent, blocked)
		_shift_tutorial_belt(parent, blocked)
		_space_tutorial_scrap(parent, blocked)
		_stand_tutorial_crate(parent, blocked)
		tutorial_clear_press = false
	if parent.get_node_or_null("EnvPlant") != null or parent.get_node_or_null("EnvWalls") != null:
		preload("res://scripts/render/env/plant_kit.gd").paint_scrap_robots(parent)
		_paint_scrap_later(parent)
	EnvLights.bake(parent)
	Batch.merge(parent)
	return {"doors": built, "blocked": blocked, "middle": middle, "stash": spots.stash}

## The tutorial press stands on the fight circle, between the player and the finish portal.
## Slide it west, still in the room, clear of that path.
static func _shift_tutorial_press(parent: Node3D, blocked: Array) -> void:
	var interior := parent.get_node_or_null("EnvInterior") as Node3D
	if interior == null:
		return
	var arm: Node3D = null
	for child in interior.get_children():
		if str(child.name).begins_with("plant-arm"):
			arm = child as Node3D
			break
	if arm == null:
		return
	var old := arm.position
	var next := Vector3(-11.0, 0.0, 7.0)
	var delta := next - old
	arm.position = next
	for child in interior.get_children():
		if child is StaticBody3D:
			var body := child as StaticBody3D
			if Vector2(body.position.x, body.position.z).distance_to(Vector2(old.x, old.z)) < 0.25:
				body.position += Vector3(delta.x, 0.0, delta.z)
	for hole in blocked:
		var at: Vector3 = hole.at
		# Long furniture is stored as a short chain of circles, not one circle on the origin.
		if Vector2(at.x, at.z).distance_to(Vector2(old.x, old.z)) < 1.6:
			hole.at = at + Vector3(delta.x, 0.0, delta.z)
	for fit in EnvBiome.fittings:
		if str(fit.kind) == "plant-arm" and (fit.at as Vector2).distance_to(Vector2(old.x, old.z)) < 0.25:
			fit.at = Vector2(next.x, next.z)

## The belt's front-right corner sits on the portal pad's left hazard corner. Slide it a little west.
static func _shift_tutorial_belt(parent: Node3D, blocked: Array) -> void:
	var interior := parent.get_node_or_null("EnvInterior") as Node3D
	if interior == null:
		return
	var belt: Node3D = null
	for child in interior.get_children():
		if str(child.name).begins_with("plant-belt"):
			belt = child as Node3D
			break
	if belt == null:
		return
	var old := belt.position
	var next := Vector3(old.x - 0.6, 0.0, old.z)
	var delta := next - old
	belt.position = next
	for child in interior.get_children():
		if child is StaticBody3D:
			var body := child as StaticBody3D
			if Vector2(body.position.x, body.position.z).distance_to(Vector2(old.x, old.z)) < 0.35:
				body.position += Vector3(delta.x, 0.0, delta.z)
	for hole in blocked:
		var at: Vector3 = hole.at
		if Vector2(at.x, at.z).distance_to(Vector2(old.x, old.z)) < 0.4:
			hole.at = at + Vector3(delta.x, 0.0, delta.z)
	for fit in EnvBiome.fittings:
		if str(fit.kind) == "plant-belt" and (fit.at as Vector2).distance_to(Vector2(old.x, old.z)) < 0.35:
			fit.at = Vector2(next.x, next.z)

## Keep a few scrap robots, spaced around the walls, and clear the walk from the north door to the portal.
static func _space_tutorial_scrap(parent: Node3D, blocked: Array) -> void:
	var anchors: Array[Vector2] = [
		Vector2(-12.2, -10.6),
		Vector2(10.7, -10.6),
		Vector2(-15.6, 7.2),
		Vector2(15.6, -6.2),
		Vector2(15.6, 2.7),
		Vector2(-13.8, 10.6),
		Vector2(12.2, 10.6),
	]
	var wrecks: Array[Node3D] = []
	_collect_tutorial_bits(parent, wrecks, true)
	var kept: Array[Node3D] = []
	for anchor in anchors:
		var best: Node3D = null
		var best_d := 2.4
		for wreck in wrecks:
			if wreck in kept or not is_instance_valid(wreck):
				continue
			var at := Vector2(wreck.global_position.x, wreck.global_position.z)
			var gap := at.distance_to(anchor)
			if gap < best_d:
				best_d = gap
				best = wreck
		if best == null:
			continue
		var spot := Vector2(best.global_position.x, best.global_position.z)
		var crowded := false
		for other in kept:
			if spot.distance_to(Vector2(other.global_position.x, other.global_position.z)) < 4.5:
				crowded = true
				break
		if not crowded and not _in_tutorial_lane(spot):
			kept.append(best)
	for wreck in wrecks:
		if is_instance_valid(wreck) and wreck not in kept:
			_remove_tutorial_bit(wreck, blocked)
	var junk: Array[Node3D] = []
	_collect_tutorial_bits(parent, junk, false)
	var kept_junk: Array[Vector2] = []
	for bit in junk:
		if not is_instance_valid(bit):
			continue
		var at := Vector2(bit.global_position.x, bit.global_position.z)
		var drop := _in_tutorial_lane(at)
		for wreck in kept:
			if is_instance_valid(wreck) and at.distance_to(Vector2(wreck.global_position.x, wreck.global_position.z)) < 2.3:
				drop = true
		for other in kept_junk:
			if at.distance_to(other) < 3.4:
				drop = true
		if drop:
			_remove_tutorial_bit(bit, blocked)
		else:
			kept_junk.append(at)

static func _in_tutorial_lane(at: Vector2) -> bool:
	# North door down to the finish portal, with a little room either side.
	return absf(at.x) < 2.3 and at.y > -10.4 and at.y < -0.8

static func _collect_tutorial_bits(parent: Node3D, out: Array[Node3D], wrecks: bool) -> void:
	var Plant := preload("res://scripts/render/env/plant_kit.gd")
	for host_name in ["EnvPlant", "EnvInterior"]:
		var host := parent.get_node_or_null(host_name) as Node3D
		if host == null:
			continue
		for child in host.get_children():
			if not child is Node3D:
				continue
			var node := child as Node3D
			var is_wreck: bool = Plant._is_floor_wreck(node)
			if wrecks and is_wreck:
				out.append(node)
			elif not wrecks and not is_wreck and _is_tutorial_junk(node):
				out.append(node)

static func _is_tutorial_junk(node: Node3D) -> bool:
	var node_name := str(node.name)
	if node_name.begins_with("plant-junk"):
		return true
	if node.get_child_count() == 0 or not node_name.begins_with("@"):
		return false
	var child := node.get_child(0)
	if not child is MeshInstance3D or (child as MeshInstance3D).mesh == null:
		return false
	var box: AABB = (child as MeshInstance3D).mesh.get_aabb()
	return box.size.y > 0.05 and box.size.y < 0.7 and box.size.x < 1.8

static func _remove_tutorial_bit(node: Node3D, blocked: Array) -> void:
	var at := Vector2(node.global_position.x, node.global_position.z)
	var host := node.get_parent()
	if host != null:
		for child in host.get_children():
			if child is StaticBody3D and Vector2(child.global_position.x, child.global_position.z).distance_to(at) < 0.45:
				child.free()
	for i in range(blocked.size() - 1, -1, -1):
		var hole: Vector3 = blocked[i].at
		if Vector2(hole.x, hole.z).distance_to(at) < 0.55:
			blocked.remove_at(i)
	for i in range(EnvBiome.fittings.size() - 1, -1, -1):
		var fit: Dictionary = EnvBiome.fittings[i]
		if Vector2(fit.at).distance_to(at) < 0.45:
			EnvBiome.fittings.remove_at(i)
	node.free()

## Existing plant crate on the marked floor spot, south of the fight circle and clear of the portal path.
static func _stand_tutorial_crate(parent: Node3D, blocked: Array) -> void:
	var interior := parent.get_node_or_null("EnvInterior") as Node3D
	if interior == null:
		return
	var Plant := preload("res://scripts/render/env/plant_kit.gd")
	var at := Vector3(0.3, 0.0, 7.2)
	var crate: Node3D = Plant.prop("plant-crate")
	crate.name = "TutorialCrate"
	crate.position = at
	interior.add_child(crate)
	var size := Vector3(1.1, 0.98, 1.0)
	EnvWalls.box(interior, at + Vector3.UP * size.y * 0.5, size, 0.0)
	blocked.append({"at": at, "radius": 0.62})
	EnvBiome.fittings.append({"kind": "plant-crate", "at": Vector2(at.x, at.z), "turn": 0.0, "size": Vector2(size.x, size.z)})

static func _fit_floor(parent: Node3D, outline: PackedVector2Array) -> void:
	var floor_body: StaticBody3D = parent.get_node_or_null("Floor")
	if floor_body == null:
		return
	var min_p := outline[0]
	var max_p := outline[0]
	for p in outline:
		min_p = Vector2(minf(min_p.x, p.x), minf(min_p.y, p.y))
		max_p = Vector2(maxf(max_p.x, p.x), maxf(max_p.y, p.y))
	var col: CollisionShape3D = floor_body.get_node("Collision")
	var box := BoxShape3D.new()
	box.size = Vector3(max_p.x - min_p.x, 0.2, max_p.y - min_p.y)
	col.shape = box
	floor_body.position = Vector3((min_p.x + max_p.x) * 0.5, -0.1, (min_p.y + max_p.y) * 0.5)

static func _hide_old(parent: Node3D) -> void:
	for node_name in ["Floor", "WallNorth", "WallSouth", "WallWest", "WallEast"]:
		var node: Node3D = parent.get_node_or_null(node_name)
		if node == null:
			continue
		if node_name == "Floor":
			var mesh: MeshInstance3D = node.get_node_or_null("Mesh")
			if mesh:
				mesh.visible = false
			continue
		node.visible = false
		var col: CollisionShape3D = node.get_node_or_null("Collision")
		if col:
			col.disabled = true

## The door stands inside the wall slot and rises into the wall above it.
static func _door(parent: Node3D, door: Dictionary, index: int) -> Dictionary:
	var pos: Vector2 = door.position
	var dir: Vector2i = door.dir
	var outward := Vector3(dir.x, 0, dir.y)
	var tangent := Vector3(-dir.y, 0, dir.x)
	var yaw := atan2(-outward.x, -outward.z)
	var closed := Vector3(pos.x, 0.0, pos.y) + outward * EnvPanels.WALL_THICK * 0.5
	var kind: String = str(door.get("kind", ""))
	var place := Transform3D(Basis(Vector3.UP, yaw), closed)
	var panel: MeshInstance3D = EnvPanels.single(EnvPanels.door_mesh(door.style) if kind == "" else EnvDoors.leaf(kind), place)
	var glow: String = str(door.get("glow", ""))
	var paint: ShaderMaterial = EnvDoors.malware_material() if kind == "malware" else (EnvPanels.material() if glow == "" else EnvDoors.material(glow))
	if kind != "":
		var frame: MeshInstance3D = EnvPanels.single(EnvDoors.frame(kind), place.translated_local(Vector3.BACK * EnvPanels.WALL_THICK * 0.5))
		frame.name = "EnvDoorFrame%d" % index
		frame.material_override = paint
		parent.add_child(frame)
	panel.name = "EnvDoor%d" % index
	panel.set_meta("keep", true)
	if kind == "malware":
		panel.material_override = EnvPanels.door_material(paint)
	elif _factory_shell(EnvDoors.biome, EnvInterior.theme):
		var Plant := preload("res://scripts/render/env/plant_kit.gd")
		panel.mesh = Plant.door_leaf()
		panel.material_override = Plant.door_paint()
		panel.layers = 2
		if kind != "":
			var plant_frame: MeshInstance3D = parent.get_node("EnvDoorFrame%d" % index)
			plant_frame.mesh = Plant.door_frame()
			plant_frame.material_override = Plant.door_paint()
			plant_frame.layers = 2
	else:
		panel.material_override = EnvPanels.door_material(paint if kind == "" else EnvDoors.leaf_material(kind))
	parent.add_child(panel)
	EnvLights.extra(parent, Vector3(pos.x, 2.0, pos.y) + outward * 1.4, Color(0.8, 0.84, 0.95), 2.2, 4.2)
	var body := StaticBody3D.new()
	body.name = "EnvDoorBody%d" % index
	var shape := CollisionShape3D.new()
	var col := BoxShape3D.new()
	col.size = Vector3(EnvPanels.DOOR_OPENING, EnvPanels.DOOR_HEIGHT, EnvPanels.WALL_THICK)
	shape.shape = col
	shape.position.y = EnvPanels.DOOR_HEIGHT * 0.5
	body.add_child(shape)
	body.rotation.y = yaw
	body.position = closed
	parent.add_child(body)
	var made := {"door": panel, "body": body, "closed": closed, "dir": dir, "tangent": tangent, "outward": outward, "at": Vector3(pos.x, 0, pos.y)}
	if kind == "" and DoorMark.wanted(EnvDoors.biome, EnvInterior.theme):
		var mark := DoorMark.build(EnvDoors.biome, dir.y > 0, place.translated_local(Vector3.BACK * EnvPanels.WALL_THICK * 0.5))
		mark.name = "EnvDoorMark%d" % index
		parent.add_child(mark)
		made["mark"] = mark
	var plain: bool = kind == "" and not _factory_shell(EnvDoors.biome, EnvInterior.theme)
	if plain:
		made["plain"] = true
		var rim: MeshInstance3D = DoorGlow.build_rim(EnvDoors.biome)
		rim.name = "EnvDoorRim"
		rim.position = Vector3(0.0, 0.0, 0.14)
		rim.set_meta("keep", true)
		panel.add_child(rim)
		made["rim"] = rim
	return made

## SeatPass moves wrecks a few frames after the room is built. Paint after that.
static func _paint_scrap_later(parent: Node3D) -> void:
	var wait := ScrapPaintPass.new()
	wait.name = "ScrapPaintPass"
	wait.host = parent
	parent.add_child(wait)

class ScrapPaintPass extends Node:
	var host: Node3D

	func _ready() -> void:
		await get_tree().process_frame
		await get_tree().process_frame
		await get_tree().process_frame
		await get_tree().process_frame
		if is_instance_valid(host) and host.is_inside_tree():
			preload("res://scripts/render/env/plant_kit.gd").paint_scrap_robots(host)
		queue_free()
