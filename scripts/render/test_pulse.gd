extends Node3D
## Default Burst. Damages enemies and breakables inside the radius, then fades.

const DURATION: float = 0.28
const Sfx := preload("res://scripts/render/test_sfx.gd")
const Graphics := preload("res://scripts/autoload/graphics.gd")
const PULSE: Shader = preload("res://scripts/render/test_pulse.gdshader")
const STAR: Shader = preload("res://scripts/render/test_burst_star.gdshader")
const DRAW_LAYER: int = 2

var radius: float = 2.2
var damage: float = 2.0
var knockback: float = 160.0
var chain: bool = false
var duration: float = DURATION

var _age: float = 0.0
var _ring: MeshInstance3D
var _flash: MeshInstance3D

func execute(params: Dictionary) -> void:
	damage = float(params.get("damage", 2.0))
	radius = float(params.get("radius", 2.2))
	knockback = float(params.get("knockback", 160.0))
	chain = bool(params.get("chain", false))
	duration = maxf(float(params.get("duration", DURATION)), 0.08)
	var colour: Color = params.get("colour", Color(0.25, 0.95, 1.0))
	_ring = _plane(radius * 2.05)
	var mat := ShaderMaterial.new()
	mat.shader = PULSE
	mat.set_shader_parameter("colour", Color(colour.r, colour.g, colour.b))
	mat.set_shader_parameter("seed", randf() * TAU)
	mat.set_shader_parameter("cheap", 0.0 if Graphics.full_effects else 1.0)
	_ring.material_override = mat
	_ring.position = Vector3(0, 0.12, 0)
	add_child(_ring)
	_flash = _peak(colour)
	_hit()

func _plane(span: float) -> MeshInstance3D:
	var ring := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * span
	ring.mesh = plane
	ring.layers = DRAW_LAYER
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return ring

func _peak(colour: Color) -> MeshInstance3D:
	var q := MeshInstance3D.new()
	q.mesh = QuadMesh.new()
	var mat := ShaderMaterial.new()
	mat.shader = STAR
	mat.set_shader_parameter("core_color", Color(1.0, 1.0, 1.0))
	mat.set_shader_parameter("body_color", colour)
	mat.set_shader_parameter("points", 6.0)
	mat.set_shader_parameter("turn", randf() * TAU)
	q.material_override = mat
	q.layers = DRAW_LAYER
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	q.position = Vector3(0, 0.7, 0)
	q.scale = Vector3.ONE * 1.6
	add_child(q)
	return q

func _process(delta: float) -> void:
	_age += delta
	var t: float = clampf(_age / duration, 0.0, 1.0)
	if _ring != null:
		(_ring.material_override as ShaderMaterial).set_shader_parameter("age", t)
		_ring.rotation.y += delta * 4.0
	if _flash != null:
		(_flash.material_override as ShaderMaterial).set_shader_parameter("age", minf(t * 4.5, 1.0))
		_flash.visible = t < 0.18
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
