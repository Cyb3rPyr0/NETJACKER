extends "res://scripts/render/test_hub.gd"
## The two rooms off the hideout: the archive of finished runs and the armoury's firing range.
## Each floor is painted to match in assets/textures/<room>-floor.webp.

const Records := preload("res://scripts/autoload/run_records.gd")
const Hologram := preload("res://scripts/render/robot/hologram.gd")
const Dummy := preload("res://scripts/render/training_dummy.gd")

const VIOLET := Color(0.68, 0.45, 1.0)
const EMBER := Color(1.0, 0.55, 0.2)
const ROOMS: Dictionary = {
	"archive": {
		"title": "ARCHIVE", "prompt": "USE THE TERMINAL TO BROWSE YOUR RUNS", "light": VIOLET,
		"outline": [Vector2(-11, -5), Vector2(-8, -8), Vector2(8, -8), Vector2(11, -5), Vector2(11, 5), Vector2(8, 8), Vector2(-8, 8), Vector2(-11, 5)],
		"door": Vector2(-11, 1.5), "dir": Vector2i(-1, 0),
		"solid": {"pad": Vector2(2.1, 2.1), "terminal": Vector2(3.0, 1.4), "core": Vector2(2.2, 2.2), "stack": Vector2(2.6, 0.9),
			"pylon": Vector2(0.7, 0.7), "bench": Vector2(2.4, 0.7), "crates": Vector2(1.7, 1.0), "desk": Vector2(2.2, 1.0)},
		"decor": [["core", 7.2, 3.6, 0.0], ["stack", -5.6, -7.45, 0.0], ["stack", 5.6, -7.45, 0.0], ["desk", 10.3, -0.6, -90.0],
			["stack", 10.45, -3.4, -90.0], ["crates", -9.0, -5.6, 45.0], ["pylon", -10.4, -0.4, 0.0], ["pylon", -10.4, 3.4, 0.0],
			["bench", -4.5, 6.6, 180.0], ["bench", 2.5, 6.9, 180.0], ["crates", -7.6, 6.6, -20.0], ["pylon", 8.9, -5.6, 0.0],
			["pylon", 4.6, 7.2, 0.0]],
		"glows": {"core": [VIOLET, 2.0, 7.0], "stack": [COOL, 0.7, 3.5], "desk": [COOL, 1.2, 4.0], "pylon": [COOL, 0.8, 3.0]},
	},
	"armoury": {
		"title": "ARMOURY", "prompt": "PICK A LOADOUT AND TRY IT ON THE DUMMIES", "light": EMBER,
		"outline": [Vector2(-14, -7), Vector2(-12, -9), Vector2(12, -9), Vector2(14, -7), Vector2(14, 7), Vector2(12, 9), Vector2(-12, 9), Vector2(-14, 7)],
		"door": Vector2(14, 3), "dir": Vector2i(1, 0),
		"solid": {"station": Vector2(4.4, 1.5), "cabinet": Vector2(3.0, 0.9), "modrack": Vector2(2.6, 1.0), "ammo": Vector2(1.9, 1.1),
			"barrier": Vector2(2.6, 0.6), "board": Vector2(3.2, 0.6), "target": Vector2(1.3, 0.6), "backstop": Vector2(4.0, 1.0),
			"flood": Vector2(0.6, 0.6), "cells": Vector2(1.6, 0.9)},
		"decor": [["cabinet", -8.5, -8.45, 0.0], ["cabinet", -5.2, -8.45, 0.0], ["board", 1.2, -8.4, 0.0], ["modrack", 5.4, -8.4, 0.0],
			["backstop", -13.4, -4.2, 90.0], ["backstop", -13.4, 0.0, 90.0], ["backstop", -13.4, 4.2, 90.0],
			["target", -1.6, -8.4, 0.0], ["cells", 12.6, -6.6, -45.0], ["ammo", -11.0, 7.9, 10.0], ["ammo", -0.4, 8.2, 0.0],
			["ammo", 9.0, 8.1, -8.0], ["ammo", -2.4, -6.6, -12.0], ["cells", -7.4, 7.0, 0.0], ["target", -7.2, -6.9, 20.0], ["barrier", 4.5, -5.6, 90.0], ["barrier", 4.5, 6.4, 90.0], ["flood", -3.0, 8.4, 180.0],
			["flood", 6.2, 8.4, 180.0], ["cells", 11.6, 7.6, 135.0]],
		"glows": {"cabinet": [EMBER, 1.0, 3.5], "modrack": [COOL, 1.2, 4.0], "board": [EMBER, 1.2, 4.0], "flood": [WARM, 1.8, 7.0],
			"cells": [COOL, 1.0, 3.5]},
	},
}
const PADS: Array[Vector2] = [Vector2(-6.6, -2.6), Vector2(-3.4, -4.8), Vector2(0, -5.5), Vector2(3.4, -4.8), Vector2(6.6, -2.6)]
const TERMINAL := Vector2(0, 1.5)
const STATION := Vector2(9.6, -7.9)
const DUMMIES: Array[Vector2] = [Vector2(0.5, -3.5), Vector2(0.0, 3.8), Vector2(-9.5, -5.0), Vector2(-10.0, 4.6), Vector2(-10.5, -0.2)]
const RAIL := Vector2(-5.0, 0.0)
const RAIL_HALF := 4.5
const RACK: Array = [
	["ak47", Vector3(-1.25, 2.1, -0.35), 0.9], ["shotgun", Vector3(0.0, 2.1, -0.35), 0.9], ["rifle", Vector3(1.25, 2.1, -0.35), 0.9],
	["katana", Vector3(-1.25, 1.55, -0.35), 0.9], ["energy_blade", Vector3(0.0, 1.55, -0.35), 0.9], ["railgun", Vector3(1.25, 1.55, -0.35), 0.9],
]
## Seconds without a hit before the scoreboard closes a streak.
const STREAK_GAP := 3.0

