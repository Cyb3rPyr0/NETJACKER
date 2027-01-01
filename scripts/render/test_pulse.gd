extends Node3D
## Default Burst. Damages enemies and breakables inside the radius, then fades.

const DURATION: float = 0.28
const Sfx := preload("res://scripts/render/test_sfx.gd")

var radius: float = 2.2
var damage: float = 2.0
var knockback: float = 160.0
var chain: bool = false
var duration: float = DURATION

var _age: float = 0.0
var _ring: MeshInstance3D

func execute(params: Dictionary) -> void:
	damage = float(params.get("damage", 2.0))
	radius = float(params.get("radius", 2.2))
	knockback = float(params.get("knockback", 160.0))
	chain = bool(params.get("chain", false))
	duration = maxf(float(params.get("duration", DURATION)), 0.08)
	_ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.92
	torus.outer_radius = 1.0
	_ring.mesh = torus
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.25, 0.95, 1.0, 0.85)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = Color(0.2, 0.9, 1.0)
	mat.emission_energy_multiplier = 2.0
	if params.has("colour"):
		mat.albedo_color = params.colour
		mat.emission = params.colour
	_ring.material_override = mat
	_ring.position = Vector3(0, 0.15, 0)
	add_child(_ring)
	_hit()

func _process(delta: float) -> void:
	_age += delta
	var t: float = clampf(_age / duration, 0.0, 1.0)
	if _ring != null:
		var size: float = maxf(radius * t, 0.05)
		_ring.scale = Vector3(size, size, size)
		var mat: StandardMaterial3D = _ring.material_override as StandardMaterial3D
		if mat != null:
			mat.albedo_color.a = 1.0 - t
	if _age >= duration:
		queue_free()

func _hit() -> void:
	var origin := Vector2(global_position.x, global_position.z)
	var struck: Array[Node] = []
	for node in get_tree().get_nodes_in_group("enemy"):
		if _strike(node, origin, damage):
			struck.append(node)
	for node in get_tree().get_nodes_in_group("breakable"):
		_strike(node, origin, damage)
	if chain and not struck.is_empty():
		_chain_from(struck, origin)

func _strike(node: Node, origin: Vector2, amount: float) -> bool:
	if node == null or not is_instance_valid(node) or not node.has_method("take_damage"):
		return false
	var body := node as Node3D
	if body == null:
		return false
	var at := Vector2(body.global_position.x, body.global_position.z)
	if origin.distance_to(at) > radius + float(body.get_meta("reach", 0.0)):
		return false
	var hit_dir: Vector2 = origin.direction_to(at)
	if hit_dir == Vector2.ZERO:
		hit_dir = Vector2.RIGHT
	node.call("take_damage", amount, hit_dir, knockback)
	return true


func _chain_from(struck: Array[Node], origin: Vector2) -> void:
	var best: Node = null
	var best_dist: float = radius * 1.8
	for node in get_tree().get_nodes_in_group("enemy"):
		if struck.has(node) or node == null or not is_instance_valid(node):
			continue
		var body := node as Node3D
		if body == null:
			continue
		var at := Vector2(body.global_position.x, body.global_position.z)
		var dist: float = origin.distance_to(at)
		if dist < best_dist:
			best_dist = dist
			best = node
	if best != null and best.has_method("take_damage"):
		var body := best as Node3D
		var at := Vector2(body.global_position.x, body.global_position.z)
		var hit_dir: Vector2 = origin.direction_to(at)
		if hit_dir == Vector2.ZERO:
			hit_dir = Vector2.RIGHT
		Sfx.cue(get_parent(), "pulse-chain", -6.0)
		best.call("take_damage", damage * 0.5, hit_dir, knockback)
