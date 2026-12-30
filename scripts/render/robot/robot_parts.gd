extends RefCounted
## Every interchangeable robot part. A part's model is assets/models/robot/<slot>/<id>.glb,
## modelled in the rest pose of the shared rig with each mesh named for the bone it rides.
## Paired slots hold both sides in one model and can be fitted one side at a time.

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
## Upgrade parts also have a file in data/parts/ for their plain stat changes and description.
const PARTS: Dictionary = {
	"core": {"frame": {"name": "Frame chassis", "effects": {}}},
	"chest": {
		"frame": {"name": "Frame chest", "effects": {}},
		"furnace_core": {"name": "Furnace Core", "effects": {"burn": 1.0}},
		"bulwark_plating": {"name": "Bulwark Plating", "effects": {"heart": true}},
		"vending_machine": {"name": "Vending Machine", "effects": {"snacks": 2.5}},
	},
	"head": {
		"frame": {"name": "Frame head", "effects": {}},
		"scanner_dome": {"name": "Scanner Dome", "effects": {"map": true}},
		"hound_head": {"name": "Hound Head", "effects": {"hunt": true}},
	},
	"eyes": {"frame": {"name": "Frame optics", "effects": {}}},
	"hat": {
		"antenna_dish": {"name": "Antenna Dish", "effects": {}},
		"kabuto_helmet": {"name": "Kabuto Helmet", "effects": {"floor_shield": true}},
	},
	"arms": {
		"frame": {"name": "Frame arms", "effects": {}},
		"gorilla_arms": {"name": "Gorilla Arms", "effects": {"melee": 1.6}},
		"gyro_arms": {"name": "Gyro Arms", "effects": {"spread": 0.5}},
	},
	"hands": {
		"frame": {"name": "Frame hands", "effects": {}},
		"magnet_grips": {"name": "Magnet Grips", "effects": {"magnet": 7.0}},
		"trigger_fingers": {"name": "Trigger Fingers", "effects": {}},
	},
	"legs": {
		"frame": {"name": "Frame legs", "effects": {}},
		"mantis_legs": {"name": "Mantis Legs", "effects": {}},
		"piston_legs": {"name": "Piston Legs", "effects": {"shockwave": 2.0}},
		"spider_legs": {"name": "Spider Legs", "effects": {"stab": 2.0, "bulk": 0.4}},
	},
	"feet": {
		"frame": {"name": "Frame feet", "effects": {}},
		"thruster_boots": {"name": "Thruster Boots", "effects": {}},
		"mag_boots": {"name": "Mag Boots", "effects": {"steady": true}},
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
	return TONES.merged(info(slot, id).get("tones", {}), true)

## What is worn after fitting these chips in order: the latest part in each slot shows.
static func worn(chips: Array) -> Dictionary:
	var out := {}
	for chip in chips:
		var slot := str(chip.get("part_slot"))
		if slot != "":
			out[slot] = str(chip.get("id"))
	return out
