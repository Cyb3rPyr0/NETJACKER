extends CharacterBody3D
## Test-room player. Dodge and health match the 2D player. Walk speed is 270.
## Drawing stays on the mesh. This script does not load sprites.

signal dodge_charges_changed(charges: int)
signal dodge_refresh_changed(progress: float, charges: int, max_charges: int)
signal health_changed(health: int, max_health: int)

const Scale := preload("res://scripts/render/world_scale.gd")
const BASE_SPEED: float = 270.0
const ACCELERATION: float = 2200.0
const FRICTION: float = 2600.0
const DODGE_DURATION: float = 0.2
const DODGE_SPEED: float = 620.0
const MAX_HEALTH: int = 6
const DODGE_COUNT: int = 1
const DODGE_REFRESH: float = 3.0
const KNOCKBACK_SPEED: float = 280.0
const KNOCKBACK_DECAY: float = 1400.0
const HIT_INVULNERABLE_TIME: float = 1.0
const HIT_FLASH_TIME: float = 0.18

var aim_direction: Vector2 = Vector2.RIGHT
var health: int = MAX_HEALTH
var dodge_charges: int = DODGE_COUNT
var invulnerable: bool = false
var hit_invulnerable: bool = false

var _move_velocity: Vector2 = Vector2.ZERO
var _knockback: Vector2 = Vector2.ZERO
var _hit_invuln_left: float = 0.0
var _hit_flash_left: float = 0.0
var _dodge_time_left: float = 0.0
var _dodge_direction: Vector2 = Vector2.ZERO
var _refresh_progress: float = 0.0
var _camera: Camera3D

const JACK: String = "res://assets/sprites/jack_pistol/"
const SECTORS: Array[String] = ["e", "se", "s", "sw", "w", "nw", "n", "ne"]

@onready var _body: Sprite3D = $Body
var _metal: StandardMaterial3D
var _glow: Sprite3D
var _anim_time: float = 0.0

func _ready() -> void:
	_camera = get_viewport().get_camera_3d()
	_metal = StandardMaterial3D.new()
	_metal.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	_metal.alpha_scissor_threshold = 0.5
	_metal.metallic = 0.42
	_metal.roughness = 0.72
	_metal.albedo_color = Color(1.45, 1.42, 1.48)
	_metal.metallic_specular = 0.22
	_metal.normal_enabled = true
	_metal.emission_enabled = false
	_metal.cull_mode = BaseMaterial3D.CULL_DISABLED
	_metal.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_body.material_override = _metal
	_body.shaded = true
	_body.layers = 2
	_glow = Sprite3D.new()
	_glow.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	_glow.shaded = false
	_glow.pixel_size = _body.pixel_size
	_glow.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	_glow.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_glow.modulate = Color(0.85, 1.15, 1.25)
	_glow.layers = 2
	_body.add_child(_glow)
	health_changed.emit(health, MAX_HEALTH)
	dodge_charges_changed.emit(dodge_charges)

func _physics_process(delta: float) -> void:
	_update_dodge_refresh(delta)
	_update_aim()
	var input_dir: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if Input.is_action_just_pressed("dodge"):
		_try_dodge(input_dir)

	if hit_invulnerable:
		_hit_invuln_left -= delta
		if _hit_invuln_left <= 0.0:
			hit_invulnerable = false
	if _hit_flash_left > 0.0:
		_hit_flash_left -= delta
		_paint_body(Color(1.8, 0.7, 0.7) if _hit_flash_left > 0.0 else Color.WHITE)

	if invulnerable:
		_dodge_time_left -= delta
		_move_velocity = _dodge_direction * DODGE_SPEED
		_knockback = Vector2.ZERO
		if _dodge_time_left <= 0.0:
			invulnerable = false
	else:
		var target: Vector2 = input_dir * BASE_SPEED
		var rate: float = ACCELERATION if input_dir != Vector2.ZERO else FRICTION
		_move_velocity = _move_velocity.move_toward(target, rate * delta)

	_knockback = _knockback.move_toward(Vector2.ZERO, KNOCKBACK_DECAY * delta)
	var pushed: Vector2 = _move_velocity + _knockback
	velocity = Vector3(Scale.metres(pushed.x), 0.0, Scale.metres(pushed.y))
	move_and_slide()
	_move_velocity = Vector2(velocity.x, velocity.z) * Scale.PIXELS_PER_METRE - _knockback

	_update_sprite(delta, input_dir)

