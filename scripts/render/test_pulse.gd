extends Node3D
## Default Burst. Damages enemies and breakables inside the radius, then fades.

const DURATION: float = 0.28
const Sfx := preload("res://scripts/render/test_sfx.gd")
const Graphics := preload("res://scripts/autoload/graphics.gd")
const Combat := preload("res://scripts/render/combat_mesh.gd")
const DRAW_LAYER: int = 2
const WALLS: int = 5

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
	# Thick faceted walls with gaps. A closed hoop still reads as a flat cyan ring.
	_ring = Combat.drawn(Combat.pulse_wall(0.78), Combat.solid(colour.darkened(0.18), colour.lerp(Color.WHITE, 0.42)), DRAW_LAYER)
	_ring.name = "PulseSeg0"
	_ring.position = Vector3(0, 0.04, 0)
	_ring.scale = Vector3(radius * 0.34, 1.15, radius * 0.34)
	add_child(_ring)
	for i in range(1, WALLS):
		var seg := Combat.drawn(Combat.pulse_wall(0.70), Combat.solid(colour.darkened(0.12 + 0.04 * float(i % 2)), colour.lerp(Color.WHITE, 0.46)), DRAW_LAYER)
		seg.name = "PulseSeg%d" % i
		seg.rotation.y = float(i) * TAU / float(WALLS)
		seg.position = Vector3(0, 0.02 + 0.10 * float(i % 2), 0)
		seg.scale = Vector3(radius * 0.34, 1.02 + 0.16 * float(i % 3), radius * 0.34)
		add_child(seg)
	if Graphics.full_effects:
		for i in WALLS:
			var plate := Combat.drawn(Combat.plate(), Combat.solid(colour.darkened(0.08), colour.lerp(Color.WHITE, 0.55)), DRAW_LAYER)
			plate.name = "PulsePlate%d" % i
			var yaw := float(i) * TAU / float(WALLS) + 0.18
			plate.position = Vector3(sin(yaw), 0.0, cos(yaw)) * radius * 0.30 + Vector3(0.0, 0.86 + 0.14 * float(i % 2), 0.0)
			plate.rotation = Vector3(0.22, yaw, 0.18)
			plate.scale = Vector3(0.78, 0.92, 0.74)
			add_child(plate)
	_flash = _peak(colour)
	_hit()

func _peak(colour: Color) -> MeshInstance3D:
	var q := Combat.drawn(Combat.ember(), Combat.solid(colour.darkened(0.08), colour.lerp(Color.WHITE, 0.42)), DRAW_LAYER)
	q.position = Vector3(0, 0.62, 0)
	q.scale = Vector3(0.52, 0.46, 0.50)
	add_child(q)
	return q

func _process(delta: float) -> void:
	_age += delta
	var t: float = clampf(_age / duration, 0.0, 1.0)
	if _ring != null:
		var grow: float = lerpf(0.34, 1.0, 1.0 - pow(1.0 - t, 3.0))
		# Keep the wall tall while it fades, so the pulse does not collapse into a flat ring.
		var lift: float = lerpf(1.28, 0.92, t)
		var fade: float = 1.0 - smoothstep(0.18, 0.98, t)
		for i in WALLS:
			var seg := get_node_or_null("PulseSeg%d" % i) as MeshInstance3D
			if seg == null:
				continue
			seg.rotation.y = float(i) * TAU / float(WALLS) + _age * 1.4
			seg.scale = Vector3(radius * grow, lift * (0.90 + 0.12 * float(i % 3)), radius * grow)
			seg.position.y = 0.04 + 0.08 * sin(t * PI + float(i))
			_fade(seg, 1.0 - fade)
		for i in WALLS:
			var plate := get_node_or_null("PulsePlate%d" % i) as MeshInstance3D
			if plate == null:
				continue
			var yaw := float(i) * TAU / float(WALLS) + 0.28 + _age * 2.2
			plate.position = Vector3(sin(yaw) * radius * grow * 0.96, 0.78 + 0.42 * (1.0 - t), cos(yaw) * radius * grow * 0.96)
			plate.rotation = Vector3(0.22, yaw, 0.28)
			plate.scale = Vector3(0.74, 0.88 + 0.18 * (1.0 - t), 0.70)
			_fade(plate, 1.0 - fade)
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
