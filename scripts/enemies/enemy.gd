class_name Enemy
extends CharacterBody2D
## Base class for all enemies: health, knockback, hit flash, death burst, contact damage,
## room clamping and a procedural look (soft shadow + neon outline built from `Visual/Body`).
## Subclasses override `_think()` to return the velocity they want this frame.

signal died

const BLOOD_EFFECT: PackedScene = preload("res://scenes/effects/blood_impact.tscn")

@export var max_health: float = 3.0
@export var knockback_decay: float = 900.0
## Multiplies incoming knockback (heavy enemies use less than 1).
@export var knockback_scale: float = 1.0
@export var wall_margin: float = 48.0
@export var wander_distance: float = 150.0
## Half-hearts dealt to the player while overlapping `Hurtbox` (0 = no contact damage).
## A full heart is 2.
@export var contact_damage: int = 0
@export var outline_color: Color = Color(1.0, 0.7, 0.3, 1.0)
## Colour of the real light that comes from this enemy's glow.
@export var glow_color: Color = Color(1.0, 0.28, 0.12, 1.0)
## Optional scrap or health drops when this enemy dies.
@export var drop_table: DropTable

var health: float
var contact_active: bool = true

var _room: Room
var _knockback: Vector2 = Vector2.ZERO
var _wander_target: Vector2
var _wander_timer: float = 0.0
var _flash_tween: Tween

@onready var _visual: Node2D = $Visual
@onready var _hurtbox: Area2D = get_node_or_null("Hurtbox") as Area2D


func _ready() -> void:
	health = max_health
	add_to_group("enemies")
	var node: Node = get_parent()
	while node != null and _room == null:
		_room = node as Room
		node = node.get_parent()
	_wander_target = global_position
	_build_look()


func _physics_process(delta: float) -> void:
	var move_velocity: Vector2 = _think(delta)
	_knockback = _knockback.move_toward(Vector2.ZERO, knockback_decay * delta)
	velocity = move_velocity + _knockback
	move_and_slide()
	var clamped: bool = _clamp_to_room()
	_after_move(clamped)
	_check_contact()


## `knockback` is the push strength in px/s, set by the weapon that hit.
func take_damage(amount: float, hit_direction: Vector2, knockback: float = 0.0) -> void:
	if health <= 0.0:
		return
	health -= amount
	if health <= 0.0:
		_die(hit_direction)
		return
	_knockback = hit_direction.normalized() * knockback * knockback_scale
	_flash()


func get_player() -> Node2D:
	return get_tree().get_first_node_in_group("player") as Node2D


## Override: return the desired velocity (px/s) for this frame, before knockback.
func _think(_delta: float) -> Vector2:
	return Vector2.ZERO


## Override: called after movement. `clamped` is true if the room bounds pushed us back.
func _after_move(_clamped: bool) -> void:
	pass


## Override: called after this enemy damaged `player` through its hurtbox.
func _on_player_hit(_player: Node2D) -> void:
	pass


## Wander helper: returns a velocity toward a random nearby point.
func _wander(delta: float, speed: float) -> Vector2:
	_wander_timer -= delta
	if _wander_timer <= 0.0 or global_position.distance_to(_wander_target) < 6.0:
		_wander_timer = randf_range(1.0, 2.0)
		var offset: Vector2 = Vector2.from_angle(randf() * TAU) * randf_range(wander_distance * 0.4, wander_distance)
		_wander_target = _clamp_point(global_position + offset)
	if global_position.distance_to(_wander_target) >= 6.0:
		return global_position.direction_to(_wander_target) * speed
	return Vector2.ZERO


func _clamp_point(point: Vector2) -> Vector2:
	if _room == null:
		return point
	var bounds: Rect2 = _room.get_bounds().grow(-wall_margin)
	return Vector2(
		clampf(point.x, bounds.position.x, bounds.end.x),
		clampf(point.y, bounds.position.y, bounds.end.y)
	)


## Keeps the enemy inside its room. Returns true if the position had to be corrected.
func _clamp_to_room() -> bool:
	var clamped_pos: Vector2 = _clamp_point(global_position)
	if clamped_pos.distance_squared_to(global_position) < 0.0001:
		return false
	global_position = clamped_pos
	return true


## Adds `node` to the room (or current scene) at a global position. Safe to call from physics callbacks.
func _spawn_in_world(node: Node2D, world_pos: Vector2) -> void:
	var parent: Node = _room if _room != null else get_tree().current_scene
	if parent == null:
		node.queue_free()
		return
	var parent_2d: Node2D = parent as Node2D
	node.position = parent_2d.to_local(world_pos) if parent_2d != null else world_pos
	parent.add_child.call_deferred(node)


func _check_contact() -> void:
	if contact_damage <= 0 or not contact_active or _hurtbox == null:
		return
	for body: Node2D in _hurtbox.get_overlapping_bodies():
		if body.is_in_group("player") and body.has_method("take_damage"):
			body.call("take_damage", contact_damage, global_position.direction_to(body.global_position))
			_on_player_hit(body)
			return


func _die(hit_direction: Vector2) -> void:
	# Leave the group first so "all enemies dead" checks are correct inside `died` handlers.
	remove_from_group("enemies")
	var burst: CPUParticles2D = BLOOD_EFFECT.instantiate() as CPUParticles2D
	burst.amount = 30
	burst.spread = 180.0
	burst.rotation = hit_direction.angle() if hit_direction != Vector2.ZERO else 0.0
	_spawn_in_world(burst, global_position)
	if drop_table != null:
		var parent: Node = _room if _room != null else get_tree().current_scene
		drop_table.spawn(parent, global_position)
	died.emit()
	queue_free()


