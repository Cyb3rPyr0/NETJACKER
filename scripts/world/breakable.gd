class_name Breakable
extends StaticBody2D
## Destructible prop. Blocks movement and bullets, then breaks and may drop pickups.

signal broken

const DEFAULT_DROPS: DropTable = preload("res://data/drops/breakable_basic.tres")

@export var max_health: float = 2.0
@export var drop_table: DropTable = DEFAULT_DROPS
@export var debris_color: Color = Color(0.25, 0.3, 0.38)

var health: float = 0.0

var _tween: Tween

@onready var _visual: Node2D = get_node_or_null("Visual") as Node2D


func _ready() -> void:
	add_to_group("breakable")
	collision_layer = 1
	collision_mask = 0
	health = max_health
	if drop_table == null:
		drop_table = DEFAULT_DROPS
	_apply_scrapyard_shadow()


func take_damage(amount: float, hit_direction: Vector2, _knockback: float = 0.0) -> void:
	if health <= 0.0:
		return
	health -= amount
	if health <= 0.0:
		_break()
	else:
		_play_hit(hit_direction)


func _play_hit(hit_direction: Vector2) -> void:
	if _visual == null:
		return
	if _tween != null:
		_tween.kill()
	_visual.position = Vector2.ZERO
	_visual.modulate = Color(2.5, 2.5, 2.5)
	var shove: Vector2 = hit_direction.normalized() * 3.0
	_tween = create_tween().set_parallel(true)
	_tween.tween_property(_visual, "modulate", Color.WHITE, 0.12)
	_tween.tween_property(_visual, "position", shove, 0.03)
	_tween.chain().tween_property(_visual, "position", Vector2.ZERO, 0.09)


func _apply_scrapyard_shadow() -> void:
	if _visual == null:
		return
	var shadow: Polygon2D = _visual.get_node_or_null("Shadow") as Polygon2D
	if shadow == null:
		return
	var body: Sprite2D = _visual.get_node_or_null("Body") as Sprite2D
	if body == null or body.texture == null or not str(body.texture.resource_path).contains("scrapyard"):
		return
	var shape_node: CollisionShape2D = get_node_or_null("CollisionShape2D") as CollisionShape2D
	var size: Vector2 = Vector2(54, 28)
	if shape_node != null and shape_node.shape is CircleShape2D:
		var radius: float = (shape_node.shape as CircleShape2D).radius
		size = Vector2(radius * 2.1, radius * 1.2)
	elif shape_node != null and shape_node.shape is RectangleShape2D:
		var rect: Vector2 = (shape_node.shape as RectangleShape2D).size
		size = Vector2(rect.x, rect.y * 0.5)
	ScrapyardLight.apply_shadow(shadow, size.x, size.y)
	if get_node_or_null("Occluder") == null:
		add_child(ScrapyardLight.make_occluder(size * Vector2(1.0, 1.6)))


func _break() -> void:
	broken.emit()
	var parent: Node = get_parent()
	if parent != null:
		_spawn_debris(parent)
		drop_table.spawn(parent, global_position)
	queue_free()


func _spawn_debris(parent: Node) -> void:
	var debris: OneShotEffect = OneShotEffect.new()
	debris.amount = 14
	debris.lifetime = 0.5
	debris.explosiveness = 1.0
	debris.local_coords = false
	debris.direction = Vector2.UP
	debris.spread = 180.0
	debris.gravity = Vector2.ZERO
	debris.initial_velocity_min = 60.0
	debris.initial_velocity_max = 170.0
	debris.damping_min = 120.0
	debris.damping_max = 200.0
	debris.scale_amount_min = 2.0
	debris.scale_amount_max = 4.5
	debris.angle_max = 360.0
	debris.color = debris_color
	var fade: Gradient = Gradient.new()
	fade.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	debris.color_ramp = fade
	var parent_2d: Node2D = parent as Node2D
	debris.position = parent_2d.to_local(global_position) if parent_2d != null else global_position
	parent.add_child.call_deferred(debris)
