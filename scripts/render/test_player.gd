extends CharacterBody3D
## Test-room player. Dodge and health match the 2D player. Walk speed is 270.
## Drawing stays on the mesh. This script does not load sprites.

signal dodge_charges_changed(charges: int)
signal dodge_refresh_changed(progress: float, charges: int, max_charges: int)
signal health_changed(health: int, max_health: int)
signal died
signal ability_changed(progress: float, ready: bool)
signal shield_changed(active: bool)

const Scale := preload("res://scripts/render/world_scale.gd")
const BASE_SPEED: float = 270.0
const ACCELERATION: float = 2200.0
const FRICTION: float = 2600.0
const DODGE_DURATION: float = 0.2
const DODGE_SPEED: float = 620.0
const MAX_HEALTH: int = 6
const DODGE_COUNT: int = 1
const DODGE_REFRESH: float = 3.0
const OIL_SLOW: float = 0.5
const PULSE_COOLDOWN: float = 6.0
const PULSE_DAMAGE: float = 2.0
const PULSE_RADIUS: float = 100.0
const PULSE_KNOCKBACK: float = 160.0
const PulseScript := preload("res://scripts/render/test_pulse.gd")
const Sfx := preload("res://scripts/render/test_sfx.gd")
const KNOCKBACK_SPEED: float = 280.0
const KNOCKBACK_DECAY: float = 1400.0
const HIT_INVULNERABLE_TIME: float = 1.0
const HIT_FLASH_TIME: float = 0.18

var aim_direction: Vector2 = Vector2.RIGHT
var health: int = MAX_HEALTH
var max_health: int = MAX_HEALTH
var gun_damage_mult: float = 1.0
var homing_shots: bool = false
var pierce_shots: bool = false
var shop_discount: float = 0.0
var shielded: bool = false
var kill_heal_every: int = 0
var _kill_heal_count: int = 0
var _dodge_hits: Dictionary = {}
var fire_interval_mult: float = 1.0
var magazine_delta: int = 0
var _speed_mult: float = 1.0
var _dodge_refresh_mult: float = 1.0
var _pulse_chip_mult: float = 1.0
var _chain_pulse: bool = false
var dodge_charges: int = DODGE_COUNT
var dodge_max: int = DODGE_COUNT
var invulnerable: bool = false
var hit_invulnerable: bool = false
var dead: bool = false
var ability_ready: bool = true

var _oil_count: int = 0
var _ability_charge: float = PULSE_COOLDOWN
var _cooldown_mult: float = 1.0
var _radius_mult: float = 1.0
var _damage_mult: float = 1.0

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
var _textures: Dictionary = {}
var _anim: String = "idle"
var _anim_time: float = 0.0
var _fire_left: float = 0.0
var _pulse_left: float = 0.0
var _interact_left: float = 0.0
var _death_time: float = 0.0
var _reloading: bool = false
var _reload_duration: float = 1.2
var _reload_left: float = 0.0
const FIRE_TIME: float = 0.12
const PULSE_TIME: float = 0.30
const INTERACT_TIME: float = 0.24
const WALK_FPS: float = 10.0
const IDLE_FRAME_TIME: float = 0.55
const DEATH_FRAME_TIME: float = 0.12

func _ready() -> void:
	add_to_group("player")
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
	var weapon: Node = get_node_or_null("Weapon")
	if weapon != null:
		weapon.shot_fired.connect(_on_shot_fired)
		weapon.reload_started.connect(_on_reload_started)
		weapon.reload_finished.connect(_on_reload_finished)
	health_changed.emit(health, max_health)
	dodge_charges_changed.emit(dodge_charges)

