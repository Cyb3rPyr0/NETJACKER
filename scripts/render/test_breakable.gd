extends StaticBody3D
## Crate or barrel that shots, blades, the pulse and explosions can destroy.
## A mimic looks like a plain crate. A secret stash still uses the cabinet sprite.

const Models := preload("res://scripts/render/test_prop_models.gd")
const BreakFx := preload("res://scripts/render/test_break_fx.gd")
const Sfx := preload("res://scripts/render/test_sfx.gd")
const Prop := preload("res://scripts/render/test_prop_sprite.gd")

const BLAST_RADIUS: float = 2.6
const SHAKE_TIME: float = 0.16

signal smashed(at: Vector3, oil: bool)

var kind: String = "boxes-a"
var health: float = 2.0
var prop_id: String = ""

var _look: Node3D
var _shake: float = 0.0

func setup(prop_kind: String, id: String) -> void:
	kind = prop_kind
	prop_id = id
	health = 3.0 if kind == "secret" else float(Models.PROPS[_model()]["health"])

func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	add_to_group("breakable")
	var size := Vector3(0.7, 0.8, 0.7)
	if kind == "secret":
		_look = Prop.make("cabinet", 0.0123, 0.85)
	else:
		_look = Models.build(_model())
		size = Models.PROPS[_model()]["solid"]
	add_child(_look)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position = Vector3(0.09 if kind == "boxes-c" else 0.0, size.y * 0.5, 0.0)
	add_child(shape)
	set_process(false)

func _model() -> String:
	return kind if Models.PROPS.has(kind) else "boxes-a"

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
	smashed.emit(at, kind == "oil-barrel")
	BreakFx.spawn(room, _model(), at, rotation.y, Vector3(dir.x, 0.0, dir.y).limit_length(1.0) * 1.6, BLAST_RADIUS)
	var sound: AudioStreamPlayer = Sfx.play(room, Sfx.SHOT if kind == "explosive-barrel" else Sfx.HIT, "BreakSfx")
	if sound != null:
		sound.pitch_scale = 0.38 if kind == "explosive-barrel" else 0.75
	match kind:
		"mimic":
			_tell(room, "reveal_mimic", [at])
		"secret":
			_tell(room, "spawn_secret_loot", [at])
		"explosive-barrel":
			_tell(room, "barrel_blast", [at, BLAST_RADIUS])
		"oil-barrel":
			pass
		_:
			_tell(room, "spawn_break_drop", [at, kind == "boxes-c"])
	queue_free()

func _tell(room: Node, method: String, args: Array) -> void:
	if room != null and room.has_method(method):
		room.callv(method, args)
