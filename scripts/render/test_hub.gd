extends Node3D
## The hideout between runs: a weapons bench, an assembly table and spots for the people who will give quests.

const Props := preload("res://scripts/render/test_prop_models.gd")
const Look := preload("res://scripts/render/test_item_look.gd")
const Art := preload("res://scripts/render/hud/hud_art.gd")

const HOLOGRAM: Shader = preload("res://scripts/render/hub_hologram.gdshader")

## The plan is painted to match in assets/textures/hub-floor.webp: garage west, ops east, lounge beyond.
const OUTLINE: Array[Vector2] = [
	Vector2(-3.0, -12.0), Vector2(3.0, -12.0), Vector2(3.0, -9.0), Vector2(10.0, -9.0),
	Vector2(10.0, -5.0), Vector2(15.0, -5.0), Vector2(17.0, -3.0), Vector2(17.0, 5.0),
	Vector2(14.0, 8.0), Vector2(4.0, 8.0), Vector2(2.0, 6.0), Vector2(-11.0, 6.0),
	Vector2(-15.0, 2.0), Vector2(-15.0, -9.0), Vector2(-13.0, -11.0), Vector2(-3.0, -11.0),
]
const GATE := Vector2(0.0, -12.0)
## Doors to the side rooms: room -> {at, dir, title, light}.
const WINGS: Dictionary = {
	"armoury": {"at": Vector2(-15.0, -6.6), "dir": Vector2i(-1, 0), "title": "ARMOURY", "light": Color(1.0, 0.55, 0.2)},
	"archive": {"at": Vector2(17.0, -1.0), "dir": Vector2i(1, 0), "title": "ARCHIVE", "light": Color(0.68, 0.45, 1.0)},
}
const SPAWN := Vector3(0.0, 0.0, -1.0)
const FLOOR_LIFT := 0.02

## Collision size of each model, width by depth.
const SOLID: Dictionary = {
	"weapons": Vector2(4.4, 1.2), "parts": Vector2(4.4, 1.4), "fixer": Vector2(3.6, 2.4), "handler": Vector2(3.6, 2.4),
	"scout": Vector2(3.5, 2.4), "shelf": Vector2(2.9, 0.8), "lockers": Vector2(2.4, 0.7), "power": Vector2(2.0, 1.1),
	"crates": Vector2(2.1, 1.0), "drums": Vector2(1.4, 1.3), "chest": Vector2(1.3, 0.7), "chest2": Vector2(1.1, 0.65),
	"scrapbin": Vector2(1.9, 1.1), "pylon": Vector2(0.9, 0.9), "lamp": Vector2(0.5, 0.5), "welder": Vector2(1.1, 0.7),
	"sofa": Vector2(3.0, 1.0), "table": Vector2(1.6, 0.9), "arcade": Vector2(1.0, 0.9), "vend": Vector2(1.2, 0.9),
	"racks": Vector2(2.4, 0.9), "bike": Vector2(2.8, 1.1), "divider": Vector2(3.0, 0.5), "plant": Vector2(0.8, 0.8),
	"bar": Vector2(3.2, 1.4), "chair": Vector2(1.0, 1.0),
}
const WARM := Color(1.0, 0.66, 0.3)
const COOL := Color(0.35, 0.82, 1.0)
const ROSE := Color(1.0, 0.3, 0.65)
const LIME := Color(0.45, 1.0, 0.55)

## How far from the edge of a station it can be used.
const REACH := 1.1
## Everything the player can use.
const STATIONS: Array[Dictionary] = [
	{"model": "weapons", "name": "Weapons Bench", "verb": "USE", "kind": "bench", "at": Vector2(-8.3, -10.2), "text": 1.95, "light": WARM},
	{"model": "parts", "name": "Assembly Table", "verb": "USE", "kind": "assembly", "at": Vector2(-11.0, -4.0), "text": 1.95, "light": COOL},
	{"model": "handler", "name": "Handler", "verb": "TALK", "at": Vector2(6.5, -7.7), "text": 2.3, "light": COOL},
	{"model": "fixer", "name": "Fixer", "verb": "TALK", "at": Vector2(6.8, -0.8), "text": 2.3, "light": ROSE},
	{"model": "scout", "name": "Scout", "verb": "TALK", "at": Vector2(-9.4, 2.0), "text": 2.3, "light": LIME},
]
## [model, x, z, turn in degrees].
const DECOR: Array = [
	["pylon", -2.3, -11.4, 0.0], ["pylon", 2.3, -11.4, 0.0], ["lockers", -4.5, -10.55, 0.0], ["chest", -11.7, -10.4, 0.0],
	["drums", -13.3, -9.0, 15.0], ["divider", -4.0, -8.4, 90.0], ["chest2", -7.8, -4.3, -8.0],
	["welder", -5.6, -4.6, -60.0], ["scrapbin", -13.6, 0.6, 90.0], ["crates", -13.0, 2.9, 135.0], ["lamp", -5.6, 1.0, -40.0],
	["bike", -2.6, 4.3, -12.0], ["plant", 1.2, 5.4, 0.0], ["racks", 9.45, -7.0, -90.0], ["divider", 6.8, -2.5, 0.0],
	["power", 6.6, 7.35, 180.0], ["plant", 4.8, 7.4, 0.0], ["bar", 12.0, -4.2, 0.0], ["vend", 16.45, 1.0, -90.0],
	["arcade", 16.45, 2.5, -90.0], ["arcade", 16.45, 3.7, -90.0], ["table", 12.8, 3.4, 0.0], ["sofa", 12.8, 5.4, 180.0],
	["chair", 10.6, 3.4, 90.0], ["plant", 9.4, 7.4, 0.0], ["plant", 14.4, -4.4, 0.0],
]
## Light thrown by decor: [colour, energy, reach].
const GLOWS: Dictionary = {
	"lamp": [WARM, 1.5, 4.5], "bar": [ROSE, 1.8, 5.0], "table": [COOL, 1.4, 4.5], "arcade": [ROSE, 0.8, 3.0],
	"vend": [COOL, 0.8, 3.0], "racks": [COOL, 1.0, 3.5], "bike": [WARM, 1.6, 5.0],
}
## Weapons on show at the bench: [id, place, size].
const GUNS: Array = [
	["mac10", Vector3(-0.7, 2.12, -0.28), 1.0], ["ak47", Vector3(0.7, 2.12, -0.28), 1.0],
	["katana", Vector3(-0.7, 1.58, -0.28), 1.0], ["pistol", Vector3(0.7, 1.58, -0.28), 1.0],
	["ak47", Vector3(0.0, 1.4, 0.15), 1.2],
]
const PARTS: Array = [
	["broker_head", Vector3(-1.35, 1.55, 0.15), 0.8], ["capacitor_chest", Vector3(0.0, 1.6, 0.2), 0.9],
	["hard_hat", Vector3(1.35, 1.5, 0.15), 0.8],
]

