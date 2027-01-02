extends Node3D
## Laser and freeze forms of Burst.

const Kit := preload("res://scripts/render/weapons/arsenal_kit.gd")
const Fx := preload("res://scripts/render/foes/foe_fx.gd")
const Combat := preload("res://scripts/render/combat_mesh.gd")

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
			var fade: float = 1.0 - clampf(_age / duration, 0.0, 1.0)
			_beam_fade(_beam, fade)
			for child in get_children():
				if str(child.name).begins_with("BeamShard") or str(child.name).begins_with("BeamPlate") or str(child.name).begins_with("BeamSeg"):
					_beam_fade(child, fade)
	elif _beam != null:
		var t: float = clampf(_age / 0.28, 0.0, 1.0)
		var grow: float = lerpf(0.28, 1.0, 1.0 - pow(1.0 - t, 3.0))
		_beam.scale = Vector3(reach * grow * 0.88, 0.8, reach * grow * 0.88)
		_ring_fade(_beam, t)
	if form == "mine" and _age >= duration and _struck.is_empty():
		_struck["boom"] = true
		_blast()
	if _age >= duration + (0.28 if form == "mine" else 0.0):
		queue_free()

func _make_beam() -> void:
	# Keep the tapered pink beam. Thickness and a bitten edge keep it from reading as a solid stick.
	_beam = Fx.beam(self, Fx.LASER, Color(1.0, 0.32, 0.22), 0.62, reach, Vector3(0, 0.95, 0))
	var tip := global_position + Vector3(aim.x * reach, 0.95, aim.y * reach)
	Fx.lay(_beam, global_position + Vector3(0, 0.95, 0), tip, 0.62)
	_beam.scale = Vector3(_beam.scale.x * 1.28, _beam.scale.y * 1.48, _beam.scale.z)
	var core := _beam.get_node_or_null("BeamCore") as MeshInstance3D
	if core != null:
		# A full spine fills the bites and turns the beam back into a stick.
		core.visible = false
	var side := Vector3(-aim.y, 0.0, aim.x)
	for i in 6:
		var shard := Combat.drawn(Combat.plate(), Combat.solid(Color(0.62, 0.16, 0.14), Color(1.0, 0.72, 0.58)))
		shard.name = "BeamShard%d" % i
		var along := 0.95 + float(i) * (reach * 0.13)
		shard.position = Vector3(aim.x, 0.0, aim.y) * along + side * (0.78 if i % 2 == 0 else -0.70) + Vector3(0.0, 1.22 if i % 2 == 0 else 0.68, 0.0)
		shard.rotation = Vector3(0.42, atan2(aim.x, aim.y) + 0.2 * float(i % 3), 0.48 if i % 2 == 0 else -0.40)
		shard.scale = Vector3(0.62, 0.82, 0.56)
		add_child(shard)
	Fx.sparks(get_parent(), tip + Vector3(0, -0.25, 0), Color(1.0, 0.55, 0.2), Vector3(aim.x, 0.0, aim.y))

func _ring(colour: Color) -> void:
	_beam = Combat.drawn(Combat.band(), Combat.solid(colour, colour.lerp(Color.WHITE, 0.7)))
	_beam.position = Vector3(0, 0.34, 0)
	_beam.scale = Vector3(reach * 0.26, 0.9, reach * 0.26)
	add_child(_beam)
	var heart := Combat.drawn(Combat.band(), Combat.solid(colour.lerp(Color.WHITE, 0.45), Color.WHITE))
	heart.name = "RingCore"
	heart.scale = Vector3(0.9, 0.5, 0.9)
	_beam.add_child(heart)
	if not Combat.cheap():
		var shell := Combat.drawn(Combat.band(), Combat.solid(colour, colour.lerp(Color.WHITE, 0.3)))
		shell.name = "RingShell"
		shell.scale = Vector3(1.08, 0.6, 1.08)
		_beam.add_child(shell)

func _beam_fade(node: Node, fade: float) -> void:
	if node is MeshInstance3D and (node as MeshInstance3D).material_override is ShaderMaterial:
		var paint := (node as MeshInstance3D).material_override as ShaderMaterial
		paint.set_shader_parameter("power", 0.7 + 0.8 * fade)
		paint.set_shader_parameter("fade", fade)
	for child in node.get_children():
		_beam_fade(child, fade)

func _ring_fade(node: Node, t: float) -> void:
	if node is MeshInstance3D and (node as MeshInstance3D).material_override is ShaderMaterial:
		var paint := (node as MeshInstance3D).material_override as ShaderMaterial
		paint.set_shader_parameter("age", t)
		paint.set_shader_parameter("fade", 1.0 - t)
	for child in node.get_children():
		_ring_fade(child, t)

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