var which := ""
var dummies: Array[Node3D] = []
var blocked: Array[Dictionary] = []
var _shows: Array[Node3D] = []
var _shown: Array[int] = []
var _pad_stands: Array[Dictionary] = []
var _score: Label3D
var _total := 0.0
var _downed := 0
var _streak := 0.0
var _best := 0.0
var _since := 0.0
var _last := 0.0

static func outline(room: String) -> PackedVector2Array:
	return PackedVector2Array(ROOMS[room].outline)

static func doors(room: String) -> Array:
	return [{"position": ROOMS[room].door, "dir": ROOMS[room].dir}]

func build(room: Node3D) -> Array[Dictionary]:
	var plan: Dictionary = ROOMS[which]
	var stands: Array[Dictionary] = []
	var door: Vector2 = plan.door
	var inward := -Vector2(plan.dir)
	_floor_text("WORKSHOP", door + inward * 2.6 + Vector2(0, 1.7), Art.GOLD, 0.007)
	for item in plan.decor:
		var model := _place(item[0], Vector2(item[1], item[2]), item[3])
		_ghost(model, VIOLET if item[0] == "core" else COOL)
		if plan.glows.has(item[0]):
			var g: Array = plan.glows[item[0]]
			EnvLights.extra(room, model.position + model.basis.z * 1.4 + Vector3.UP * 2.2, g[0], g[1], g[2])
		if item[0] == "board":
			_score = _sign("", model.position + Vector3(0, 1.9, 0.08), EMBER, 0.0048)
			_score.billboard = BaseMaterial3D.BILLBOARD_DISABLED
			_score.outline_size = 6
	if which == "archive":
		var desk := _place("terminal", TERMINAL, 0.0)
		_ghost(desk, COOL)
		_floor_text("ARCHIVE", TERMINAL + Vector2(0, 1.45), COOL, 0.0085)
		EnvLights.extra(room, desk.position + Vector3(0, 2.4, 1.2), COOL, 1.4, 6.0)
		stands.append(_stand("archive", "terminal", TERMINAL, "Archive terminal", "BROWSE"))
		for i in PADS.size():
			_place("pad", PADS[i], 0.0)
			var at := Vector3(PADS[i].x, 0, PADS[i].y)
			EnvLights.extra(room, at + Vector3(0, 2.4, 1.0), Color(0.6, 0.75, 1.0), 1.0, 4.0)
			var stand := _stand("showcase", "pad", PADS[i], "", "VIEW")
			stand["pad"] = i
			_pad_stands.append(stand)
			stands.append(stand)
			_shows.append(null)
			_shown.append(-1)
		_refresh()
		Run.records.changed.connect(_refresh)
	else:
		var desk := _place("station", STATION, 0.0)
		for gun in RACK:
			_show(desk, "weapon", gun, false)
		_floor_text("LOADOUT", STATION + Vector2(0, 2.3), EMBER, 0.0085)
		EnvLights.extra(room, desk.position + Vector3(0, 2.2, 1.8), EMBER, 2.0, 6.0)
		EnvLights.extra(room, Vector3(-5, 3, 0), Color(1.0, 0.85, 0.7), 1.6, 9.0)
		EnvLights.extra(room, Vector3(-10, 3, 0), Color(1.0, 0.5, 0.4), 1.2, 7.0)
		stands.append(_stand("armoury", "station", STATION, "Loadout station", "USE"))
		for at in DUMMIES:
			_dummy(room, at, 0.0)
		_dummy(room, RAIL, RAIL_HALF)
		_write_score()
	return stands

