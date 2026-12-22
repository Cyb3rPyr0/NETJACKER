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
		_set_occluder(Vector2(circle_radius * 2.0, circle_radius * 2.0))
	else:
		_circle.disabled = true
		_rect.disabled = false
		var rect: RectangleShape2D = _rect.shape as RectangleShape2D
		if rect == null:
			rect = RectangleShape2D.new()
			_rect.shape = rect
		rect.size = collision_size
		_set_shadow(collision_size.x, collision_size.y * 0.55)
		_set_occluder(collision_size)


func _set_shadow(width: float, height: float) -> void:
	ScrapyardLight.apply_shadow(_shadow, width, height)


func _set_occluder(size: Vector2) -> void:
	var occluder: LightOccluder2D = get_node_or_null("Occluder") as LightOccluder2D
	if occluder == null:
		occluder = ScrapyardLight.make_occluder(size)
		add_child(occluder)
		return
	var poly: OccluderPolygon2D = occluder.occluder
	if poly == null:
		poly = OccluderPolygon2D.new()
		occluder.occluder = poly
	var half: Vector2 = size * 0.5
	poly.polygon = PackedVector2Array([
		Vector2(-half.x, -half.y), Vector2(half.x, -half.y),
		Vector2(half.x, half.y), Vector2(-half.x, half.y),
	])
