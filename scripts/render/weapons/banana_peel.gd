extends Area3D
## Peel thrown when the banana is empty. An enemy that steps on it is stunned.

const Kit := preload("res://scripts/render/weapons/arsenal_kit.gd")
var _used := false

func _ready() -> void:
	monitoring = true
	monitorable = false
	collision_layer = 0
	collision_mask = 1
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.45, 0.2, 0.28)
	shape.shape = box
	shape.position.y = 0.08
	add_child(shape)
	var skin: Node3D = load("res://scripts/render/test_weapon_models.gd").build("banana_skin", 0.004)
	skin.name = "Skin"
	add_child(skin)
	body_entered.connect(_touch)
	get_tree().create_timer(8.0).timeout.connect(queue_free)

## Toss the peel from the hand onto the floor.
func fling(from: Vector3, to: Vector3) -> void:
	monitoring = false
	global_position = from
	var tw := create_tween()
	tw.tween_property(self, "global_position", to + Vector3(0.0, 0.35, 0.0), 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "global_position", to, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(self, "rotation:y", TAU * 1.5, 0.42)
	tw.tween_callback(func() -> void: monitoring = true)

func _touch(body: Node) -> void:
	if _used or not body.is_in_group("enemy"):
		return
	_used = true
	var st := Kit.status(body)
	if st != null:
		st.stun(1.1, Color(0.95, 0.82, 0.18))
	queue_free()