func _physics_process(delta: float) -> void:
	if dead:
		velocity = Vector3.ZERO
		_death_time += delta
		_update_sprite(delta, Vector2.ZERO)
		return
	_update_dodge_refresh(delta)
	_update_ability(delta)
	_update_aim()
	var input_dir: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if Input.is_action_just_pressed("dodge"):
		_try_dodge(input_dir)
	if Input.is_action_just_pressed("ability"):
		_try_pulse()
	if Input.is_action_just_pressed("interact"):
		_interact_left = INTERACT_TIME
		_anim_time = 0.0

	if hit_invulnerable:
		_hit_invuln_left -= delta
		if _hit_invuln_left <= 0.0:
			hit_invulnerable = false
	if _hit_flash_left > 0.0:
		_hit_flash_left -= delta
		_paint_body(Color(1.8, 0.7, 0.7) if _hit_flash_left > 0.0 else Color.WHITE)
	_fire_left = maxf(_fire_left - delta, 0.0)
	_pulse_left = maxf(_pulse_left - delta, 0.0)
	_interact_left = maxf(_interact_left - delta, 0.0)
	if _reloading:
		_reload_left = maxf(_reload_left - delta, 0.0)

	if invulnerable:
		_dodge_time_left -= delta
		_move_velocity = _dodge_direction * DODGE_SPEED
		_knockback = Vector2.ZERO
		_dodge_strike()
		if _dodge_time_left <= 0.0:
			invulnerable = false
	else:
		var target: Vector2 = input_dir * BASE_SPEED * _speed_mult * _oil_multiplier()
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
	var frame: String = _frame_name(facing, delta, input_dir)
	_body.texture = _tex(frame)
	_body.flip_h = flip
	if _metal != null:
		_metal.albedo_texture = _body.texture
		_metal.normal_texture = _tex(frame + "_n")
	if _glow != null:
		_glow.texture = _tex(frame + "_e")
		_glow.flip_h = flip
		_glow.pixel_size = _body.pixel_size

func take_damage(amount: int, from_direction: Vector2 = Vector2.ZERO, _knockback_strength: float = 0.0) -> void:
	if dead or invulnerable or hit_invulnerable or amount <= 0:
		return
	if shielded:
		shielded = false
		shield_changed.emit(false)
		hit_invulnerable = true
		_hit_invuln_left = 0.4
		return
	health = maxi(health - amount, 0)
	health_changed.emit(health, max_health)
	if health <= 0:
		dead = true
		_death_time = 0.0
		invulnerable = true
		_paint_body(Color.WHITE)
		Sfx.play(self, Sfx.DEATH, "DeathSfx")
		died.emit()
		return
	if from_direction != Vector2.ZERO:
		_knockback = from_direction.normalized() * KNOCKBACK_SPEED
	hit_invulnerable = true
	_hit_invuln_left = HIT_INVULNERABLE_TIME
	_hit_flash_left = HIT_FLASH_TIME
	_anim_time = 0.0
	_paint_body(Color(1.8, 0.7, 0.7))
	Sfx.play(self, Sfx.HIT, "HitSfx")

func _on_shot_fired() -> void:
	_fire_left = FIRE_TIME
	_anim_time = 0.0

func _on_reload_started(duration: float) -> void:
	_reloading = true
	_reload_duration = maxf(duration, 0.05)
	_reload_left = _reload_duration
	_anim_time = 0.0

func _on_reload_finished() -> void:
	_reloading = false
	_reload_left = 0.0

func _tex(frame: String) -> Texture2D:
	if not _textures.has(frame):
		_textures[frame] = load(JACK + frame + ".png")
	return _textures[frame]

func _frame_name(facing: String, delta: float, input_dir: Vector2) -> String:
	_anim_time += delta
	if dead:
		var death_i: int = mini(int(_death_time / DEATH_FRAME_TIME), 3)
		return "death_%s_%d" % [facing, death_i]
	if _hit_flash_left > 0.0:
		var hit_i: int = 0 if _hit_flash_left > HIT_FLASH_TIME * 0.5 else 1
		return "hit_%s_%d" % [facing, hit_i]
	if invulnerable and _dodge_time_left > 0.0:
		var dodge_i: int = clampi(int((1.0 - _dodge_time_left / DODGE_DURATION) * 4.0), 0, 3)
		return "dodge_%s_%d" % [facing, dodge_i]
	if _reloading:
		var reload_i: int = clampi(int((1.0 - _reload_left / _reload_duration) * 4.0), 0, 3)
		return "reload_%s_%d" % [facing, reload_i]
	if _fire_left > 0.0:
		var fire_i: int = 0 if _fire_left > FIRE_TIME * 0.5 else 1
		return "fire_%s_%d" % [facing, fire_i]
	if _pulse_left > 0.0:
		var pulse_i: int = clampi(int((1.0 - _pulse_left / PULSE_TIME) * 3.0), 0, 2)
		return "pulse_%s_%d" % [facing, pulse_i]
	if _interact_left > 0.0:
		var interact_i: int = 0 if _interact_left > INTERACT_TIME * 0.5 else 1
		return "interact_%s_%d" % [facing, interact_i]
	if input_dir != Vector2.ZERO or _move_velocity.length() > 20.0:
		var walk_i: int = int(_anim_time * WALK_FPS) % 8
		return "walk_%s_%d" % [facing, walk_i]
	if int(_anim_time / IDLE_FRAME_TIME) % 2 == 0:
		return "idle_" + facing
	return "idle_%s_1" % facing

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

