extends Object
## Held weapon models and how each one is gripped.
## Model space: grip at the origin, barrel or blade along -Z, top along +Y, in metres.
## Offsets are from the middle of the shoulders: x to the character's left, y up, z forward.

const Toon := preload("res://scripts/render/test_toon.gd")
const MODELS: Dictionary = {
	"pistol": preload("res://assets/models/weapons/pistol.glb"),
	"rifle": preload("res://assets/models/weapons/rifle.glb"),
	"mac10": preload("res://assets/models/weapons/mac10.glb"),
	"ak47": preload("res://assets/models/weapons/ak47.glb"),
	"shotgun": preload("res://assets/models/weapons/shotgun.glb"),
	"katana": preload("res://assets/models/weapons/katana.glb"),
	"revolver": preload("res://assets/models/weapons/revolver.glb"),
	"desert_eagle": preload("res://assets/models/weapons/desert_eagle.glb"),
	"dual_pistols": preload("res://assets/models/weapons/dual_pistols.glb"),
	"dual_mac10s": preload("res://assets/models/weapons/dual_mac10s.glb"),
	"mp5": preload("res://assets/models/weapons/mp5.glb"),
	"battleaxe": preload("res://assets/models/weapons/battleaxe.glb"),
	"beam_saber": preload("res://assets/models/weapons/beam_saber.glb"),
}

## aim / carry: grip offset. carry_turn: pitch, yaw, roll in degrees. chest: torso yaw in degrees,
## negative puts the left shoulder forward so the support hand reaches. support: left hand contact.
## run: one-handed carry while running, which frees the left arm to swing.
## each: the gun in each hand of a pair. The left hand mirrors the right. The pair's own model is for display.
## size / shift: makes the model larger and slides it through the hands.
## back: how far the model reaches behind the grip, when shown as an item.
const HOLDS: Dictionary = {
	"pistol": {
		"muzzle": Vector3(0.0, 0.044, -0.224),
		"aim": Vector3(-0.16, -0.02, 0.42), "chest_aim": 12.0,
		"carry": Vector3(-0.19, -0.20, 0.27), "carry_turn": Vector3(-12.0, 8.0, 0.0), "chest_carry": 0.0,
	},
	"mac10": {
		"muzzle": Vector3(0.0, 0.035, -0.282),
		"aim": Vector3(-0.16, -0.05, 0.40), "chest_aim": 12.0,
		"carry": Vector3(-0.19, -0.20, 0.26), "carry_turn": Vector3(-10.0, 8.0, 0.0), "chest_carry": 0.0,
	},
	"rifle": {
		"muzzle": Vector3(0.0, 0.046, -0.612), "support": Vector3(0.0, 0.012, -0.24),
		"aim": Vector3(-0.12, -0.11, 0.22), "chest_aim": -48.0,
		"carry": Vector3(-0.12, -0.24, 0.20), "carry_turn": Vector3(-14.0, 22.0, 0.0), "chest_carry": -26.0,
	},
	"ak47": {
		"muzzle": Vector3(0.0, 0.046, -0.58), "support": Vector3(0.0, 0.003, -0.265),
		"aim": Vector3(-0.12, -0.11, 0.22), "chest_aim": -48.0,
		"carry": Vector3(-0.12, -0.24, 0.20), "carry_turn": Vector3(-14.0, 22.0, 0.0), "chest_carry": -26.0,
	},
	"shotgun": {
		"muzzle": Vector3(0.0, 0.051, -0.633), "support": Vector3(0.0, -0.013, -0.285),
		"aim": Vector3(-0.12, -0.11, 0.20), "chest_aim": -50.0,
		"carry": Vector3(-0.12, -0.24, 0.18), "carry_turn": Vector3(-14.0, 22.0, 0.0), "chest_carry": -28.0,
	},
	"katana": {
		"muzzle": Vector3(0.0, 0.129, -0.839), "support": Vector3(0.0, 0.018, 0.175), "blade": true,
		"aim": Vector3(-0.04, -0.26, 0.30), "chest_aim": -8.0,
		"carry": Vector3(-0.04, -0.29, 0.29), "carry_turn": Vector3(38.0, 12.0, 0.0), "chest_carry": -8.0,
		"run": Vector3(-0.25, -0.24, 0.24), "run_turn": Vector3(50.0, -14.0, 0.0),
	},
	"revolver": {
		"muzzle": Vector3(0.0, 0.049, -0.238),
		"aim": Vector3(-0.16, -0.02, 0.42), "chest_aim": 12.0,
		"carry": Vector3(-0.19, -0.20, 0.27), "carry_turn": Vector3(-12.0, 8.0, 0.0), "chest_carry": 0.0,
	},
	"desert_eagle": {
		"muzzle": Vector3(0.0, 0.058, -0.314),
		"aim": Vector3(-0.16, -0.03, 0.41), "chest_aim": 12.0,
		"carry": Vector3(-0.19, -0.20, 0.26), "carry_turn": Vector3(-12.0, 8.0, 0.0), "chest_carry": 0.0,
	},
	"dual_pistols": {
		"each": "pistol", "muzzle": Vector3(0.0, 0.044, -0.224),
		"aim": Vector3(-0.15, -0.03, 0.42), "chest_aim": 0.0,
		"carry": Vector3(-0.20, -0.18, 0.28), "carry_turn": Vector3(-10.0, 6.0, 0.0), "chest_carry": 0.0,
	},
	"dual_mac10s": {
		"each": "mac10", "muzzle": Vector3(0.0, 0.035, -0.282),
		"aim": Vector3(-0.17, -0.06, 0.40), "chest_aim": 0.0,
		"carry": Vector3(-0.21, -0.18, 0.27), "carry_turn": Vector3(-10.0, 6.0, 0.0), "chest_carry": 0.0,
	},
	"mp5": {
		"muzzle": Vector3(0.0, 0.039, -0.307), "support": Vector3(0.0, 0.010, -0.215), "back": 0.173,
		"aim": Vector3(-0.12, -0.10, 0.25), "chest_aim": -40.0,
		"carry": Vector3(-0.12, -0.23, 0.22), "carry_turn": Vector3(-14.0, 22.0, 0.0), "chest_carry": -22.0,
	},
	"battleaxe": {
		"size": 1.4, "shift": Vector3(0.0, -0.011, -0.12),
		"muzzle": Vector3(0.0, 0.018, -0.708), "support": Vector3(0.0, 0.018, 0.17), "back": 0.296, "blade": true,
		"aim": Vector3(-0.04, -0.26, 0.30), "chest_aim": -8.0,
		"carry": Vector3(-0.04, -0.29, 0.29), "carry_turn": Vector3(38.0, 12.0, 0.0), "chest_carry": -8.0,
		"run": Vector3(-0.25, -0.24, 0.24), "run_turn": Vector3(50.0, -14.0, 0.0),
	},
	"beam_saber": {
		"muzzle": Vector3(0.0, 0.0, -1.05), "back": 0.16, "blade": true,
		"aim": Vector3(-0.16, -0.24, 0.30), "chest_aim": 4.0,
		"carry": Vector3(-0.22, -0.25, 0.27), "carry_turn": Vector3(34.0, 6.0, 0.0), "chest_carry": 0.0,
		"run": Vector3(-0.25, -0.24, 0.24), "run_turn": Vector3(46.0, -10.0, 0.0),
	},
}

