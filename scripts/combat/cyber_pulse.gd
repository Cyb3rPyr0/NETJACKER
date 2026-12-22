class_name CyberPulse
extends Node2D
## Short EMP-style blast. Damages nearby enemies, then draws a fading ring.

const DURATION: float = 0.28
const RING_COLOR: Color = Color(0.25, 0.95, 1.0, 1.0)

var radius: float = 100.0

var _age: float = 0.0


## `params` keys: damage, radius, knockback.
func execute(params: Dictionary) -> void:
	radius = float(params.get("radius", 100.0))
	var damage: float = float(params.get("damage", 2.0))
	var knockback: float = float(params.get("knockback", 160.0))
	_hit_enemies(damage, knockback)
	queue_redraw()


func _process(delta: float) -> void:
	_age += delta
	queue_redraw()
	if _age >= DURATION:
		queue_free()


func _draw() -> void:
	var t: float = clampf(_age / DURATION, 0.0, 1.0)
	var ring: float = radius * t
	var alpha: float = 1.0 - t
	draw_arc(Vector2.ZERO, ring, 0.0, TAU, 48, Color(RING_COLOR.r, RING_COLOR.g, RING_COLOR.b, alpha), 3.0)
	draw_circle(Vector2.ZERO, ring, Color(RING_COLOR.r, RING_COLOR.g, RING_COLOR.b, 0.12 * alpha))


func _hit_enemies(damage: float, knockback: float) -> void:
	var origin: Vector2 = global_position
	for node: Node in get_tree().get_nodes_in_group("enemies"):
		var enemy: Node2D = node as Node2D
		if enemy == null or not is_instance_valid(enemy) or not enemy.is_inside_tree():
			continue
		if origin.distance_to(enemy.global_position) > radius:
			continue
		if not enemy.has_method("take_damage"):
			continue
		var hit_dir: Vector2 = origin.direction_to(enemy.global_position)
		if hit_dir == Vector2.ZERO:
			hit_dir = Vector2.RIGHT
		enemy.call("take_damage", damage, hit_dir, knockback)