func _update_sprite(delta: float, input_dir: Vector2) -> void:
	var sector: int = int(round(aim_direction.angle() / (PI / 4.0))) % 8
	if sector < 0:
		sector += 8
	var facing: String = SECTORS[sector]
	var flip: bool = facing in ["w", "sw", "nw"]
	if facing == "w":
		facing = "e"
	elif facing == "sw":
		facing = "se"
	elif facing == "nw":
		facing = "ne"
	var path: String = JACK + "idle_" + facing + ".png"
	_body.texture = load(path)
	_body.flip_h = flip
	if _metal != null:
		_metal.albedo_texture = _body.texture
		_metal.normal_texture = load(JACK + "idle_" + facing + "_n.png")
	if _glow != null:
		_glow.texture = load(JACK + "idle_" + facing + "_e.png")
		_glow.flip_h = flip
		_glow.pixel_size = _body.pixel_size

func take_damage(amount: int, from_direction: Vector2 = Vector2.ZERO, _knockback_strength: float = 0.0) -> void:
	if invulnerable or hit_invulnerable or amount <= 0:
		return
	health = maxi(health - amount, 0)
	health_changed.emit(health, MAX_HEALTH)
	if from_direction != Vector2.ZERO:
		_knockback = from_direction.normalized() * KNOCKBACK_SPEED
	hit_invulnerable = true
	_hit_invuln_left = HIT_INVULNERABLE_TIME
	_hit_flash_left = HIT_FLASH_TIME
	_paint_body(Color(1.8, 0.7, 0.7))

func _paint_body(color: Color) -> void:
	if _body != null:
		_body.modulate = Color.WHITE
	if _metal != null:
		_metal.albedo_color = color * Color(1.45, 1.42, 1.48)

func _update_aim() -> void:
	if _camera == null:
		_camera = get_viewport().get_camera_3d()
	if _camera == null:
		return
	var mouse: Vector2 = get_viewport().get_mouse_position()
	var origin: Vector3 = _camera.project_ray_origin(mouse)
	var ray: Vector3 = _camera.project_ray_normal(mouse)
	if absf(ray.y) < 0.0001:
		return
	var hit_y: float = global_position.y
	var distance: float = (hit_y - origin.y) / ray.y
	if distance <= 0.0:
		return
	var point: Vector3 = origin + ray * distance
	var flat: Vector2 = Vector2(point.x - global_position.x, point.z - global_position.z)
	if flat.length() > 0.05:
		aim_direction = flat.normalized()

func _try_dodge(input_dir: Vector2) -> void:
	if invulnerable or dodge_charges <= 0:
		return
	_dodge_direction = input_dir if input_dir != Vector2.ZERO else aim_direction
	if _dodge_direction == Vector2.ZERO:
		return
	_dodge_direction = _dodge_direction.normalized()
	_dodge_time_left = DODGE_DURATION
	invulnerable = true
	dodge_charges -= 1
	_refresh_progress = 0.0
	dodge_charges_changed.emit(dodge_charges)
	dodge_refresh_changed.emit(_refresh_progress, dodge_charges, DODGE_COUNT)

func _update_dodge_refresh(delta: float) -> void:
	if dodge_charges >= DODGE_COUNT:
		_refresh_progress = 0.0
		return
	_refresh_progress = minf(_refresh_progress + delta / DODGE_REFRESH, 1.0)
	if _refresh_progress >= 1.0:
		dodge_charges += 1
		_refresh_progress = 0.0
		dodge_charges_changed.emit(dodge_charges)
	dodge_refresh_changed.emit(_refresh_progress, dodge_charges, DODGE_COUNT)
