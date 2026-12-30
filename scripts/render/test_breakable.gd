extends StaticBody3D
## Crate or barrel that shots, blades, the pulse and explosions can destroy.
## A mimic looks like a plain crate. A secret stash is a cabinet.

const Models := preload("res://scripts/render/test_prop_models.gd")
const BreakFx := preload("res://scripts/render/test_break_fx.gd")
const Sfx := preload("res://scripts/render/test_sfx.gd")

const BLAST_RADIUS: float = 2.6
const SHAKE_TIME: float = 0.16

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
		set_process(true)
		return
	health = 0.0
	var at: Vector3 = global_position
	var room: Node = get_parent()
	smashed.emit(at, kind == "oil-barrel", kind == "toxic-barrel")
	BreakFx.spawn(room, _model(), at, rotation.y, Vector3(dir.x, 0.0, dir.y).limit_length(1.0) * 1.6, BLAST_RADIUS)
	var blows: bool = kind == "explosive-barrel" or bool(Models.info(_model()).get("blast", false))
	var sound: AudioStreamPlayer = Sfx.play(room, Sfx.SHOT if blows else Sfx.HIT, "BreakSfx")
	if sound != null:
		sound.pitch_scale = 0.38 if blows else 0.75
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
