extends Object
## Floor pickups and implant chips as small 3D icons, tipped so the camera sees the front.

const Toon := preload("res://scripts/render/test_toon.gd")
const Idle := preload("res://scripts/render/pickup_idle.gd")
const PlinthDetail := preload("res://scripts/render/test_plinth_detail.gd")
const BRIGHTEN: float = 1.1
const SIZE: float = 2.1
const TILT: float = deg_to_rad(-40.0)

const MODELS: Dictionary = {
	"scrap": preload("res://assets/models/pickups/scrap.glb"),
	"heart": preload("res://assets/models/pickups/heart.glb"),
	"half": preload("res://assets/models/pickups/half-heart.glb"),
	"module": preload("res://assets/models/pickups/health-module.glb"),
	"container": preload("res://assets/models/pickups/heart-container.glb"),
	"key": preload("res://assets/models/pickups/key.glb"),
	"ammo": preload("res://assets/models/pickups/ammo.glb"),
	"data": preload("res://assets/models/pickups/data.glb"),
	"netcoin": preload("res://assets/models/pickups/netcoin.glb"),
	"shield": preload("res://assets/models/pickups/shield.glb"),
}
## Height of each model's middle, where it is not a heart's.
const MIDDLES: Dictionary = {"container": 0.2, "data": 0.0, "key": 0.0, "netcoin": 0.0, "ammo": 0.16, "shield": 0.2}
## The heart that beats inside the canister, and where it hangs.
const CORE: PackedScene = preload("res://assets/models/pickups/container-heart.glb")
const CORE_AT := Vector3(-0.0176, 0.1734, 0.0542)
const PLINTH: PackedScene = preload("res://assets/models/pickups/plinth.glb")

## Implants as microchips, by implant id. They lie flat in the file, face up.
const CHIPS: Dictionary = {
	"surge_coil": preload("res://assets/models/pickups/chip_surge_coil.glb"),
	"wideband_emitter": preload("res://assets/models/pickups/chip_wideband_emitter.glb"),
	"arc_relay": preload("res://assets/models/pickups/chip_arc_relay.glb"),
	"bargain_chip": preload("res://assets/models/pickups/chip_bargain_chip.glb"),
	"cooling_rig": preload("res://assets/models/pickups/chip_cooling_rig.glb"),
	"extended_mag": preload("res://assets/models/pickups/chip_extended_mag.glb"),
	"hot_rounds": preload("res://assets/models/pickups/chip_hot_rounds.glb"),
	"leech_coil": preload("res://assets/models/pickups/chip_leech_coil.glb"),
	"pierce_rounds": preload("res://assets/models/pickups/chip_pierce_rounds.glb"),
	"pulse_coil": preload("res://assets/models/pickups/chip_pulse_coil.glb"),
	"seeker_rounds": preload("res://assets/models/pickups/chip_seeker_rounds.glb"),
	"servo_legs": preload("res://assets/models/pickups/chip_servo_legs.glb"),
	"twin_servos": preload("res://assets/models/pickups/chip_twin_servos.glb"),
	"volt_cell": preload("res://assets/models/pickups/chip_volt_cell.glb"),
}
const CHIP_SIZE: float = 4.6
const CHIP_TILT: float = deg_to_rad(42.0)

