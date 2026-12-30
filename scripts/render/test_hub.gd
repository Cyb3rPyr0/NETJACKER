extends Node3D
## The workshop between runs: a weapons bench, a parts table and spots for the people who will give quests.

const Props := preload("res://scripts/render/test_prop_models.gd")
const Look := preload("res://scripts/render/test_item_look.gd")
const Art := preload("res://scripts/render/hud/hud_art.gd")

const HOLOGRAM: Shader = preload("res://scripts/render/hub_hologram.gdshader")

const ROOM := Vector2(28.0, 20.0)
const SPAWN := Vector3(0.0, 0.0, 1.5)
const FLOOR_LIFT := 0.02

## Collision size of each model, width by depth.
const SOLID: Dictionary = {
	"weapons": Vector2(4.4, 1.2), "parts": Vector2(4.4, 1.4),
	"fixer": Vector2(3.6, 2.4), "handler": Vector2(3.6, 2.4), "scout": Vector2(3.5, 2.4), "gantry": Vector2(3.6, 2.2),
	"shelf": Vector2(2.9, 0.8), "lockers": Vector2(2.4, 0.7), "power": Vector2(2.0, 1.1), "crates": Vector2(2.1, 1.0),
	"drums": Vector2(1.4, 1.3), "chest": Vector2(1.3, 0.7), "chest2": Vector2(1.1, 0.65), "pipes": Vector2(1.9, 1.1),
	"scrapbin": Vector2(1.9, 1.1), "pylon": Vector2(0.9, 0.9), "lamp": Vector2(0.5, 0.5), "welder": Vector2(1.1, 0.7),
	"bins": Vector2(3.0, 0.8), "lathe": Vector2(2.4, 0.9),
}
const WARM := Color(1.0, 0.66, 0.3)
const COOL := Color(0.35, 0.82, 1.0)
const ROSE := Color(1.0, 0.3, 0.65)
const LIME := Color(0.45, 1.0, 0.55)

## How far from the edge of a station it can be used.
const REACH := 1.1
## Everything the player can use.
const STATIONS: Array[Dictionary] = [
	{"model": "weapons", "name": "Weapons Bench", "verb": "USE", "at": Vector2(-6.4, -9.2), "bay": "bay-w", "bay_at": 1.0, "text": 1.95, "light": WARM},
	{"model": "parts", "name": "Parts Table", "verb": "USE", "at": Vector2(6.4, -9.1), "bay": "bay-p", "bay_at": 1.0, "text": 1.95, "light": COOL},
	{"model": "fixer", "name": "Fixer", "verb": "TALK", "at": Vector2(-10.2, -3.4), "bay": "bay-f", "bay_at": 0.8, "text": 2.3, "light": ROSE},
	{"model": "handler", "name": "Handler", "verb": "TALK", "at": Vector2(10.2, -3.4), "bay": "bay-h", "bay_at": 0.8, "text": 2.3, "light": COOL},
	{"model": "scout", "name": "Scout", "verb": "TALK", "at": Vector2(-7.0, 3.4), "bay": "bay-s", "bay_at": 0.8, "text": 2.3, "light": LIME},
]
## [model, x, z, turn in degrees].
const DECOR: Array = [
	["pylon", -2.2, -9.4, 0.0], ["pylon", 2.2, -9.4, 0.0],
	["shelf", -11.6, -9.5, 0.0], ["chest", -11.0, -8.3, 10.0], ["drums", -13.1, -7.6, 20.0],
	["lockers", 11.8, -9.55, 0.0], ["chest2", 10.2, -8.4, -15.0], ["crates", 12.6, -7.6, -10.0],
	["gantry", 7.0, 3.4, 0.0], ["welder", 10.4, 3.0, -30.0], ["chest", 10.5, 5.0, -15.0],
	["lathe", -13.4, 1.6, 90.0], ["scrapbin", -13.2, 5.0, 90.0], ["pipes", -13.2, 7.6, 90.0],
	["power", 13.3, 1.4, -90.0], ["shelf", 13.5, 4.8, -90.0], ["drums", 13.0, 7.6, 0.0],
	["lamp", -3.2, -1.2, 30.0], ["lamp", 3.2, -1.2, -30.0],
	["bins", -5.0, 9.4, 180.0], ["bins", 5.0, 9.4, 180.0], ["chest2", 0.0, 9.5, 180.0],
	["crates", -10.4, 9.2, 180.0], ["scrapbin", 10.2, 9.2, 180.0],
]
## Weapons on show at the bench: [id, place, size].
const GUNS: Array = [
	["ak47", Vector3(-0.7, 2.12, -0.28), 1.0], ["shotgun", Vector3(0.7, 2.12, -0.28), 1.0],
	["energy_blade", Vector3(-0.7, 1.58, -0.28), 1.0], ["katana", Vector3(0.7, 1.58, -0.28), 1.0],
	["rifle", Vector3(0.0, 1.4, 0.15), 1.2],
]
const PARTS: Array = [
	["scanner_dome", Vector3(-1.35, 1.55, 0.15), 0.8], ["bulwark_plating", Vector3(0.0, 1.6, 0.2), 0.9],
	["magnet_grips", Vector3(1.35, 1.5, 0.15), 0.8],
]

