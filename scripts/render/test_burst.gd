extends Node3D
## Laser and freeze forms of Burst.

const Kit := preload("res://scripts/render/weapons/arsenal_kit.gd")

var form: String = "laser"
var damage: float = 2.0
var reach: float = 2.2
var duration: float = 0.45
var aim: Vector2 = Vector2.RIGHT
var _age: float = 0.0
var _beam: MeshInstance3D
var _struck: Dictionary = {}

func execute(params: Dictionary) -> void:
	form = str(params.get("form", "laser"))
	damage = float(params.get("damage", 2.0))
	reach = float(params.get("radius", 2.2))
	duration = float(params.get("duration", 0.45))
	aim = params.get("aim", Vector2.RIGHT)
	if aim == Vector2.ZERO:
		aim = Vector2.RIGHT
	aim = aim.normalized()
	if form == "laser":
		reach *= 3.0
	if form == "freeze":
		_freeze()
		_ring(Color(0.45, 0.85, 1.0))
	elif form == "pull":
		_pull()
		_ring(Color(0.7, 0.45, 1.0))
	elif form == "mine":
		_ring(Color(1.0, 0.7, 0.25))
	else:
		_make_beam()
		_laser()

func _process(delta: float) -> void:
	_age += delta
	if form == "laser":
		_laser()
		if _beam != null:
			var mat: StandardMaterial3D = _beam.material_override as StandardMaterial3D
			if mat != null:
				var fade: float = 1.0 - clampf(_age / duration, 0.0, 1.0)
				mat.albedo_color = Color(1.0, 0.28, 0.22, 1.0)
				mat.emission_energy_multiplier = 1.2 + 2.2 * fade
	elif _beam != null:
		var t: float = clampf(_age / 0.28, 0.0, 1.0)
		_beam.scale = Vector3(maxf(reach * t, 0.05), 1.0, maxf(reach * t, 0.05))
	if form == "mine" and _age >= duration and _struck.is_empty():
		_struck["boom"] = true
		_blast()
	if _age >= duration + (0.28 if form == "mine" else 0.0):
		queue_free()

func _make_beam() -> void:
	_beam = MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.38, 0.22, reach)
	_beam.mesh = box
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.28, 0.22, 1.0)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.25, 0.2)
	mat.emission_energy_multiplier = 3.4
	_beam.material_override = mat
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_beam.position = Vector3(aim.x, 0.0, aim.y) * reach * 0.5 + Vector3(0, 0.95, 0)
	_beam.rotation.y = atan2(aim.x, aim.y)
	add_child(_beam)

func _ring(colour: Color) -> void:
	_beam = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.92
	torus.outer_radius = 1.0
	_beam.mesh = torus
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(colour, 0.85)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_beam.material_override = mat
	_beam.position = Vector3(0, 0.15, 0)
	add_child(_beam)

func _laser() -> void:
	var origin := Vector2(global_position.x, global_position.z)
	for node in get_tree().get_nodes_in_group("enemy") + get_tree().get_nodes_in_group("breakable"):
		if _struck.has(node) or node == null or not is_instance_valid(node):
			continue
		var body := node as Node3D
		if body == null or not node.has_method("take_damage"):
			continue
		var at := Vector2(body.global_position.x, body.global_position.z)
		var along: float = (at - origin).dot(aim)
		if along < 0.0 or along > reach + float(body.get_meta("reach", 0.0)):
			continue
		var side: float = absf((at - origin).dot(Vector2(-aim.y, aim.x)))
		if side > 0.45 + float(body.get_meta("reach", 0.0)):
			continue
		_struck[node] = true
		node.call("take_damage", damage, aim, 80.0)

func _pull() -> void:
	var origin := Vector2(global_position.x, global_position.z)
	for node in get_tree().get_nodes_in_group("enemy"):
		if node == null or not is_instance_valid(node) or not node.has_method("take_damage"):
			continue
		var body := node as Node3D
		if body == null:
			continue
		var at := Vector2(body.global_position.x, body.global_position.z)
		if origin.distance_to(at) > reach + float(body.get_meta("reach", 0.0)):
			continue
		var toward: Vector2 = at.direction_to(origin)
		if toward == Vector2.ZERO:
			toward = Vector2.RIGHT
		node.call("take_damage", damage, toward, 220.0)

func _blast() -> void:
	var origin := Vector2(global_position.x, global_position.z)
	for node in get_tree().get_nodes_in_group("enemy") + get_tree().get_nodes_in_group("breakable"):
		if node == null or not is_instance_valid(node) or not node.has_method("take_damage"):
			continue
		var body := node as Node3D
		if body == null:
			continue
		var at := Vector2(body.global_position.x, body.global_position.z)
		if origin.distance_to(at) > reach + float(body.get_meta("reach", 0.0)):
			continue
		var hit: Vector2 = origin.direction_to(at)
		if hit == Vector2.ZERO:
			hit = Vector2.RIGHT
		node.call("take_damage", damage, hit, 160.0)

func _freeze() -> void:
	var origin := Vector2(global_position.x, global_position.z)
	for node in get_tree().get_nodes_in_group("enemy"):
		if node == null or not is_instance_valid(node):
			continue
		var body := node as Node3D
		if body == null:
			continue
		var at := Vector2(body.global_position.x, body.global_position.z)
		if origin.distance_to(at) > reach + float(body.get_meta("reach", 0.0)):
			continue
		var status: Node = Kit.status(node)
		if status != null:
			status.call("freeze", duration)