const HEART: Array[String] = ["761012", "a81c1c", "ce2a28", "e84e46"]
const PINK: Array[String] = ["780c40", "b41860", "e62882", "ff5aa0"]
## Brighter than the gold of scrap, to match the lit rings of the other chips.
const CHIP_GOLD: Array[String] = ["9a7220", "c08e28", "d8a62c", "e6b93f"]
const TONES: Dictionary = {
	"gun": ["111118", "1e1e28", "2c2c38", "3e3e4c"],
	"metal": ["161522", "232031", "302c41", "423d55"],
	"dark": ["090911", "0e0e19", "151422", "1e1b2d"],
	"empty": ["0a0a10", "100f18", "181622", "22202e"],
	"heartshade": ["4e0a0e", "701012", "941818", "b02422"],
	## Darker than the HUD icon on purpose: the room lights bring it back to the same gold.
	"gold": ["57360c", "805314", "a2701c", "b68b38"],
	"cyan": ["1fb8da", "1fb8da", "1fb8da", "1fb8da"],
	"gunlight": ["242430", "343442", "464656", "5a5a6c"],
	"ink": ["030308", "05050c", "080810", "0b0b14"],
	"polymer": ["12111c", "1b1a28", "262436", "332f47"],
	"orange": ["fba21c", "fba21c", "fba21c", "fba21c"],
	"amber": ["e9972c", "e9972c", "e9972c", "e9972c"],
	"violet": ["a95fd6", "a95fd6", "a95fd6", "a95fd6"],
	"ice": ["78c4dc", "78c4dc", "78c4dc", "78c4dc"],
	"olive": ["849c40", "849c40", "849c40", "849c40"],
	"red": ["d6403a", "d6403a", "d6403a", "d6403a"],
	"green": ["48b060", "48b060", "48b060", "48b060"],
	"lime": ["a8ce40", "a8ce40", "a8ce40", "a8ce40"],
	"magenta": ["ce489c", "ce489c", "ce489c", "ce489c"],
	"teal": ["30a89c", "30a89c", "30a89c", "30a89c"],
	"yellow": ["dcc434", "dcc434", "dcc434", "dcc434"],
	"pink": ["d67094", "d67094", "d67094", "d67094"],
	"blue": ["4870d6", "4870d6", "4870d6", "4870d6"],
}

## The detailed pickups take a thinner ink line and paints of their own.
const FINE: Array[String] = ["scrap", "heart", "half", "key", "container", "data", "netcoin"]
## Tipped less, so the camera sees them as solid objects.
const SOLID_TILT: float = deg_to_rad(-28.0)
const FINE_TONES: Dictionary = {
	"gun": ["16151e", "22212c", "2e2d3a", "3e3c4c"],
	"metal": ["1c1a26", "2a2836", "383546", "48445a"],
	"gunlight": ["2a2834", "3c3a48", "504d5e", "666274"],
	"dark": ["0c0c14", "14131e", "1c1b28", "262434"],
	"empty": ["12111a", "1a1924", "24222f", "2e2b3a"],
	"steel": ["4a4856", "666474", "868494", "a4a2b2"],
	"trace": ["2a0406", "3a0608", "4a0a0c", "5a0e0e"],
	"heartlit": ["ff8a78", "ff8a78", "ff8a78", "ff8a78"],
	"gold": ["6a420e", "966418", "bc8624", "d0a040"],
	"golddark": ["4a2c08", "6e4810", "8e6018", "a47428"],
	"goldlight": ["7a5012", "a8741e", "cc9630", "e0b450"],
	"brassdeep": ["5a3008", "7e4a0e", "9c6014", "b4741c"],
	"brassmid": ["7a440c", "a86614", "c8821c", "dc9a2c"],
	"brassgold": ["94560e", "c47e18", "e09e24", "f0b840"],
	"brasslit": ["b07418", "d89a28", "f0bc40", "fcd468"],
	"brassglow": ["fff0c0", "fff0c0", "fff0c0", "fff0c0"],
	"cyanlit": ["a8f0ff", "a8f0ff", "a8f0ff", "a8f0ff"],
	"heart2": ["8e1618", "c02424", "e63a34", "f4706a"],
	"copper": ["5a2a14", "8a4420", "b0602e", "c87c44"],
	"copperdark": ["3a1a0c", "5a2a14", "74381a", "8a4824"],
	"datadeep": ["1e0c40", "2a1058", "36166e", "421c80"],
	"datadark": ["3a1a80", "4e26a4", "6034c0", "7044d0"],
	"data": ["5a2cc0", "7444e4", "8a5cff", "9c74ff"],
	"data2": ["6a3ad8", "8254f0", "966cff", "a884ff"],
	"datalit": ["9a78f0", "b090ff", "c4a8ff", "d4c0ff"],
	"dataglow": ["e4d4ff", "e4d4ff", "e4d4ff", "e4d4ff"],
	"databeam": ["d0a0ff", "d0a0ff", "d0a0ff", "d0a0ff"],
	"coindeep": ["06281c", "0a3826", "0e4630", "12543a"],
	"coindark": ["0c5a38", "127048", "188656", "1e9a64"],
	"coin": ["12a050", "18b85c", "20cc68", "34dc78"],
	"coinlit": ["5ad898", "70e4a8", "88eeb8", "a0f6c8"],
	"coinglow": ["d8ffe8", "d8ffe8", "d8ffe8", "d8ffe8"],
	"brass": ["5a4416", "846622", "a8882e", "c0a044"],
}

