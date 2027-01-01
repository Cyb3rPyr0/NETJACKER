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
## Basic mods: "grace" adds seconds of safety after a hit, "pulse" scales Burst damage, "reload" scales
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
		"coolant_chest": {"name": "Coolant Chest", "effects": {}},
		"riot_plate": {"name": "Riot Plate", "effects": {}},
		"scrap_hopper": {"name": "Scrap Hopper", "effects": {}},
		"drum_chest": {"name": "Drum Chest", "effects": {}},
		"hazard_shell": {"name": "Hazard Shell", "effects": {}},
		"speaker_chest": {"name": "Speaker Chest", "effects": {}},
		"lunchbox": {"name": "Lunchbox", "effects": {}},
		"trauma_plate": {"name": "Trauma Plate", "effects": {}},
		"gyro_chest": {"name": "Gyro Chest", "effects": {}},
		"inflatable_vest": {"name": "Inflatable Vest", "effects": {}, "tones": {"orange": ["3a1406", "6a280c", "9a3c10", "c05818"]}},
	},
	"head": {
		"frame": {"name": "Frame head", "effects": {}},
		"scanner_dome": {"name": "Scanner Dome", "effects": {"map": true}},
		"hound_head": {"name": "Hound Head", "effects": {"hunt": true}},
		"marksman_head": {"name": "Marksman Head", "effects": {}},
		"broker_head": {"name": "Broker Head", "effects": {}},
		"targeting_visor": {"name": "Targeting Visor", "effects": {}},
		"range_finder": {"name": "Range Finder", "effects": {}},
		"boss_sight": {"name": "Boss Sight", "effects": {}},
		"lucky_skull": {"name": "Lucky Skull", "effects": {}},
		"spotter_head": {"name": "Spotter Head", "effects": {}},
		"welding_mask": {"name": "Welding Mask", "effects": {}},
		"radar_fin": {"name": "Radar Fin", "effects": {}},
		"lantern_head": {"name": "Lantern Head", "effects": {}},
		"megaphone": {"name": "Megaphone", "effects": {}},
		"traffic_light": {"name": "Traffic Light", "effects": {}, "tones": {"red": ["6a1018", "c01820", "f02028", "ff6060"], "amber": ["6a4008", "d08010", "f0a018", "ffd060"], "green": ["0c5020", "18a040", "28d058", "70f090"]}},
		"antenna_head": {"name": "Antenna Head", "effects": {}},
	},
	"eyes": {"frame": {"name": "Frame optics", "effects": {}}},
	"hat": {
		"antenna_dish": {"name": "Antenna Dish", "effects": {}},
		"kabuto_helmet": {"name": "Kabuto Helmet", "effects": {"floor_shield": true}},
		"hard_hat": {"name": "Hard Hat", "effects": {"grace": 0.5}},
		"relay_mast": {"name": "Relay Mast", "effects": {}},
		"chef_hat": {"name": "Chef Hat", "effects": {}},
		"propeller_beanie": {"name": "Propeller Beanie", "effects": {}},
		"top_hat": {"name": "Top Hat", "effects": {}},
		"halo": {"name": "Halo", "effects": {}},
		"horns": {"name": "Horns", "effects": {}},
		"mohawk_fin": {"name": "Mohawk Fin", "effects": {}},
		"siren": {"name": "Siren", "effects": {}},
		"satellite_cap": {"name": "Satellite Cap", "effects": {}},
		"bucket": {"name": "Bucket", "effects": {}},
		"umbrella_hat": {"name": "Umbrella Hat", "effects": {}},
		"ronin_hat": {"name": "Ronin Hat", "effects": {}},
		"dunce_cap": {"name": "Dunce Cap", "effects": {}},
		"crown": {"name": "Crown", "effects": {}},
	},
	"arms": {
		"frame": {"name": "Frame arms", "effects": {}},
		"gorilla_arms": {"name": "Gorilla Arms", "effects": {"melee": 1.6}},
		"gyro_arms": {"name": "Gyro Arms", "effects": {"spread": 0.5}},
		"brawler_arms": {"name": "Brawler Arms", "effects": {"melee": 1.2}},
		"loader_arms": {"name": "Loader Arms", "effects": {"reload": 0.88}},
		"crane_arms": {"name": "Crane Arms", "effects": {}},
		"piston_arms": {"name": "Piston Arms", "effects": {}},
		"slim_arms": {"name": "Slim Arms", "effects": {}},
		"welder_arms": {"name": "Welder Arms", "effects": {}},
		"grapple_arms": {"name": "Grapple Arms", "effects": {}},
		"jackhammer_arms": {"name": "Jackhammer Arms", "effects": {}},
		"drum_arms": {"name": "Drum Arms", "effects": {}},
		"brace_arms": {"name": "Brace Arms", "effects": {}},
		"long_arms": {"name": "Long Arms", "effects": {}},
		"balloon_arms": {"name": "Balloon Arms", "effects": {}},
		"ribbon_arms": {"name": "Ribbon Arms", "effects": {}},
	},
	"hands": {
		"frame": {"name": "Frame hands", "effects": {}},
		"magnet_grips": {"name": "Magnet Grips", "effects": {"magnet": 7.0}},
		"trigger_fingers": {"name": "Trigger Fingers", "effects": {}},
		"nimble_hands": {"name": "Nimble Hands", "effects": {}},
		"salvager_claws": {"name": "Salvager Claws", "effects": {"salvage": 0.1}},
		"claw_hands": {"name": "Claw Hands", "effects": {}},
		"steady_grips": {"name": "Steady Grips", "effects": {}},
		"quickdraw_hands": {"name": "Quickdraw Hands", "effects": {}},
		"welder_gloves": {"name": "Welder Gloves", "effects": {}},
		"brass_knuckles": {"name": "Brass Knuckles", "effects": {}, "tones": {"yellow": ["6a5010", "a07818", "d4a020", "f0d060"]}},
		"surgeon_hands": {"name": "Surgeon Hands", "effects": {}},
		"coin_hands": {"name": "Coin Hands", "effects": {}, "tones": {"yellow": ["6a5010", "a07818", "d4a020", "f0d060"]}},
		"snap_hands": {"name": "Snap Hands", "effects": {}},
		"oven_mitts": {"name": "Oven Mitts", "effects": {}},
		"sticky_hands": {"name": "Sticky Hands", "effects": {}},
	},
	"legs": {
		"frame": {"name": "Frame legs", "effects": {}},
		"mantis_legs": {"name": "Mantis Legs", "effects": {}},
		"piston_legs": {"name": "Piston Legs", "effects": {"shockwave": 2.0}},
		"spider_legs": {"name": "Spider Legs", "effects": {"stab": 2.0, "bulk": 0.4}},
		"runner_legs": {"name": "Runner Legs", "effects": {}},
		"spring_legs": {"name": "Spring Legs", "effects": {}},
		"tank_treads": {"name": "Tank Treads", "effects": {}},
		"strider_legs": {"name": "Strider Legs", "effects": {}},
		"hydraulic_legs": {"name": "Hydraulic Legs", "effects": {}},
		"reverse_joints": {"name": "Reverse Joints", "effects": {}},
		"armoured_legs": {"name": "Armoured Legs", "effects": {}},
		"roller_legs": {"name": "Roller Legs", "effects": {}},
		"crab_legs": {"name": "Crab Legs", "effects": {}},
		"hover_legs": {"name": "Hover Legs", "effects": {}},
		"stilts": {"name": "Stilts", "effects": {}},
		"pogo_legs": {"name": "Pogo Legs", "effects": {}},
	},
	"feet": {
		"frame": {"name": "Frame feet", "effects": {}},
		"thruster_boots": {"name": "Thruster Boots", "effects": {}},
		"mag_boots": {"name": "Mag Boots", "effects": {"steady": true}},
		"glide_skates": {"name": "Glide Skates", "effects": {"glide": 1.15}},
		"shock_boots": {"name": "Shock Boots", "effects": {"ram": 1.0}},
		"cleats": {"name": "Cleats", "effects": {}},
		"rocket_heels": {"name": "Rocket Heels", "effects": {}},
		"weighted_boots": {"name": "Weighted Boots", "effects": {}},
		"toe_blades": {"name": "Toe Blades", "effects": {}},
		"spring_soles": {"name": "Spring Soles", "effects": {}},
		"slippers": {"name": "Slippers", "effects": {}, "tones": {"cloth": ["d8d4d6", "ece8ea", "f6f4f5", "ffffff"], "plate": ["d8d4d6", "ece8ea", "f6f4f5", "ffffff"], "trim": ["c8c4c6", "ddd9db", "eeeaec", "f8f6f7"], "magenta": ["c06078", "e08098", "f0a0b0", "ffc8d4"]}},
		"ember_soles": {"name": "Ember Soles", "effects": {}},
		"ice_skates": {"name": "Ice Skates", "effects": {}},
		"tap_shoes": {"name": "Tap Shoes", "effects": {}},
		"flippers": {"name": "Flippers", "effects": {}},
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
	"red": ["8a1820", "c02830", "e04048", "f07070"],
	"amber": ["8a5010", "c07818", "e09828", "f0c060"],
	"green": ["146030", "1e8a48", "2cb060", "60d080"],
	"yellow": ["8a7020", "c0a030", "e0c040", "f0e080"],
	"orange": ["a04010", "d06018", "f08020", "ffb060"],
	"cloth": ["c8c8d0", "e4e4ea", "f4f4f7", "ffffff"],
	"blue": ["163a78", "1e58b0", "2a78d8", "6aa8f0"],
	"magenta": ["6a1858", "a02880", "d040a8", "f080d0"],
	"violet": ["3a2070", "5a38a0", "7a58c8", "b090f0"],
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
