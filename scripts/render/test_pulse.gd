extends Node3D
## Default Burst. Damages enemies and breakables inside the radius, then fades.

const DURATION: float = 0.28
const Sfx := preload("res://scripts/render/test_sfx.gd")
const Graphics := preload("res://scripts/autoload/graphics.gd")
const Combat := preload("res://scripts/render/combat_mesh.gd")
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
	_ring = Combat.drawn(Combat.hoop(), Combat.husk(colour, colour.lerp(Color.WHITE, 0.75)) if Graphics.full_effects else Combat.solid(colour, colour.lerp(Color.WHITE, 0.75)), DRAW_LAYER)
	_ring.position = Vector3(0, 0.38, 0)
	_ring.scale = Vector3(radius * 0.22, 1.05, radius * 0.22)
	add_child(_ring)
	var core := Combat.drawn(Combat.hoop(), Combat.solid(colour.lerp(Color.WHITE, 0.55), Color.WHITE), DRAW_LAYER)
	core.name = "PulseCore"
	core.scale = Vector3(0.9, 0.55, 0.9)
	_ring.add_child(core)
	if Graphics.full_effects:
		var shell := Combat.drawn(Combat.hoop(), Combat.husk(colour, colour.lerp(Color.WHITE, 0.4)), DRAW_LAYER)
		shell.name = "PulseShell"
		shell.scale = Vector3(1.08, 0.7, 1.08)
		_ring.add_child(shell)
		var inner := Combat.drawn(Combat.hoop(), Combat.solid(colour.lerp(Color.WHITE, 0.4), Color.WHITE), DRAW_LAYER)
		inner.name = "InnerRing"
		inner.position = Vector3(0, 0.28, 0)
		inner.scale = Vector3(radius * 0.14, 0.7, radius * 0.14)
		add_child(inner)
		for i in 6:
			var bit := Combat.drawn(Combat.shard(), Combat.solid(colour, Color.WHITE), DRAW_LAYER)
			bit.name = "PulseShard%d" % i
			var yaw := float(i) * TAU / 6.0
			bit.position = Vector3(sin(yaw), 0.08, cos(yaw)) * 0.96
			bit.rotation = Vector3(0.8, yaw, 0.2)
			bit.scale = Vector3(0.28, 0.48, 0.28)
			_ring.add_child(bit)
	_flash = _peak(colour)
	_hit()

func _peak(colour: Color) -> MeshInstance3D:
	var q := Combat.drawn(Combat.sphere(), Combat.solid(colour, Color.WHITE), DRAW_LAYER)
	q.position = Vector3(0, 0.62, 0)
	q.scale = Vector3.ONE * 0.62
	add_child(q)
	Combat.dress(q, colour, Color.WHITE, 4)
	return q

func _process(delta: float) -> void:
	_age += delta
	var t: float = clampf(_age / duration, 0.0, 1.0)
	if _ring != null:
		var grow: float = lerpf(0.22, 0.9, 1.0 - pow(1.0 - t, 3.0))
		_ring.scale = Vector3(radius * grow, 0.85 + 0.25 * (1.0 - t), radius * grow)
		_ring.rotation.y += delta * 4.0
		_fade(_ring, t)
		var inner := get_node_or_null("InnerRing") as MeshInstance3D
		if inner != null:
			inner.scale = Vector3(radius * grow * 0.68, 0.62, radius * grow * 0.68)
			inner.rotation.y -= delta * 5.5
			_fade(inner, t)
	if _flash != null:
		_fade(_flash, minf(t * 4.5, 1.0))
		_flash.visible = t < 0.18
	if _age >= duration:
		queue_free()

func _fade(node: Node, t: float) -> void:
	if node is MeshInstance3D and (node as MeshInstance3D).material_override is ShaderMaterial:
		var paint := (node as MeshInstance3D).material_override as ShaderMaterial
		paint.set_shader_parameter("age", t)
		paint.set_shader_parameter("fade", 1.0 - t)
	for child in node.get_children():
		_fade(child, t)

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
