class_name Pickup
extends Area2D
## Base floor pickup. Collected when the player touches it.
## Subclasses override `_collect()`. If it returns false the pickup stays on the
## floor and is retried each physics frame while the player is still touching it.

@export var amount: int = 1

var _collected: bool = false
var _bob_time: float = 0.0
var _spawned: bool = false

@onready var _visual: Node2D = get_node_or_null("Visual") as Node2D


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	body_entered.connect(_on_body_entered)
	set_physics_process(false)
	_bob_time = randf() * TAU
	_play_spawn_tween()


func _process(delta: float) -> void:
	if _visual == null or not _spawned or _collected:
		return
	_bob_time += delta * 4.0
	_visual.position.y = sin(_bob_time) * 2.5


func _physics_process(_delta: float) -> void:
	var bodies: Array[Node2D] = get_overlapping_bodies()
	if bodies.is_empty():
		set_physics_process(false)
		return
	for body: Node2D in bodies:
		if _try_collect(body):
			return


## Override in subclasses. Return true if the pickup was taken.
func _collect(_player: Node) -> bool:
	return true


func _on_body_entered(body: Node2D) -> void:
	if not _try_collect(body):
		# Not taken yet (e.g. full health). Keep checking while the player stands on it.
		set_physics_process(true)


func _try_collect(body: Node2D) -> bool:
	if _collected or not body.is_in_group("player"):
		return false
	if not _collect(body):
		return false
	_collected = true
	set_deferred("monitoring", false)
	queue_free()
	return true


func _play_spawn_tween() -> void:
	if _visual == null:
		return
	_visual.scale = Vector2.ZERO
	_visual.position.y = -10.0
	var tween: Tween = create_tween().set_parallel(true)
	tween.tween_property(_visual, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(_visual, "position:y", 0.0, 0.25).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tween.chain().tween_callback(func() -> void: _spawned = true)
