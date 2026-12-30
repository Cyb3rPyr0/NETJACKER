extends Object
## Floor pickups and implant chips as small 3D icons, tipped so the camera sees the front.

const Toon := preload("res://scripts/render/test_toon.gd")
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
	"battery": preload("res://assets/models/pickups/battery.glb"),
	"ammo": preload("res://assets/models/pickups/ammo.glb"),
	"shield": preload("res://assets/models/pickups/shield.glb"),
}
## Height of each model's middle, where it is not a heart's.
const MIDDLES: Dictionary = {"container": 0.18, "key": 0.04, "battery": 0.2, "ammo": 0.16, "shield": 0.2}
## The key lies flat in its file, bow to the back.
const KEY_TURN := Vector3(deg_to_rad(50.0), deg_to_rad(-40.0), 0.0)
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

static func build(kind: String) -> Node3D:
	var tones: Dictionary = TONES.duplicate()
	tones["heart"] = PINK if kind == "module" else HEART
	var model: Node3D = (MODELS[kind] as PackedScene).instantiate() as Node3D
	Toon.paint(model, BRIGHTEN, 0.006, tones)
	model.position.y = -float(MIDDLES.get(kind, 0.1)) * SIZE
	if kind == "key":
		model.rotation.y = KEY_TURN.y
		return _tipped(model, SIZE, KEY_TURN.x)
	return _tipped(model, SIZE, TILT)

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

static func _tipped(model: Node3D, size: float, tilt: float) -> Node3D:
	model.scale = Vector3.ONE * size
	var tip := Node3D.new()
	tip.rotation.x = tilt
	tip.add_child(model)
	var holder := Node3D.new()
	holder.add_child(tip)
	return holder
