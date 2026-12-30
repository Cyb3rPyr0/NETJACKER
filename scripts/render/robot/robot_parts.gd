extends RefCounted
## Every interchangeable robot part. A part's model is assets/models/robot/<slot>/<id>.glb,
## modelled in the rest pose of the shared rig with each mesh named for the bone it rides.
## Paired slots hold both sides in one model and can be fitted one side at a time.

const Paint := preload("res://scripts/render/paint.gd")

## "core" is the chassis every other part hangs on. "hat" may stay empty.
const SLOTS: Array[String] = ["core", "chest", "head", "eyes", "hat", "arms", "hands", "legs", "feet"]
const PAIRED: Array[String] = ["arms", "hands", "legs", "feet"]

## The bare frame, before any upgrades.
const FRAME: Dictionary = {
	"core": "frame", "chest": "frame", "head": "frame", "eyes": "frame", "hat": "",
	"arms": "frame", "hands": "frame", "legs": "frame", "feet": "frame",
}

## Per slot, each part's name and any effects it gives. Empty effects do nothing.
## "stab" adds damage to the close-range shove. "bulk" adds metres to how far out the body can be hit.
## "snacks" swaps the shove for thrown snacks of that damage.
## Basic mods: "grace" adds seconds of safety after a hit, "pulse" scales pulse damage, "reload" scales
## reload time, "salvage" is the chance of extra scrap on a kill, "glide" scales dodge speed, "ram" adds dodge damage.
## Upgrade parts also have a file in data/parts/ for their plain stat changes and description.
const PARTS: Dictionary = {
	"core": {"frame": {"name": "Frame chassis", "effects": {}}},
	"chest": {
		"frame": {"name": "Frame chest", "effects": {}},
		"furnace_core": {"name": "Furnace Core", "effects": {"burn": 1.0}},
		"bulwark_plating": {"name": "Bulwark Plating", "effects": {"heart": true}},
		"vending_machine": {"name": "Vending Machine", "effects": {"snacks": 2.5}},
		"capacitor_chest": {"name": "Capacitor Chest", "effects": {"pulse": 1.2}},
		"medic_vest": {"name": "Medic Vest", "effects": {}},
	},
	"head": {
		"frame": {"name": "Frame head", "effects": {}},
		"scanner_dome": {"name": "Scanner Dome", "effects": {"map": true}},
		"hound_head": {"name": "Hound Head", "effects": {"hunt": true}},
		"marksman_head": {"name": "Marksman Head", "effects": {}},
		"broker_head": {"name": "Broker Head", "effects": {}},
	},
	"eyes": {"frame": {"name": "Frame optics", "effects": {}}},
	"hat": {
		"antenna_dish": {"name": "Antenna Dish", "effects": {}},
		"kabuto_helmet": {"name": "Kabuto Helmet", "effects": {"floor_shield": true}},
		"hard_hat": {"name": "Hard Hat", "effects": {"grace": 0.5}},
		"relay_mast": {"name": "Relay Mast", "effects": {}},
	},
	"arms": {
		"frame": {"name": "Frame arms", "effects": {}},
		"gorilla_arms": {"name": "Gorilla Arms", "effects": {"melee": 1.6}},
		"gyro_arms": {"name": "Gyro Arms", "effects": {"spread": 0.5}},
		"brawler_arms": {"name": "Brawler Arms", "effects": {"melee": 1.2}},
		"loader_arms": {"name": "Loader Arms", "effects": {"reload": 0.88}},
	},
	"hands": {
		"frame": {"name": "Frame hands", "effects": {}},
		"magnet_grips": {"name": "Magnet Grips", "effects": {"magnet": 7.0}},
		"trigger_fingers": {"name": "Trigger Fingers", "effects": {}},
		"nimble_hands": {"name": "Nimble Hands", "effects": {}},
		"salvager_claws": {"name": "Salvager Claws", "effects": {"salvage": 0.1}},
	},
	"legs": {
		"frame": {"name": "Frame legs", "effects": {}},
		"mantis_legs": {"name": "Mantis Legs", "effects": {}},
		"piston_legs": {"name": "Piston Legs", "effects": {"shockwave": 2.0}},
		"spider_legs": {"name": "Spider Legs", "effects": {"stab": 2.0, "bulk": 0.4}},
		"runner_legs": {"name": "Runner Legs", "effects": {}},
		"spring_legs": {"name": "Spring Legs", "effects": {}},
	},
	"feet": {
		"frame": {"name": "Frame feet", "effects": {}},
		"thruster_boots": {"name": "Thruster Boots", "effects": {}},
		"mag_boots": {"name": "Mag Boots", "effects": {"steady": true}},
		"glide_skates": {"name": "Glide Skates", "effects": {"glide": 1.15}},
		"shock_boots": {"name": "Shock Boots", "effects": {"ram": 1.0}},
	},
}

## Dark, mid, light and highlight per material. Every part wears J4ck's own colours.
const TONES: Dictionary = {
	"shell": ["383a48", "54566a", "707284", "8a8c9e"],
	"plate": ["2c2d3a", "43455a", "5c5e74", "74768c"],
	"frame": ["14141c", "20202c", "2e2e3e", "3e3e50"],
	"steel": ["30323c", "484a58", "626472", "7a7c8a"],
	"black": ["050508", "0a0a10", "101018", "16161e"],
	"trim": ["14141c", "20202c", "2e2e3e", "3e3e50"],
	"cyan": ["1fb8da", "1fb8da", "1fb8da", "1fb8da"],
}

static func has(slot: String, id: String) -> bool:
	return PARTS.get(slot, {}).has(id)

static func info(slot: String, id: String) -> Dictionary:
	return PARTS.get(slot, {}).get(id, {})

static func path(slot: String, id: String) -> String:
	return "res://assets/models/robot/%s/%s.glb" % [slot, id]

## The slot an upgrade part belongs to, or "" when `id` is no part.
static func slot_of(id: String) -> String:
	if id == "frame":
		return ""
	for slot: String in PARTS:
		if PARTS[slot].has(id):
			return slot
	return ""

static func tones(slot: String, id: String) -> Dictionary:
	return Paint.body(TONES.merged(info(slot, id).get("tones", {}), true))

## What is worn after fitting these chips in order: the latest part in each slot shows.
static func worn(chips: Array) -> Dictionary:
	var out := {}
	for chip in chips:
		var slot := str(chip.get("part_slot"))
		if slot != "":
			out[slot] = str(chip.get("id"))
	return out
