extends RefCounted
## A robot part shown on its own, for pickups and menus.

const Parts := preload("res://scripts/render/robot/robot_parts.gd")
const Toon := preload("res://scripts/render/test_toon.gd")
## Longest side of a shown part, in metres.
const SIZE := 1.05
## How each slot is turned toward the viewer, in degrees.
const TURNS := {
	"head": Vector3(10, 25, 0), "hat": Vector3(12, 20, 0), "chest": Vector3(8, 25, 0),
	"arms": Vector3(0, 20, 55), "hands": Vector3(50, 0, 20), "legs": Vector3(5, 30, 0), "feet": Vector3(22, 40, 0),
}

## Parts that read better from their own angle.
const OWN_TURNS := {"spider_legs": Vector3(38, 25, 0)}

static var _built := {}

static func has(id: String) -> bool:
	return Parts.slot_of(id) != ""

## The part centred on the origin. `tip` leans it back for a camera above.
static func build(id: String, tip: float = 0.0) -> Node3D:
	return build_in(Parts.slot_of(id), id, tip)

## As `build`, for parts that share an id across slots, such as the frame.
static func build_in(slot: String, id: String, tip: float = 0.0) -> Node3D:
	var key := slot + "/" + id
	if not _built.has(key):
		_built[key] = _make(slot, id)
	var made: Dictionary = _built[key]
	var holder := Node3D.new()
	var lean := Node3D.new()
	lean.rotation.x = tip
	holder.add_child(lean)
	var body := MeshInstance3D.new()
	body.mesh = made.mesh
	body.layers = Toon.DRAW_LAYER
	body.set_surface_override_material(0, Toon.many(made.keys, 1.1, 0.012, Parts.tones(slot, id)))
	var turn: Vector3 = OWN_TURNS.get(id, TURNS.get(slot, Vector3.ZERO))
	body.rotation = turn * (PI / 180.0)
	lean.add_child(body)
	return holder

static func _make(slot: String, id: String) -> Dictionary:
	var scene: Node = (load(Parts.path(slot, id)) as PackedScene).instantiate()
	var pieces: Array = []
	for node in scene.find_children("*", "MeshInstance3D", true, false):
		var piece := node as MeshInstance3D
		var label := str(piece.name)
		# One of a pair is enough, except for legs and feet.
		if slot in ["arms", "hands"] and (label.ends_with("_R") or label.ends_with(".R")):
			continue
		pieces.append(piece)
	var box := AABB()
	for i in pieces.size():
		var part: AABB = pieces[i].transform * pieces[i].mesh.get_aabb()
		box = part if i == 0 else box.merge(part)
	var size := SIZE / maxf(box.get_longest_axis_size(), 0.01)
	var fit := Transform3D(Basis.from_scale(Vector3.ONE * size), -box.get_center() * size)
	var keys: Array[String] = []
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var picks := PackedVector2Array()
	var index := PackedInt32Array()
	var ink := PackedColorArray()
	for piece: MeshInstance3D in pieces:
		var at: Transform3D = fit * piece.transform
		for s in piece.mesh.get_surface_count():
			var key: String = piece.mesh.surface_get_material(s).resource_name
			if not key in keys:
				keys.append(key)
			var arrays := piece.mesh.surface_get_arrays(s)
			var base := points.size()
			var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var n: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
			var pick := Vector2(keys.find(key) + 0.25, 0.0)
			var edge := Color(0, 0.0 if key in Toon.LIT else 1.0, 1.0)
			for k in v.size():
				ink.append(edge)
				points.append(at * v[k])
				normals.append(n[k])
				picks.append(pick)
			for k: int in arrays[Mesh.ARRAY_INDEX]:
				index.append(base + k)
	scene.free()
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = points
	out[Mesh.ARRAY_NORMAL] = normals
	out[Mesh.ARRAY_TEX_UV] = picks
	out[Mesh.ARRAY_INDEX] = index
	out[Mesh.ARRAY_COLOR] = ink
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out)
	return {"mesh": mesh, "keys": keys}
