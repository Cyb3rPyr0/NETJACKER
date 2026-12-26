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
}
## Older weapons have no model of their own, so they borrow the closest one.
const STAND_INS: Dictionary = {"repeater": "mac10", "rivet": "pistol", "arc_blade": "katana"}

## aim / carry: grip offset. carry_turn: pitch, yaw, roll in degrees. chest: torso yaw in degrees,
## negative puts the left shoulder forward so the support hand reaches. support: left hand contact.
## run: one-handed carry while running, which frees the left arm to swing.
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
}

static func model_id(weapon_id: String) -> String:
	var id: String = str(STAND_INS.get(weapon_id, weapon_id))
	return id if MODELS.has(id) else "pistol"

static func build(weapon_id: String, outline_width: float = 0.006) -> Node3D:
	var model: Node3D = (MODELS[model_id(weapon_id)] as PackedScene).instantiate() as Node3D
	Toon.paint(model, 1.35, outline_width)
	return model
