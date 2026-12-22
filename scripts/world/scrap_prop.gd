class_name ScrapProp
extends StaticBody2D
## Solid scrapyard cover. Collision matches the drawn sprite so the player cannot
## walk through a car, barrel, or engine block.

@export var texture: Texture2D
@export var collision_size: Vector2 = Vector2(40, 40)
@export var circle_radius: float = 0.0

@onready var _sprite: Sprite2D = $Sprite
@onready var _shadow: Polygon2D = $Shadow
@onready var _rect: CollisionShape2D = $Rect
@onready var _circle: CollisionShape2D = $Circle


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	add_to_group("scrap_prop")
	_apply()


func setup(prop_texture: Texture2D, size: Vector2, radius: float = 0.0) -> void:
	texture = prop_texture
	collision_size = size
	circle_radius = radius
	if is_node_ready():
		_apply()


func _apply() -> void:
	if _sprite != null and texture != null:
		_sprite.texture = texture
	if circle_radius > 0.0:
		_rect.disabled = true
		_circle.disabled = false
		var shape: CircleShape2D = _circle.shape as CircleShape2D
		if shape == null:
			shape = CircleShape2D.new()
			_circle.shape = shape
		shape.radius = circle_radius
		_set_shadow(circle_radius * 2.1, circle_radius * 1.5)
	else:
		_circle.disabled = true
		_rect.disabled = false
		var rect: RectangleShape2D = _rect.shape as RectangleShape2D
		if rect == null:
			rect = RectangleShape2D.new()
			_rect.shape = rect
		rect.size = collision_size
		_set_shadow(collision_size.x, collision_size.y * 0.55)


func _set_shadow(width: float, height: float) -> void:
	if _shadow == null:
		return
	var hw: float = width * 0.5
	var hh: float = height * 0.5
	_shadow.polygon = PackedVector2Array([
		Vector2(-hw, -hh * 0.2), Vector2(hw, -hh * 0.2),
		Vector2(hw * 0.9, hh), Vector2(-hw * 0.9, hh),
	])
	_shadow.position = Vector2(3, 8)
