class_name EnemyProjectile
extends Area2D
## Slow enemy bullet. Hurts the player on contact, sparks and vanishes on walls.

const WALL_EFFECT: PackedScene = preload("res://scenes/effects/wall_impact.tscn")

var damage: int = 1
var direction: Vector2 = Vector2.RIGHT
var speed: float = 260.0
var max_range: float = 1400.0

var _travelled: float = 0.0
var _done: bool = false


func _ready() -> void:
	add_to_group("projectiles")
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	if _done:
		return
	var step: float = speed * delta
	global_position += direction * step
	_travelled += step
	if _travelled >= max_range:
		queue_free()


func _on_body_entered(body: Node2D) -> void:
	if _done:
		return
	_done = true
	if body.is_in_group("player") and body.has_method("take_damage"):
		body.call("take_damage", damage, direction)
	else:
		var spark: Node2D = WALL_EFFECT.instantiate() as Node2D
		spark.global_position = global_position
		spark.rotation = direction.angle() + PI
		get_tree().current_scene.add_child.call_deferred(spark)
	queue_free()