static func build(kind: String) -> Node3D:
	var tones: Dictionary = TONES.duplicate()
	tones["heart"] = PINK if kind == "module" else HEART
	var model: Node3D = (MODELS[kind] as PackedScene).instantiate() as Node3D
	var fine: bool = kind in FINE
	if fine:
		tones.merge(FINE_TONES, true)
	if kind == "data":
		tones["violet"] = FINE_TONES["databeam"]
	if kind == "netcoin":
		tones["green"] = ["f4fff8", "f4fff8", "f4fff8", "f4fff8"]
		tones["lime"] = ["7dffb8", "7dffb8", "7dffb8", "7dffb8"]
	Toon.paint(model, BRIGHTEN, 0.0035 if fine else 0.006, tones)
	model.position.y = -float(MIDDLES.get(kind, 0.1)) * SIZE
	if kind == "key" or kind == "data" or kind == "netcoin":
		return _tipped(model, SIZE * (0.85 if kind == "data" else 1.0), SOLID_TILT, _moving(kind, model))
	if fine:
		var idle := Idle.new()
		idle.beats = kind != "scrap"
		if kind == "container":
			idle.core = CORE.instantiate() as Node3D
			Toon.paint(idle.core, BRIGHTEN, 0.0035, tones)
			idle.core.position = CORE_AT
			model.add_child(idle.core)
		return _tipped(model, SIZE, SOLID_TILT, idle)
	return _tipped(model, SIZE, TILT)

## Sets the loose parts of a key or a data cube moving.
static func _moving(kind: String, model: Node3D) -> Node3D:
	var idle := Idle.new()
	idle.style = kind
	var body := model.find_child("body", true, false) as MeshInstance3D
	var lean := Node3D.new()
	var spinner := Node3D.new()
	model.add_child(lean)
	lean.add_child(spinner)
	var loose := model.find_child("core" if kind == "key" else "bits", true, false) as MeshInstance3D
	body.owner = null
	loose.owner = null
	body.reparent(spinner, false)
	if kind == "key":
		lean.rotation = Vector3(0, -0.25, -0.62)
		loose.reparent(spinner, false)
		idle.pulse(body.get_surface_override_material(0), ["amber", "orange"])
	elif kind == "netcoin":
		loose.reparent(lean, false)
		idle.pulse(body.get_surface_override_material(0), ["green", "lime"])
	else:
		lean.rotation = Vector3(0.22, 0, 0)
		var face := Node3D.new()
		spinner.add_child(face)
		face.rotation.y = -PI / 4.0 + 0.12
		body.reparent(face, false)
		loose.reparent(lean, false)
		idle.pulse(body.get_surface_override_material(0), ["violet"])
	idle.spinner = spinner
	idle.loose = loose
	return idle

static func chip(id: String) -> Node3D:
	var model: Node3D = (CHIPS[id] as PackedScene).instantiate() as Node3D
	var tones: Dictionary = TONES.duplicate()
	tones["gold"] = CHIP_GOLD
	Toon.paint(model, BRIGHTEN, 0.002, tones)
	return _tipped(model, CHIP_SIZE, CHIP_TILT)

## The stand under a shop offer or an item-room choice.
static func plinth(biome: String = "forge") -> Node3D:
	var model: Node3D = PLINTH.instantiate() as Node3D
	Toon.paint(model, BRIGHTEN, 0.009, TONES, 0.004)
	model.add_child(PlinthDetail.build(biome, TONES, BRIGHTEN))
	return model

static func _tipped(model: Node3D, size: float, tilt: float, tip: Node3D = null) -> Node3D:
	model.scale = Vector3.ONE * size
	if tip == null:
		tip = Node3D.new()
	tip.rotation.x = tilt
	tip.add_child(model)
	var holder := Node3D.new()
	holder.add_child(tip)
	return holder
