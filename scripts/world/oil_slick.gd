class_name OilSlick
extends Area2D
## Dark oil on the floor. Walking through it slows the player.

const SLICK_TEX: Texture2D = preload("res://assets/sprites/scrapyard/oil_slick.png")

var _sprite: Sprite2D


func _ready() -> void:
	add_to_group("oil_slick")
	collision_layer = 0
	collision_mask = 2
	monitoring = true
	monitorable = false
	if get_node_or_null("CollisionShape2D") == null:
		var shape: CollisionShape2D = CollisionShape2D.new()
		shape.name = "CollisionShape2D"
		var circle: CircleShape2D = CircleShape2D.new()
		circle.radius = 42.0
		shape.shape = circle
		add_child(shape)
	if _sprite == null:
		_sprite = Sprite2D.new()
		_sprite.name = "Sprite"
		_sprite.texture = SLICK_TEX
		_sprite.z_index = -1
		add_child(_sprite)
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)
	if not body_exited.is_connected(_on_body_exited):
		body_exited.connect(_on_body_exited)


func _on_body_entered(body: Node) -> void:
	if body != null and body.has_method("add_oil"):
		body.call("add_oil")


func _on_body_exited(body: Node) -> void:
	if body != null and body.has_method("remove_oil"):
		body.call("remove_oil")
