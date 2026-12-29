extends StaticBody3D
## Forge robot arm. A shot makes it jerk and spark, then it settles. Hits during that do nothing.

const ShotFx := preload("res://scripts/render/test_shot_fx.gd")

var look: Node3D

var _busy: bool = false
var _age: float = 0.0
var _life: float = 1.0
var _spark_in: float = 0.0
var _rng := RandomNumberGenerator.new()
var _rest: Dictionary = {}

func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	set_process(false)
	_rng.randomize()

func take_damage(_amount: float, _direction: Vector2, _knockback: float) -> void:
	if _busy or look == null:
		return
	_busy = true
	_age = 0.0
	_life = _rng.randf_range(0.9, 1.45)
	_spark_in = 0.0
	_rest.clear()
	_store(look)
	set_process(true)

func _process(delta: float) -> void:
	_age += delta
	_spark_in -= delta
	if _spark_in <= 0.0:
		_spark_in = _rng.randf_range(0.07, 0.16)
		var at := global_position + Vector3(_rng.randf_range(-0.25, 0.25), _rng.randf_range(0.9, 1.8), _rng.randf_range(-0.25, 0.25))
		ShotFx.sparks(get_tree().current_scene, at, Vector3.UP, ShotFx.ENEMY)
		_flash(at)
	var fade: float = 1.0 - clampf(_age / _life, 0.0, 1.0)
	_twitch(look, fade)
	if _age >= _life:
		_restore()
		_busy = false
		set_process(false)

func _flash(at: Vector3) -> void:
	var spark := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.08, 0.08, 0.08)
	spark.mesh = box
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(1.0, 0.82, 0.35)
	glow.emission_enabled = true
	glow.emission = Color(1.0, 0.7, 0.2)
	glow.emission_energy_multiplier = 4.0
	spark.material_override = glow
	get_tree().current_scene.add_child(spark)
	spark.global_position = at
	get_tree().create_timer(0.08).timeout.connect(spark.queue_free)

func _store(node: Node) -> void:
	if node is Node3D:
		_rest[node] = (node as Node3D).transform
	for child in node.get_children():
		_store(child)

func _twitch(node: Node, fade: float) -> void:
	if node is Node3D and _rest.has(node) and node != look:
		var piece := node as Node3D
		piece.transform = _rest[node]
		piece.rotate_object_local(Vector3.RIGHT, _rng.randf_range(-0.35, 0.35) * fade)
		piece.rotate_object_local(Vector3.UP, _rng.randf_range(-0.45, 0.45) * fade)
		piece.rotate_object_local(Vector3.FORWARD, _rng.randf_range(-0.25, 0.25) * fade)
	elif node == look:
		var piece := look
		piece.transform = _rest[look]
		piece.rotate_object_local(Vector3.UP, _rng.randf_range(-0.2, 0.2) * fade)
		piece.position += Vector3(_rng.randf_range(-0.04, 0.04), 0.0, _rng.randf_range(-0.04, 0.04)) * fade
	for child in node.get_children():
		_twitch(child, fade)

func _restore() -> void:
	for node in _rest:
		if is_instance_valid(node):
			(node as Node3D).transform = _rest[node]
	_rest.clear()
