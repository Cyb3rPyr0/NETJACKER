class_name Projectile
extends Area2D
## Player bullet. Flies straight, hits one body, spawns an impact effect.

const BLOOD_EFFECT: PackedScene = preload("res://scenes/effects/blood_impact.tscn")
const WALL_EFFECT: PackedScene = preload("res://scenes/effects/wall_impact.tscn")

var damage: float = 1.0
var direction: Vector2 = Vector2.RIGHT
var speed: float = 700.0
var max_range: float = 700.0
var knockback: float = 0.0

var _travelled: float = 0.0
var _hit: bool = false


func _ready() -> void:
	add_to_group("projectiles")
	rotation = direction.angle()
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	if _hit:
		return
	var step: float = speed * delta
	global_position += direction * step
	_travelled += step
	if _travelled >= max_range:
		queue_free()


func _on_body_entered(body: Node2D) -> void:
	if _hit:
		return
	_hit = true
	if body.has_method("take_damage"):
		body.call("take_damage", damage, direction, knockback)
		if body.is_in_group("breakable"):
			_spawn_effect(WALL_EFFECT, direction.angle() + PI)
		else:
			_spawn_effect(BLOOD_EFFECT, direction.angle())
	else:
		_spawn_effect(WALL_EFFECT, direction.angle() + PI)
	queue_free()


func _spawn_effect(scene: PackedScene, angle: float) -> void:
	var effect: Node2D = scene.instantiate() as Node2D
	effect.global_position = global_position
	effect.rotation = angle
	get_tree().current_scene.add_child.call_deferred(effect)
