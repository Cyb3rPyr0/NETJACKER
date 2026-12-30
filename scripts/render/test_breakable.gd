extends StaticBody3D
## Crate or barrel that shots, blades, the pulse and explosions can destroy.
## A mimic looks like a plain crate. A secret stash is a cabinet.

const Models := preload("res://scripts/render/test_prop_models.gd")
const BreakFx := preload("res://scripts/render/test_break_fx.gd")
const Sfx := preload("res://scripts/render/test_sfx.gd")

const BLAST_RADIUS: float = 2.6
const SHAKE_TIME: float = 0.16
## What each prop sounds like it is made of. The rest go by their first colour.
const STUFF: Dictionary = {
	"glass": ["clinic-monitor", "market-tvs", "transit-sign", "casino-table"],
	"ceramic": ["dojo-jars", "dojo-bonsai", "station-pot", "dojo-andon"],
	"tech": ["vault-ups", "vault-blades", "vault-battery", "vault-drives", "forge-welder", "forge-generator", "station-cells", "market-board", "clinic-cold"],
	"coins": ["casino-chips", "casino-coins", "casino-gold"],
	"wood": ["dojo-chest", "dojo-chests", "dojo-casks", "dojo-sticks", "dojo-scrolls", "market-fruit", "market-steamer"],
	"soft": ["casino-gifts", "market-parcels", "station-sacks"],
	"plastic": ["clinic-case", "clinic-cases", "clinic-bin", "clinic-totes", "vault-case", "transit-case", "transit-cases", "market-totes", "market-stools", "market-bin", "casino-cases"],
}
const KNOCKS: Dictionary = {"glass": "plastic", "ceramic": "plastic", "tech": "metal", "coins": "metal"}

signal smashed(at: Vector3, oil: bool, acid: bool)

var kind: String = "boxes-a"
var health: float = 2.0
var prop_id: String = ""
## The prop a mimic pretends to be.
var disguise: String = "boxes-a"

var _look: Node3D
var _shake: float = 0.0

func setup(prop_kind: String, id: String) -> void:
	kind = prop_kind
	prop_id = id
	health = float(Models.info(_model())["health"])

func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	add_to_group("breakable")
	_look = Models.build(_model())
	_look.scale = Vector3.ONE * 1.15
	_look.position.y = float(Models.info(_model()).get("lift", 0.0))
	var size: Vector3 = Models.info(_model())["solid"] * 1.15
	# A hung prop's hit box reaches the floor, so every shot and swing connects.
	size.y += _look.position.y
	add_child(_look)
	preload("res://scripts/render/env/env_batch.gd").cheap_shadow(_look)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position = Vector3(0.1 if kind == "boxes-c" else 0.0, size.y * 0.5, 0.0)
	add_child(shape)
	set_process(false)

func _model() -> String:
	return kind if Models.has(kind) else disguise

func _process(delta: float) -> void:
	_shake = maxf(_shake - delta, 0.0)
	_look.rotation.z = sin(_shake * 70.0) * 0.07 * _shake / SHAKE_TIME
	if _shake <= 0.0:
		set_process(false)

func take_damage(amount: float, dir: Vector2 = Vector2.ZERO, _knockback: float = 0.0) -> void:
	if health <= 0.0:
		return
	health -= amount
	if health > 0.0:
		_shake = SHAKE_TIME
		var stuff := _stuff()
		Sfx.cue(self, "prop-hit-" + str(KNOCKS.get(stuff, stuff)), -9.0, 1.0, 0.1)
		set_process(true)
		return
	health = 0.0
	var at: Vector3 = global_position
	var room: Node = get_parent()
	smashed.emit(at, kind == "oil-barrel", kind == "toxic-barrel")
	BreakFx.spawn(room, _model(), at, rotation.y, Vector3(dir.x, 0.0, dir.y).limit_length(1.0) * 1.6, BLAST_RADIUS)
	var blows: bool = kind == "explosive-barrel" or bool(Models.info(_model()).get("blast", false))
	var heard := "break-" + _stuff()
	if blows:
		heard = "explode" if kind in ["explosive-barrel", "clinic-oxygen"] or Models.info(_model()).get("fire", false) else "foam"
	elif kind == "oil-barrel":
		heard = "spill"
	elif kind == "toxic-barrel":
		heard = "acid"
	Sfx.cue(room, heard, -3.0 if blows else -5.0, 1.0, 0.08, 0.07)
	if blows:
		_tell(room, "barrel_blast", [at, BLAST_RADIUS])
		queue_free()
		return
	match kind:
		"mimic":
			_tell(room, "reveal_mimic", [at])
		"secret":
			_tell(room, "spawn_secret_loot", [at])
		"oil-barrel", "toxic-barrel":
			pass
		_:
			_tell(room, "spawn_break_drop", [at, kind == "boxes-c"])
	queue_free()

func _tell(room: Node, method: String, args: Array) -> void:
	if room != null and room.has_method(method):
		room.callv(method, args)

func _stuff() -> String:
	var model := _model()
	if model.begins_with("wood"):
		return "wood"
	if model.begins_with("boxes"):
		return "plastic"
	for stuff: String in STUFF:
		if model in STUFF[stuff]:
			return stuff
	var bits: Array = Models.info(model).get("bits", [])
	return "soft" if not bits.is_empty() and bits[0] in ["cardboard", "cloth"] else "metal"
