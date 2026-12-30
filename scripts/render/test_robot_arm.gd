extends StaticBody3D
## Forge robot arm. Shots keep it shaking and sparking. It settles after the shooting stops.

const ShotFx := preload("res://scripts/render/test_shot_fx.gd")
const HOLD: float = 0.45
const SETTLE: float = 0.55

var look: Node3D

var _busy: bool = false
var _hold: float = 0.0
var _settle: float = 0.0
var _age: float = 0.0
var _spark_in: float = 0.0
var _rng := RandomNumberGenerator.new()
var _rest := Transform3D.IDENTITY
var _phase: float = 0.0
var _speed: float = 18.0

func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	set_process(false)
	_rng.randomize()

func take_damage(_amount: float, _direction: Vector2, _knockback: float) -> void:
	if look == null:
		return
	if not _busy:
		_rest = look.transform
		_phase = _rng.randf_range(0.0, TAU)
		_speed = _rng.randf_range(14.0, 26.0)
		_age = 0.0
	_busy = true
	_hold = HOLD
	_settle = 0.0
	_spark_in = 0.0
	set_process(true)

func _process(delta: float) -> void:
	_age += delta
	if _hold > 0.0:
		_hold -= delta
	elif _settle < SETTLE:
		_settle += delta
	_spark_in -= delta
	var fade: float = 1.0 if _hold > 0.0 else 1.0 - clampf(_settle / SETTLE, 0.0, 1.0)
	if _spark_in <= 0.0 and fade > 0.15:
		_spark_in = _rng.randf_range(0.08, 0.16)
		var at := global_position + Vector3(_rng.randf_range(-0.2, 0.2), _rng.randf_range(1.1, 1.7), _rng.randf_range(-0.2, 0.2))
		var host: Node = get_parent()
		if host != null:
			ShotFx.sparks(host, at, Vector3.UP, ShotFx.ENEMY)
			_flash(at, host)
	var wave: float = sin(_age * _speed + _phase)
	look.transform = _rest
	look.rotate_object_local(Vector3.UP, wave * 0.22 * fade)
	look.rotate_object_local(Vector3.RIGHT, sin(_age * _speed * 1.7 + _phase) * 0.12 * fade)
	look.position += Vector3(wave, 0.0, cos(_age * _speed + _phase)) * 0.05 * fade
	if _hold <= 0.0 and _settle >= SETTLE:
		look.transform = _rest
		_busy = false
		set_process(false)

func _flash(at: Vector3, host: Node) -> void:
	var spark := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.1, 0.1, 0.1)
	spark.mesh = box
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(1.0, 0.82, 0.35)
	glow.emission_enabled = true
	glow.emission = Color(1.0, 0.7, 0.2)
	glow.emission_energy_multiplier = 4.0
	spark.material_override = glow
	host.add_child(spark)
	spark.global_position = at
	get_tree().create_timer(0.1).timeout.connect(spark.queue_free)