func _dodge_strike() -> void:
	for node in get_tree().get_nodes_in_group("enemy"):
		var body := node as Node3D
		if body == null or _dodge_hits.has(body):
			continue
		var dist: float = Vector2(body.global_position.x - global_position.x, body.global_position.z - global_position.z).length()
		if dist > 1.15 or not body.has_method("take_damage"):
			continue
		_dodge_hits[body] = true
		body.call("take_damage", 1.0, _dodge_direction, 40.0)


func _try_dodge(input_dir: Vector2) -> void:
	if invulnerable or dodge_charges <= 0:
		return
	_dodge_hits.clear()
	_dodge_direction = input_dir if input_dir != Vector2.ZERO else aim_direction
	if _dodge_direction == Vector2.ZERO:
		return
	_dodge_direction = _dodge_direction.normalized()
	_dodge_time_left = DODGE_DURATION
	invulnerable = true
	dodge_charges -= 1
	_refresh_progress = 0.0
	dodge_charges_changed.emit(dodge_charges)
	dodge_refresh_changed.emit(_refresh_progress, dodge_charges, dodge_max)

func _update_dodge_refresh(delta: float) -> void:
	if dodge_charges >= dodge_max:
		_refresh_progress = 0.0
		return
	_refresh_progress = minf(_refresh_progress + delta / (DODGE_REFRESH * _dodge_refresh_mult), 1.0)
	if _refresh_progress >= 1.0:
		dodge_charges += 1
		_refresh_progress = 0.0
		dodge_charges_changed.emit(dodge_charges)
	dodge_refresh_changed.emit(_refresh_progress, dodge_charges, dodge_max)

func can_heal() -> bool:
	return not dead and health < max_health

func heal(amount: int) -> void:
	if dead or amount <= 0:
		return
	health = mini(health + amount, max_health)
	health_changed.emit(health, max_health)

func revive() -> void:
	max_health = MAX_HEALTH
	health = max_health
	gun_damage_mult = 1.0
	homing_shots = false
	pierce_shots = false
	shop_discount = 0.0
	shielded = false
	kill_heal_every = 0
	_kill_heal_count = 0
	_dodge_hits.clear()
	fire_interval_mult = 1.0
	magazine_delta = 0
	_speed_mult = 1.0
	_dodge_refresh_mult = 1.0
	_pulse_chip_mult = 1.0
	_chain_pulse = false
	dead = false
	invulnerable = false
	hit_invulnerable = false
	_hit_invuln_left = 0.0
	_hit_flash_left = 0.0
	_knockback = Vector2.ZERO
	_move_velocity = Vector2.ZERO
	_dodge_time_left = 0.0
	_refresh_progress = 0.0
	_oil_count = 0
	dodge_max = DODGE_COUNT
	dodge_charges = dodge_max
	_death_time = 0.0
	_cooldown_mult = 1.0
	_radius_mult = 1.0
	_damage_mult = 1.0
	ability_ready = true
	_ability_charge = PULSE_COOLDOWN
	_paint_body(Color.WHITE)
	health_changed.emit(health, max_health)
	shield_changed.emit(false)
	dodge_charges_changed.emit(dodge_charges)
	ability_changed.emit(1.0, true)

func add_oil() -> void:
	_oil_count += 1

func remove_oil() -> void:
	_oil_count = maxi(_oil_count - 1, 0)

