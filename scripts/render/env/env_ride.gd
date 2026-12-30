extends Node3D
## The Transit hub's boss arena rides on the open deck of a maglev. The deck stands still
## and the guideway, pylons and city rush past it.

const Props := preload("res://scripts/render/test_prop_models.gd")
const SHADER: Shader = preload("res://scripts/render/env/env_ride.gdshader")
const WIND: Shader = preload("res://scripts/render/env/env_wind.gdshader")
const SPEED := 45.0
const SPAN := 240.0
const DEEP := -26.0
const TRACK := 14.0
const WAY := -4.2

var _moving: Array[Node3D] = []
var _express: Node3D

static func build(parent: Node3D, doors: Array) -> void:
	var ride: Node3D = load("res://scripts/render/env/env_ride.gd").new()
	ride.name = "EnvRide"
	parent.add_child(ride)
	ride._make(doors)

func _plane(size: Vector2, at: Vector3, layer: float) -> ShaderMaterial:
	var mesh := PlaneMesh.new()
	mesh.size = size
	var paint := ShaderMaterial.new()
	paint.shader = WIND if layer > 1.5 else SHADER
	paint.set_shader_parameter("speed", SPEED)
	paint.set_shader_parameter("layer", layer)
	var drawn := MeshInstance3D.new()
	drawn.mesh = mesh
	drawn.material_override = paint
	drawn.position = at
	drawn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(drawn)
	return paint

func _put(stem: String, at: Vector3, yaw: float = 0.0) -> Node3D:
	var model: Node3D = Props.later("transit-" + stem)
	model.position = at
	model.rotation.y = yaw
	for node in model.find_children("*", "MeshInstance3D", true, false):
		(node as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(model)
	return model

func _make(doors: Array) -> void:
	_put("hull", Vector3.ZERO)
	_put("nose", Vector3(22.8, 0, 0))
	_put("tail", Vector3(-22.8, 0, 0))
	for door in doors:
		if door.dir.y < 0:
			_put("pod", Vector3(0, 0, -7.8))
		elif door.dir.y > 0:
			# Kept below the deck on the camera side.
			_put("dock", Vector3(0, 0, 7.8), PI)
	_plane(Vector2(SPAN, 18.0), Vector3(0, WAY, 0), 0.0)
	_plane(Vector2(SPAN + 80.0, 240.0), Vector3(0, DEEP, 0), 1.0)
	for side in [-1.0, 1.0]:
		_plane(Vector2(SPAN, 7.0), Vector3(0, WAY - 0.6, side * TRACK), 0.0)
		_plane(Vector2(SPAN, 8.0), Vector3(0, 0.5, side * 13.0), 2.0)
	# Motion carries over the deck itself, so the ride reads from its middle.
	var sweep := _plane(Vector2(44.0, 14.0), Vector3(0, 0.06, 0), 3.0)
	sweep.set_shader_parameter("strength", 0.2)
	sweep.set_shader_parameter("reach", Vector2(22.0, 7.0))
	var gust := _plane(Vector2(44.0, 14.0), Vector3(0, 1.2, 0), 2.0)
	gust.set_shader_parameter("strength", 0.3)
	gust.set_shader_parameter("spacing", 1.0)
	gust.set_shader_parameter("reach", Vector2(22.0, 7.0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for i in 8:
		var x := -SPAN * 0.5 + i * SPAN / 8.0
		_moving.append(_put("pylon", Vector3(x, WAY - 3.0, -19.0)))
	var kinds := ["tower-a", "tower-b", "tower-c", "tower-d"]
	for i in 28:
		var x := -SPAN * 0.5 + (i % 14) * SPAN / 14.0 + rng.randf_range(-2, 2)
		var north := i < 14
		var kind: String = kinds[i % 4] if north else ("tower-d" if i % 2 else "tower-b")
		var z := rng.randf_range(-40.0, -29.0) if north else rng.randf_range(28.0, 38.0)
		var y := DEEP - 4.0 if north else DEEP - 8.0
		_moving.append(_put(kind, Vector3(x, y, z)))
	_express = _put("express", Vector3(SPAN * 0.45, WAY - 0.2, -TRACK))

func _process(delta: float) -> void:
	for node in _moving:
		node.position.x -= SPEED * delta
		if node.position.x < -SPAN * 0.5:
			node.position.x += SPAN
	if _express.position.x >= 70.0 and _express.position.x - SPEED * 2.0 * delta < 70.0:
		preload("res://scripts/render/test_sfx.gd").cue(self, "train-pass", -10.0)
	_express.position.x -= SPEED * 2.0 * delta
	if _express.position.x < -SPAN:
		_express.position.x = SPAN * randf_range(1.0, 2.0)