var _floaters: Array[Dictionary] = []
var _on_show: Array[Dictionary] = []
var _time := 0.0

## Furnishes the room and returns its stations as stands.
func build(room: Node3D) -> Array[Dictionary]:
	_sign("FLOOR 1", Vector3(GATE.x, 2.9, GATE.y + 0.5), Art.GOLD, 0.011)
	EnvLights.extra(room, Vector3(GATE.x, 2.0, GATE.y + 1.5), ROSE, 1.6, 4.5)
	EnvLights.extra(room, Vector3(GATE.x, 2.0, GATE.y + 6.0), ROSE, 1.0, 4.5)
	EnvLights.extra(room, SPAWN + Vector3.UP * 2.0, Color(0.85, 0.8, 1.0), 1.2, 4.5)
	for wing: Dictionary in WINGS.values():
		var at := Vector3(wing.at.x, 0.0, wing.at.y)
		var inward := -Vector3(wing.dir.x, 0.0, wing.dir.y)
		_sign(wing.title, at + inward * 0.6 + Vector3.UP * 3.0, wing.light, 0.01)
		EnvLights.extra(room, at + inward * 1.6 + Vector3.UP * 2.0, wing.light, 1.8, 4.5)
	var stands: Array[Dictionary] = []
	for station in STATIONS:
		var at: Vector2 = station.at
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
		stands.append({"kind": station.get("kind", "hub"), "node": spot, "reach": REACH, "half": SOLID[station.model] * 0.5, "name": station.name, "verb": station.verb})
	for item in DECOR:
		var model := _put(item[0], Vector2(item[1], item[2]), item[3])
		var holo := model.find_child("ghost", true, false) as MeshInstance3D
		if holo != null:
			var paint := ShaderMaterial.new()
			paint.shader = HOLOGRAM
			paint.set_shader_parameter("tint", COOL)
			holo.material_override = paint
			_float(holo, 0.04, 0.0, 0.5)
		if GLOWS.has(item[0]):
			var g: Array = GLOWS[item[0]]
			EnvLights.extra(room, model.position + model.basis.z * 1.0 + Vector3.UP * 2.0, g[0], g[1], g[2])
	return stands

func _put(stem: String, at: Vector2, turn: float) -> Node3D:
	var model := Props.hub(stem)
	model.position = Vector3(at.x, 0.0, at.y)
	model.rotation.y = deg_to_rad(turn)
	add_child(model)
	var solid: Vector2 = SOLID[stem]
	EnvWalls.box(self, model.position + Vector3.UP * 0.6, Vector3(solid.x, 1.2, solid.y), model.rotation.y)
	return model

func _show(model: Node3D, kind: String, item: Array, floats: bool) -> void:
	var holder := Node3D.new()
	holder.set_meta("keep", true)
	holder.position = item[1]
	holder.scale = Vector3.ONE * float(item[2])
	holder.add_child(Look.build(kind, item[0]))
	model.add_child(holder)
	_on_show.append({"holder": holder, "kind": kind, "id": item[0]})
	if floats:
		_float(holder, 0.05, 0.5)

## Redraws what is on show in the colours the player chose.
func repaint() -> void:
	for s in _on_show:
		var holder: Node3D = s.holder
		holder.get_child(0).free()
		var look := Look.build(s.kind, s.id)
		holder.add_child(look)
		for mesh: MeshInstance3D in look.find_children("*", "MeshInstance3D", true, false):
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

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
