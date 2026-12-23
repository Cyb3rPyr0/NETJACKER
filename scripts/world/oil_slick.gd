class_name OilSlick
extends Area2D
## Visible oil on the floor. Walking through it slows the player and kicks up splashes.

const SLICK_TEX: Texture2D = preload("res://assets/sprites/scrapyard/oil_slick.png")

var _sprite: Sprite2D
var _particles: CPUParticles2D
var _walker: Node2D


func _ready() -> void:
	add_to_group("oil_slick")
	collision_layer = 0
	collision_mask = 2
	monitoring = true
	monitorable = false
	z_index = 0
	z_as_relative = true
	if get_node_or_null("CollisionShape2D") == null:
		var shape: CollisionShape2D = CollisionShape2D.new()
		shape.name = "CollisionShape2D"
		var circle: CircleShape2D = CircleShape2D.new()
		circle.radius = 46.0
		shape.shape = circle
		add_child(shape)
	_sprite = get_node_or_null("Sprite") as Sprite2D
	if _sprite == null:
		_sprite = Sprite2D.new()
		_sprite.name = "Sprite"
		add_child(_sprite)
	_sprite.texture = SLICK_TEX
	_sprite.z_index = 0
	_sprite.z_as_relative = true
	_sprite.centered = true
	_sprite.scale = Vector2(1.15, 1.15)
	_sprite.modulate = Color(1.15, 1.08, 0.95, 1)
	_ensure_particles()
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)
	if not body_exited.is_connected(_on_body_exited):
		body_exited.connect(_on_body_exited)


func _physics_process(_delta: float) -> void:
	if _particles == null:
		return
	_refresh_walker()
	var walking: bool = false
	if _walker != null and is_instance_valid(_walker):
		var speed: float = 0.0
		if _walker is CharacterBody2D:
			speed = (_walker as CharacterBody2D).velocity.length()
		walking = speed > 18.0
		_particles.global_position = _walker.global_position + Vector2(0, 8)
	_particles.emitting = walking


func _refresh_walker() -> void:
	for body: Node2D in get_overlapping_bodies():
		if body != null and body.has_method("add_oil"):
			if _walker != body:
				body.call("add_oil")
				_walker = body
			return
	if _walker != null and is_instance_valid(_walker) and _walker.has_method("remove_oil"):
		_walker.call("remove_oil")
	_walker = null


func _ensure_particles() -> void:
	_particles = get_node_or_null("WalkSplashes") as CPUParticles2D
	if _particles == null:
		_particles = CPUParticles2D.new()
		_particles.name = "WalkSplashes"
		add_child(_particles)
	_particles.emitting = false
	_particles.amount = 28
	_particles.lifetime = 0.45
	_particles.one_shot = false
	_particles.explosiveness = 0.08
	_particles.local_coords = false
	_particles.direction = Vector2(0, -1)
	_particles.spread = 80.0
	_particles.gravity = Vector2(0, 50)
	_particles.initial_velocity_min = 36.0
	_particles.initial_velocity_max = 88.0
	_particles.scale_amount_min = 1.3
	_particles.scale_amount_max = 2.4
	_particles.color = Color(1, 1, 1, 1)
	_particles.texture = _droplet_texture()
	_particles.z_index = 0
	_particles.z_as_relative = true
	_particles.light_mask = 0
	var ramp: Gradient = Gradient.new()
	ramp.colors = PackedColorArray([
		Color(1.0, 0.78, 0.28, 1.0),
		Color(0.22, 0.16, 0.10, 0.0),
	])
	_particles.color_ramp = ramp


func _droplet_texture() -> Texture2D:
	var image: Image = Image.create(16, 16, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	for y: int in 16:
		for x: int in 16:
			var dist: float = Vector2(float(x) - 7.5, float(y) - 7.5).length()
			if dist <= 6.6:
				var alpha: float = clampf(1.0 - dist / 6.6, 0.2, 1.0)
				image.set_pixel(x, y, Color(1, 1, 1, alpha))
	return ImageTexture.create_from_image(image)


func _on_body_entered(body: Node) -> void:
	if body != null and body.has_method("add_oil") and _walker != body:
		body.call("add_oil")
		_walker = body as Node2D


func _on_body_exited(body: Node) -> void:
	if body == _walker:
		if body != null and body.has_method("remove_oil"):
			body.call("remove_oil")
		_walker = null
		if _particles != null:
			_particles.emitting = false