const Arsenal := preload("res://scripts/render/weapons/arsenal_holds.gd")
static var _tones: Dictionary = {}
const Paint := preload("res://scripts/render/paint.gd")

static func has(weapon_id: String) -> bool:
	return MODELS.has(weapon_id) or Arsenal.HOLDS.has(weapon_id)

static func model_id(weapon_id: String) -> String:
	return weapon_id if has(weapon_id) else "pistol"

static func hold_of(weapon_id: String) -> Dictionary:
	var id := model_id(weapon_id)
	return HOLDS[id] if HOLDS.has(id) else Arsenal.HOLDS[id]

## The wider arsenal loads each model the first time it is needed.
static func build(weapon_id: String, outline_width: float = 0.006) -> Node3D:
	var id := model_id(weapon_id)
	var scene: PackedScene = MODELS.get(id)
	if scene == null:
		scene = Toon.Join.scene("res://assets/models/weapons/%s.glb" % id)
	var model: Node3D = scene.instantiate() as Node3D
	var painted := Toon.paint(model, 1.35, outline_width, _palette(id), 0.0 if outline_width < 0.005 else (0.002 if outline_width < 0.006 else 0.004))
	for material in painted:
		material.set_meta("weapon", id)
	var hold: Dictionary = hold_of(id)
	if not hold.has("size") and not hold.has("shift"):
		return model
	model.scale = Vector3.ONE * float(hold.get("size", 1.0))
	model.position = hold["shift"]
	var holder := Node3D.new()
	holder.add_child(model)
	return holder

static func _palette(id: String) -> Dictionary:
	if MODELS.has(id):
		return Paint.weapon(id, Toon.TONES)
	if _tones.is_empty():
		_tones = Toon.TONES.merged(Arsenal.TONES)
	var tones_out := Paint.weapon(id, _tones)
	if id == "banana" or id == "banana_skin":
		tones_out = tones_out.duplicate()
		tones_out["peel"] = ["8a6808", "c49a12", "e0b818", "f5d030"]
		tones_out["pale"] = ["c8b878", "e0d090", "f0e4b0", "fff6d0"]
		tones_out["dark"] = ["2a1c08", "3a2810", "4a3414", "5a4018"]
	if id == "beam_saber" or id == "energy_blade":
		tones_out = tones_out.duplicate()
		var blade := Paint.shot(Color("1fb8da"))
		tones_out["cyan"] = Paint.flat(blade.to_html(false))
	return tones_out

## Takes up the colours the player chose on every weapon under `root`.
static func repaint(root: Node) -> void:
	var done: Dictionary = {}
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.get_surface_override_material_count() == 0:
			continue
		var material := mesh.get_surface_override_material(0) as ShaderMaterial
		if material == null or done.has(material) or not material.has_meta("weapon"):
			continue
		done[material] = true
		Toon.fill(material, material.get_meta("keys"), material.get_meta("brighten"), _palette(material.get_meta("weapon")))

## What the hands hold: one gun, or a parent with "R" and "L" for a pair.
static func build_held(weapon_id: String) -> Node3D:
	var hold: Dictionary = hold_of(weapon_id)
	if not hold.has("each"):
		return build(weapon_id)
	var pair := Node3D.new()
	for side in ["R", "L"]:
		var gun: Node3D = build(str(hold["each"]))
		gun.name = side
		pair.add_child(gun)
	return pair
