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
## Upgrade parts also have a file in data/parts/ for their plain stat changes and description.
const PARTS: Dictionary = {
	"core": {"frame": {"name": "Frame chassis", "effects": {}}},
	"chest": {
		"frame": {"name": "Frame chest", "effects": {}},
		"furnace_core": {"name": "Furnace Core", "effects": {"burn": 1.0}, "tones": {"shell": ["3a2823", "523931", "6a4a40", "7d574b"], "plate": ["1f1a1a", "2d2525", "3a3030", "443838"], "trim": ["5c3113", "83461c", "a85a24", "c66a2a"], "cyan": ["ff7a1a", "ff7a1a", "ff7a1a", "ff7a1a"]}},
		"bulwark_plating": {"name": "Bulwark Plating", "effects": {"heart": true}, "tones": {"shell": ["213149", "2e4668", "3c5a86", "466a9e"], "plate": ["171f2f", "202d43", "2a3a56", "314465"], "trim": ["6e5823", "9c7c31", "c8a040", "ecbc4b"], "cyan": ["6ac8ff", "6ac8ff", "6ac8ff", "6ac8ff"]}},
	},
	"head": {
		"frame": {"name": "Frame head", "effects": {}},
		"scanner_dome": {"name": "Scanner Dome", "effects": {"map": true}, "tones": {"shell": ["696e70", "959c9f", "c0c8cc", "e2ecf0"], "plate": ["1f282c", "2d393e", "3a4a50", "44575e"], "trim": ["0f4b46", "156b63", "1c8a80", "21a297"], "cyan": ["30f0c8", "30f0c8", "30f0c8", "30f0c8"]}},
		"hound_head": {"name": "Hound Head", "effects": {"hunt": true}, "tones": {"shell": ["4b311c", "6b4628", "8a5a34", "a26a3d"], "plate": ["1f1917", "2d2320", "3a2e2a", "443631"], "trim": ["6e583d", "9c7c57", "c8a070", "ecbc84"], "cyan": ["ff3a4a", "ff3a4a", "ff3a4a", "ff3a4a"]}},
	},
	"eyes": {"frame": {"name": "Frame optics", "effects": {}}},
	"hat": {
		"antenna_dish": {"name": "Antenna Dish", "effects": {}, "tones": {"shell": ["6e7074", "9c9fa5", "c8ccd4", "ecf0fa"], "plate": ["282931", "393b46", "4a4c5a", "57596a"], "trim": ["691f4f", "952d70", "c03a90", "e244a9"], "cyan": ["ff5ac8", "ff5ac8", "ff5ac8", "ff5ac8"]}},
		"kabuto_helmet": {"name": "Kabuto Helmet", "effects": {"floor_shield": true}, "tones": {"shell": ["4b0f13", "6b151c", "8a1c24", "a2212a"], "plate": ["17131a", "201c25", "2a2430", "312a38"], "trim": ["72581a", "a27c25", "d0a030", "f5bc38"], "cyan": ["ffb040", "ffb040", "ffb040", "ffb040"]}},
	},
	"arms": {
		"frame": {"name": "Frame arms", "effects": {}},
		"gorilla_arms": {"name": "Gorilla Arms", "effects": {"melee": 1.6}, "tones": {"shell": ["3a3134", "52464a", "6a5a60", "7d6a71"], "plate": ["1f1b1e", "2d272b", "3a3238", "443b42"], "trim": ["692317", "953120", "c0402a", "e24b31"], "cyan": ["ff6a3a", "ff6a3a", "ff6a3a", "ff6a3a"]}},
		"gyro_arms": {"name": "Gyro Arms", "effects": {"spread": 0.5}, "tones": {"shell": ["656970", "8f959f", "b8c0cc", "d9e2f0"], "plate": ["1f2530", "2d3544", "3a4458", "445067"], "trim": ["17426e", "205d9c", "2a78c8", "318dec"], "cyan": ["4aa8ff", "4aa8ff", "4aa8ff", "4aa8ff"]}},
	},
	"hands": {
		"frame": {"name": "Frame hands", "effects": {}},
		"magnet_grips": {"name": "Magnet Grips", "effects": {"magnet": 7.0}, "tones": {"shell": ["601719", "892023", "b02a2e", "cf3136"], "plate": ["1f2127", "2d2e38", "3a3c48", "444654"], "trim": ["6e7075", "9c9fa6", "c8ccd6", "ecf0fc"], "cyan": ["ff5a4a", "ff5a4a", "ff5a4a", "ff5a4a"]}},
		"trigger_fingers": {"name": "Trigger Fingers", "effects": {}, "tones": {"shell": ["433154", "5f4678", "7a5a9a", "8f6ab5"], "plate": ["281f34", "392d4a", "4a3a60", "574471"], "trim": ["7b6011", "ae8918", "e0b020", "ffcf25"], "cyan": ["ffd23a", "ffd23a", "ffd23a", "ffd23a"]}},
	},
	"legs": {
		"frame": {"name": "Frame legs", "effects": {}},
		"mantis_legs": {"name": "Mantis Legs", "effects": {}, "tones": {"shell": ["294b1f", "3b6b2d", "4c8a3a", "59a244"], "plate": ["181f1a", "222d25", "2c3a30", "334438"], "trim": ["656e23", "8f9c31", "b8c840", "d9ec4b"], "cyan": ["8cff4a", "8cff4a", "8cff4a", "8cff4a"]}},
		"piston_legs": {"name": "Piston Legs", "effects": {"shockwave": 2.0}, "tones": {"shell": ["694b0f", "956b15", "c08a1c", "e2a221"], "plate": ["1c1c22", "282830", "34343e", "3d3d49"], "trim": ["31333a", "464952", "5a5e6a", "6a6e7d"], "cyan": ["ffc040", "ffc040", "ffc040", "ffc040"]}},
	},
	"feet": {
		"frame": {"name": "Frame feet", "effects": {}},
		"thruster_boots": {"name": "Thruster Boots", "effects": {}, "tones": {"shell": ["6b6e74", "989ca5", "c4c8d4", "e7ecfa"], "plate": ["1f232c", "2d313e", "3a4050", "444b5e"], "trim": ["7b380f", "ae4f15", "e0661c", "ff7821"], "cyan": ["ff8a2a", "ff8a2a", "ff8a2a", "ff8a2a"]}},
		"mag_boots": {"name": "Mag Boots", "effects": {"steady": true}, "tones": {"shell": ["281f42", "392d5d", "4a3a78", "57448d"], "plate": ["191727", "232038", "2e2a48", "363154"], "trim": ["4b3a72", "6b52a2", "8a6ad0", "a27df5"], "cyan": ["b47cff", "b47cff", "b47cff", "b47cff"]}},
	},
}

## Dark, mid, light and highlight per material. A part may bring its own "tones".
const TONES: Dictionary = {
	"shell": ["383a48", "54566a", "707284", "8a8c9e"],
	"plate": ["2c2d3a", "43455a", "5c5e74", "74768c"],
	"frame": ["14141c", "20202c", "2e2e3e", "3e3e50"],
	"steel": ["30323c", "484a58", "626472", "7a7c8a"],
	"black": ["050508", "0a0a10", "101018", "16161e"],
	"trim": ["1a4a5a", "24687e", "2e88a4", "3aa4c0"],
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