func _place(stem: String, at: Vector2, turn: float) -> Node3D:
	var model := Props.later("%s-%s" % [which, stem])
	model.position = Vector3(at.x, 0.0, at.y)
	model.rotation.y = deg_to_rad(turn)
	add_child(model)
	var solid: Vector2 = ROOMS[which].solid[stem]
	EnvWalls.box(self, model.position + Vector3.UP * 0.6, Vector3(solid.x, 1.2, solid.y), model.rotation.y)
	blocked.append({"at": model.position, "radius": minf(solid.x, solid.y) * 0.5})
	return model

func _ghost(model: Node3D, tint: Color) -> void:
	var holo := model.find_child("ghost", true, false) as MeshInstance3D
	if holo == null:
		return
	var paint := ShaderMaterial.new()
	paint.shader = HOLOGRAM
	paint.set_shader_parameter("tint", tint)
	holo.material_override = paint
	_float(holo, 0.06, 0.0, 0.8)

func _floor_text(text: String, at: Vector2, colour: Color, size: float) -> Label3D:
	var label := _sign(text, Vector3(at.x, FLOOR_LIFT + 0.03, at.y), colour, size)
	label.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	label.rotation.x = -PI * 0.5
	return label

func _stand(kind: String, stem: String, at: Vector2, title: String, verb: String) -> Dictionary:
	var spot := Node3D.new()
	spot.position = Vector3(at.x, 0.0, at.y)
	add_child(spot)
	return {"kind": kind, "node": spot, "reach": REACH, "half": ROOMS[which].solid[stem] * 0.5, "name": title, "verb": verb}

# Archive

func _refresh() -> void:
	for i in PADS.size():
		var id: int = Run.records.shown[i]
		if id == _shown[i]:
			continue
		_shown[i] = id
		if _shows[i] != null:
			_shows[i].free()
		var show := Node3D.new()
		show.set_meta("keep", true)
		show.position = Vector3(PADS[i].x, 0, PADS[i].y)
		add_child(show)
		_shows[i] = show
		var record: Dictionary = Run.records.find(id)
		var stand := _pad_stands[i]
		var text := "EMPTY"
		var tint := Color(0.55, 0.62, 0.8)
		if record.is_empty():
			stand.name = "Showcase %d\nChoose a run to put on show." % (i + 1)
			stand.verb = "CHOOSE"
		else:
			tint = Art.GOLD if Records.won(record) else COOL
			var holo := Hologram.new()
			holo.position.y = 0.42
			show.add_child(holo)
			holo.dress(record, tint, float(i))
			text = "RUN %d" % id
			stand.name = "Run %d  %s\n%s, %d kills" % [id, Records.outcome(record), Records.floor_text(record), int(Records.count(record, "kills"))]
			stand.verb = "VIEW"
		var label := _floor_text(text, PADS[i] + Vector2(0, 1.95), tint, 0.0075)
		label.reparent(show, false)
		label.position -= show.position

# Armoury

func _dummy(room: Node3D, at: Vector2, rail: float) -> void:
	var dummy := Dummy.new()
	dummy.rail = rail
	dummy.position = Vector3(at.x, 0, at.y)
	room.add_child(dummy)
	dummy.struck.connect(_on_struck)
	dummies.append(dummy)

func _on_struck(amount: float, downed: bool) -> void:
	if _since - _last > STREAK_GAP:
		_streak = 0.0
	_last = _since
	_streak += amount
	_best = maxf(_best, _streak)
	_total += amount
	if downed:
		_downed += 1
	_write_score()

func _write_score() -> void:
	if _score != null:
		_score.text = "STREAK %d  BEST %d\nTOTAL %d  DOWN %d" % [roundi(_streak), roundi(_best), roundi(_total), _downed]

func _process(delta: float) -> void:
	super(delta)
	_since += delta
	if _streak > 0.0 and _since - _last > STREAK_GAP:
		_streak = 0.0
		_write_score()