func _flash() -> void:
	if _flash_tween != null:
		_flash_tween.kill()
	_visual.modulate = Color(2.5, 0.2, 0.2, 1.0)
	_flash_tween = create_tween()
	_flash_tween.tween_property(_visual, "modulate", Color.WHITE, 0.15)


## Adds a soft shadow and a neon outline traced from the `Visual/Body` polygon.
func _build_look() -> void:
	var body: Polygon2D = _visual.get_node_or_null("Body") as Polygon2D
	var sprite: Sprite2D = _visual.get_node_or_null("Body") as Sprite2D
	var radius: float = 16.0
	var shape_node: CollisionShape2D = get_node_or_null("Shape") as CollisionShape2D
	if shape_node != null and shape_node.shape is CircleShape2D:
		radius = (shape_node.shape as CircleShape2D).radius

	var shadow: Polygon2D = Polygon2D.new()
	shadow.name = "Shadow"
	shadow.color = Color(0.0, 0.0, 0.0, 0.35)
	var points: PackedVector2Array = PackedVector2Array()
	for i: int in 16:
		var angle: float = TAU * float(i) / 16.0
		points.append(Vector2(cos(angle) * radius * 1.15, sin(angle) * radius * 0.5 + radius * 0.75))
	shadow.polygon = points
	add_child(shadow)
	move_child(shadow, 0)

	if body != null:
		var outline: Line2D = Line2D.new()
		outline.name = "Outline"
		outline.points = body.polygon
		outline.closed = true
		outline.width = 2.5
		outline.default_color = outline_color
		outline.joint_mode = Line2D.LINE_JOINT_ROUND
		body.add_child(outline)
	elif sprite != null:
		# Room lights shade the body. The painted glow stays a real light of its own.
		sprite.light_mask = 1
		_visual.light_mask = 1
		apply_lit_sprite(sprite)
	_add_glow_light()


## Puts a matching normal map on a sprite so room lights catch the body.
static func apply_lit_sprite(sprite: Sprite2D) -> void:
	if sprite == null or sprite.texture == null:
		return
	var diffuse: Texture2D = sprite.texture
	if diffuse is CanvasTexture:
		diffuse = (diffuse as CanvasTexture).diffuse_texture
	if diffuse == null:
		return
	var path: String = diffuse.resource_path
	if path.is_empty():
		return
	var normal_path: String = path.get_basename() + "_n.png"
	if not ResourceLoader.exists(normal_path):
		return
	var canvas := CanvasTexture.new()
	canvas.diffuse_texture = diffuse
	canvas.normal_texture = load(normal_path)
	sprite.texture = canvas


## The painted glow is also a real light, so it falls on the floor and nearby props.
func _add_glow_light() -> void:
	if get_node_or_null("GlowLight") != null:
		return
	var glow: PointLight2D = PointLight2D.new()
	glow.name = "GlowLight"
	glow.texture = _glow_texture()
	glow.color = glow_color
	glow.energy = 2.15
	glow.texture_scale = 2.45
	glow.shadow_enabled = false
	glow.position = _glow_source_position()
	add_child(glow)


## Sit the light on the painted glow, not the middle of the sprite.
func _glow_source_position() -> Vector2:
	var sprite: Sprite2D = _visual.get_node_or_null("Body") as Sprite2D
	if sprite == null:
		return Vector2.ZERO
	if sprite.texture == null:
		return sprite.position
	var source: Texture2D = sprite.texture
	if source is CanvasTexture:
		source = (source as CanvasTexture).diffuse_texture
	if source == null:
		return sprite.position
	var image: Image = source.get_image()
	if image == null:
		return sprite.position
	if image.is_compressed():
		image.decompress()
	var width: int = image.get_width()
	var height: int = image.get_height()
	var sum: Vector2 = Vector2.ZERO
	var weight_sum: float = 0.0
	for y: int in height:
		for x: int in width:
			var pixel: Color = image.get_pixel(x, y)
			if pixel.a < 0.2:
				continue
			var brightest: float = maxf(pixel.r, maxf(pixel.g, pixel.b))
			var darkest: float = minf(pixel.r, minf(pixel.g, pixel.b))
			if brightest < 0.55:
				continue
			var saturation: float = 0.0 if brightest <= 0.0 else (brightest - darkest) / brightest
			var orange: bool = pixel.r > 0.62 and pixel.r > pixel.g + 0.08 and pixel.r > pixel.b + 0.12
			var cyan: bool = pixel.b > 0.55 and pixel.g > 0.4 and pixel.b > pixel.r + 0.08
			if saturation < 0.35 or not (orange or cyan):
				continue
			var weight: float = brightest * pixel.a
			sum += Vector2(float(x) + 0.5, float(y) + 0.5) * weight
			weight_sum += weight
	if weight_sum <= 0.0:
		return sprite.position
	var local: Vector2 = (sum / weight_sum) - Vector2(float(width), float(height)) * 0.5
	if not sprite.centered:
		local = (sum / weight_sum)
	return sprite.position + local * sprite.scale


static var _glow_tex: Texture2D


static func _glow_texture() -> Texture2D:
	if _glow_tex != null:
		return _glow_tex
	var image: Image = Image.create(96, 96, false, Image.FORMAT_RGBA8)
	for y: int in 96:
		for x: int in 96:
			var dist: float = Vector2(x - 48, y - 48).length() / 48.0
			var alpha: float = clampf(1.0 - dist, 0.0, 1.0)
			alpha *= alpha
			image.set_pixel(x, y, Color(1, 1, 1, alpha))
	_glow_tex = ImageTexture.create_from_image(image)
	return _glow_tex