func equip_chip(data: Resource) -> void:
	if data == null or Run.has_chip(str(data.get("id"))):
		return
	_speed_mult *= float(data.get("speed_multiplier"))
	_dodge_refresh_mult *= float(data.get("dodge_refresh_multiplier"))
	gun_damage_mult *= float(data.get("gun_damage_multiplier"))
	fire_interval_mult *= float(data.get("fire_interval_multiplier"))
	if bool(data.get("homing")):
		homing_shots = true
	if bool(data.get("pierce")):
		pierce_shots = true
	shop_discount = maxf(shop_discount, float(data.get("shop_discount")))
	var bonus: int = int(data.get("dodge_bonus"))
	if bonus > 0:
		dodge_max += bonus
		dodge_charges += bonus
		dodge_charges_changed.emit(dodge_charges)
	magazine_delta += int(data.get("magazine_delta"))
	_pulse_chip_mult *= float(data.get("pulse_cooldown_multiplier"))
	var heal_every: int = int(data.get("kill_heal_every"))
	if heal_every > 0:
		kill_heal_every = heal_every if kill_heal_every <= 0 else mini(kill_heal_every, heal_every)
	Run.add_chip(data)
	var weapon: Node = get_node_or_null("Weapon")
	if weapon != null and weapon.has_method("refresh_ammo_cap"):
		weapon.call("refresh_ammo_cap")


func add_heart_container() -> bool:
	if dead or max_health >= 12:
		return false
	max_health += 2
	health = mini(health + 2, max_health)
	health_changed.emit(health, max_health)
	return true


func grant_shield() -> bool:
	if dead or shielded:
		return false
	shielded = true
	shield_changed.emit(true)
	return true

func fill_magazine() -> bool:
	if dead:
		return false
	var weapon: Node = get_node_or_null("Weapon")
	if weapon == null or not weapon.has_method("fill_magazine"):
		return false
	return bool(weapon.call("fill_magazine"))

func note_kill() -> void:
	if dead or kill_heal_every <= 0:
		return
	_kill_heal_count += 1
	if _kill_heal_count < kill_heal_every:
		return
	_kill_heal_count = 0
	heal(1)

func fill_pulse() -> bool:
	if dead or ability_ready:
		return false
	ability_ready = true
	_ability_charge = _ability_cooldown()
	ability_changed.emit(1.0, true)
	return true


func equip_cybernetic(data: Resource) -> void:
	if data == null:
		return
	if bool(data.get("chain_pulse")):
		_chain_pulse = true
	_cooldown_mult *= float(data.get("ability_cooldown_multiplier"))
	_radius_mult *= float(data.get("ability_radius_multiplier"))
	_damage_mult *= float(data.get("ability_damage_multiplier"))
	_cooldown_mult = maxf(_cooldown_mult, 0.15)
	_radius_mult = maxf(_radius_mult, 0.25)
	_damage_mult = maxf(_damage_mult, 0.25)
	if ability_ready:
		_ability_charge = _ability_cooldown()

func _oil_multiplier() -> float:
	return OIL_SLOW if _oil_count > 0 else 1.0

func _ability_cooldown() -> float:
	return maxf(PULSE_COOLDOWN * _cooldown_mult * _pulse_chip_mult, 0.2)

func _update_ability(delta: float) -> void:
	if ability_ready:
		return
	_ability_charge = minf(_ability_charge + delta, _ability_cooldown())
	if _ability_charge >= _ability_cooldown():
		ability_ready = true
	ability_changed.emit(_ability_charge / _ability_cooldown(), ability_ready)

func _try_pulse() -> void:
	if not ability_ready or dead:
		return
	ability_ready = false
	_ability_charge = 0.0
	_pulse_left = PULSE_TIME
	_anim_time = 0.0
	var pulse: Node3D = PulseScript.new() as Node3D
	get_parent().add_child(pulse)
	pulse.global_position = global_position
	pulse.call("execute", {
		"damage": PULSE_DAMAGE * _damage_mult,
		"radius": Scale.metres(PULSE_RADIUS * _radius_mult),
		"knockback": PULSE_KNOCKBACK,
		"chain": _chain_pulse,
	})
	ability_changed.emit(0.0, false)
