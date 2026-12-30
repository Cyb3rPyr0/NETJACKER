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
const PARTS: Dictionary = {
	"core": {"frame": {"name": "Frame chassis", "effects": {}}},
	"chest": {"frame": {"name": "Frame chest", "effects": {}}},
	"head": {"frame": {"name": "Frame head", "effects": {}}},
	"eyes": {"frame": {"name": "Frame optics", "effects": {}}},
	"hat": {},
	"arms": {"frame": {"name": "Frame arms", "effects": {}}},
	"hands": {"frame": {"name": "Frame hands", "effects": {}}},
	"legs": {"frame": {"name": "Frame legs", "effects": {}}},
	"feet": {"frame": {"name": "Frame feet", "effects": {}}},
}

## Dark, mid, light and highlight per material. A part may bring its own "tones".
const TONES: Dictionary = {
	"shell": ["3e4050", "5e6074", "808296", "a0a2b4"],
	"plate": ["2c2d3a", "43455a", "5c5e74", "74768c"],
	"frame": ["14141c", "20202c", "2e2e3e", "3e3e50"],
	"steel": ["3a3c48", "585a68", "7a7c8a", "9a9ca8"],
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