var _floaters: Array[Dictionary] = []
var _time := 0.0

## Furnishes the room and returns its stations as stands.
func build(room: Node3D) -> Array[Dictionary]:
	_flat("lane", Vector2.ZERO)
	_sign("FLOOR 1", Vector3(0.0, 2.7, -ROOM.y * 0.5 + 0.5), Art.GOLD, 0.011)
	EnvLights.extra(room, Vector3(0.0, 2.0, -ROOM.y * 0.5 + 1.2), ROSE, 1.6, 4.5)
	EnvLights.extra(room, SPAWN + Vector3.UP * 2.0, Color(0.85, 0.8, 1.0), 1.2, 4.5)
	var stands: Array[Dictionary] = []
	for station in STATIONS:
		var at: Vector2 = station.at
		_flat(station.bay, at + Vector2(0, station.bay_at))
		var model := _put(station.model, at, 0.0)
		var ghost := model.find_child("ghost", true, false) as MeshInstance3D
		if ghost != null:
			var paint := ShaderMaterial.new()
			paint.shader = HOLOGRAM
			paint.set_shader_parameter("tint", station.light)
			ghost.material_override = paint
			_float(ghost, 0.05, 0.4)
			var mark := Props.hub("mark")
			mark.position = ghost.position + Vector3.UP * 2.55
			model.add_child(mark)
			_float(mark, 0.12, 0.0, 2.0)
		if station.model == "weapons":
			for i in GUNS.size():
				_show(model, "weapon", GUNS[i], i == GUNS.size() - 1)
		elif station.model == "parts":
			for part in PARTS:
				_show(model, "chip", part, true)
		var here := Vector3(at.x, 0.0, at.y)
		var text := _sign(str(station.name).to_upper(), here + Vector3(0, FLOOR_LIFT + 0.03, station.text), station.light, 0.0085)
		text.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		text.rotation.x = -PI * 0.5
		EnvLights.extra(room, here + Vector3(0, 2.2, 1.4), station.light, 2.0, 5.5)
		var spot := Node3D.new()
		spot.name = "Spot_" + str(station.model)
		spot.position = here
		add_child(spot)
		stands.append({"kind": "hub", "node": spot, "reach": REACH, "half": SOLID[station.model] * 0.5, "name": station.name, "verb": station.verb})
	_flat("bay-g", Vector2(7.0, 4.0))
	EnvLights.extra(room, Vector3(7.0, 2.2, 4.8), WARM, 1.8, 5.0)
	for item in DECOR:
		_put(item[0], Vector2(item[1], item[2]), item[3])
		if item[0] == "lamp":
			EnvLights.extra(room, Vector3(item[1], 2.0, item[2] + 0.6), WARM, 1.5, 4.5)
	return stands

func _put(stem: String, at: Vector2, turn: float) -> Node3D:
	var model := Props.hub(stem)
	model.position = Vector3(at.x, 0.0, at.y)
	model.rotation.y = deg_to_rad(turn)
	add_child(model)
	var solid: Vector2 = SOLID[stem]
	EnvWalls.box(self, model.position + Vector3.UP * 0.6, Vector3(solid.x, 1.2, solid.y), model.rotation.y)
	return model

func _flat(stem: String, at: Vector2) -> void:
	var model := Props.hub(stem)
	model.position = Vector3(at.x, FLOOR_LIFT, at.y)
	add_child(model)
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _show(model: Node3D, kind: String, item: Array, floats: bool) -> void:
	var look := Look.build(kind, item[0])
	look.position = item[1]
	look.scale = Vector3.ONE * float(item[2])
	model.add_child(look)
	if floats:
		_float(look, 0.05, 0.5)

func _float(node: Node3D, rise: float, sway: float, spin: float = 0.0) -> void:
	node.set_meta("keep", true)
	for mesh: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false) + ([node] if node is MeshInstance3D else []):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_floaters.append({"node": node, "y": node.position.y, "rise": rise, "sway": sway, "spin": spin, "phase": _floaters.size() * 1.7})

func _sign(text: String, at: Vector3, colour: Color, size: float) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.font = Art.FONT_SLANT
	label.font_size = 64
	label.pixel_size = size
	label.modulate = colour
	label.outline_modulate = Art.INK
	label.outline_size = 14
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position = at
	add_child(label)
	return label

func _process(delta: float) -> void:
	_time += delta
	for f in _floaters:
		var node: Node3D = f.node
		var t: float = _time + f.phase
		node.position.y = f.y + sin(t * 2.0) * f.rise
		node.rotation.y = sin(t * 0.9) * f.sway + t * f.spin
