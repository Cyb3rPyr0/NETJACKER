class_name Player
extends CharacterBody2D
## Top-down player: movement, mouse aim, dodge dash and camera.

signal dodged
signal dodge_charges_changed(charges: int)
## Health is in half-hearts (6 = 3 hearts).
signal health_changed(health: int, max_health: int)
## `progress` is 0.0 to 1.0 for the charge currently refreshing (1.0 when all charges are ready).
signal dodge_refresh_changed(progress: float, charges: int, max_charges: int)
## Emitted once when health reaches 0.
signal died
## `progress` is 0.0 to 1.0 (1.0 when the main ability is ready).
signal ability_changed(progress: float, ready: bool, display_name: String)

const BASE_SPEED: float = 240.0
const OIL_SLOW: float = 0.5
const ACCELERATION: float = 2200.0
const FRICTION: float = 2600.0
const DODGE_DURATION: float = 0.2
const DODGE_SPEED: float = 620.0
const HIT_INVULNERABLE_TIME: float = 1.0
const HIT_FLASH_TIME: float = 0.18
const BLINK_INTERVAL: float = 0.08
const KNOCKBACK_SPEED: float = 280.0
const KNOCKBACK_DECAY: float = 1400.0
const HIT_COLOR: Color = Color(1.0, 0.2, 0.2, 1.0)
const DEFAULT_STATS: CharacterStats = preload("res://data/characters/basic.tres")
const DEATH_SFX: AudioStream = preload("res://assets/audio/death-powerdown.ogg")
const JACK_DIR: String = "res://assets/sprites/jack/"
## Eight aim sectors, starting at east and turning clockwise on screen.
const SECTOR_NAMES: Array[String] = ["e", "se", "s", "sw", "w", "nw", "n", "ne"]
const WALK_FPS: float = 10.0
const AFTERIMAGE_GAP: float = 0.04

@export var stats: CharacterStats = DEFAULT_STATS

## Current health in half-hearts.
var health: int = 0
var aim_direction: Vector2 = Vector2.RIGHT
## True only during the dodge dash.
var invulnerable: bool = false
## True for a short time after being hit (separate from the dodge flag).
var hit_invulnerable: bool = false
var dead: bool = false
var dodge_charges: int = 0
var _oil_count: int = 0

var _move_velocity: Vector2 = Vector2.ZERO
var _knockback: Vector2 = Vector2.ZERO
var _hit_invuln_left: float = 0.0
var _hit_flash_left: float = 0.0

var _dodge_time_left: float = 0.0
var _dodge_direction: Vector2 = Vector2.ZERO
var _refresh_progress: float = 0.0
var _stick_aiming: bool = false
var _last_mouse_pos: Vector2 = Vector2.ZERO
var _facing_left: bool = false
var _anim_time: float = 0.0
var _face_sector: int = 0
var _afterimage_left: float = 0.0
var _idle: Dictionary = {}
var _walk: Dictionary = {}
var _dodge: Dictionary = {}

## Cybernetics equipped this run. Cleared on revive so a new run starts clean.
var equipped_cybernetics: Array[CyberneticData] = []

@onready var _aim_indicator: Node2D = $AimIndicator
@onready var _body_sprite: Sprite2D = $Body
@onready var _camera: Camera2D = $Camera2D
@onready var _ability: AbilityController = $AbilityController

var _death_sfx: AudioStreamPlayer


func _ready() -> void:
	add_to_group("player")
	if stats == null:
		stats = DEFAULT_STATS
	health = stats.max_health
	dodge_charges = stats.dodge_count
	_camera.enabled = true
	_body_sprite.light_mask = 1
	_death_sfx = AudioStreamPlayer.new()
	_death_sfx.name = "DeathSfx"
	_death_sfx.stream = DEATH_SFX
	_death_sfx.bus = "Master"
	add_child(_death_sfx)
	_load_jack_frames()
	if _ability != null:
		_ability.bind(self)
		if not _ability.ability_changed.is_connected(_on_ability_changed):
			_ability.ability_changed.connect(_on_ability_changed)
	dodge_charges_changed.emit(dodge_charges)
	emit_state()


func _physics_process(delta: float) -> void:
	_update_dodge_refresh(delta)
	_update_hit_state(delta)
	_knockback = _knockback.move_toward(Vector2.ZERO, KNOCKBACK_DECAY * delta)

	if dead:
		_move_velocity = _move_velocity.move_toward(Vector2.ZERO, FRICTION * delta)
	else:
		_update_aim()
		var input_dir: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
		if Input.is_action_just_pressed("dodge"):
			_try_dodge(input_dir)
		if Input.is_action_just_pressed("ability") and _ability != null:
			_ability.try_activate()
		if _ability != null:
			_ability.tick(delta)

		if invulnerable:
			_dodge_time_left -= delta
			_move_velocity = _dodge_direction * DODGE_SPEED
			if _dodge_time_left <= 0.0:
				invulnerable = false
		else:
			var target: Vector2 = input_dir * BASE_SPEED * stats.speed_multiplier * _oil_multiplier()
			var rate: float = ACCELERATION if input_dir != Vector2.ZERO else FRICTION
			_move_velocity = _move_velocity.move_toward(target, rate * delta)

	velocity = _move_velocity + _knockback
	move_and_slide()
	# Keep walls from building up hidden speed in either component.
	_move_velocity = velocity - _knockback
	_update_body_anim(delta)


## Damage in half-hearts. A full heart is 2. `from_direction` points from the
## attacker towards the player, so knockback pushes along it.
func take_damage(amount: int, from_direction: Vector2 = Vector2.ZERO) -> void:
	if dead or invulnerable or hit_invulnerable or amount <= 0:
		return
	health = maxi(health - amount, 0)
	health_changed.emit(health, stats.max_health)
	_knockback = from_direction.normalized() * KNOCKBACK_SPEED
	hit_invulnerable = true
	_hit_invuln_left = HIT_INVULNERABLE_TIME
	_hit_flash_left = HIT_FLASH_TIME
	if health <= 0:
		_die()


## Brings the player back at full health with everything reset.
func revive() -> void:
	health = stats.max_health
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
	dodge_charges = stats.dodge_count
	equipped_cybernetics.clear()
	modulate = Color.WHITE
	if _ability != null:
		_ability.apply_cybernetics(equipped_cybernetics)
		_ability.reset()
	var weapons: Node = get_node_or_null("WeaponController")
	if weapons != null:
		weapons.process_mode = Node.PROCESS_MODE_INHERIT
		var current_weapon: Variant = weapons.get("weapon")
		if current_weapon != null:
			weapons.call("set_weapon", current_weapon)
	dodge_charges_changed.emit(dodge_charges)
	emit_state()


func add_oil() -> void:
	_oil_count += 1


func remove_oil() -> void:
	_oil_count = maxi(_oil_count - 1, 0)


func oil_slowed() -> bool:
	return _oil_count > 0


func _oil_multiplier() -> float:
	return OIL_SLOW if _oil_count > 0 else 1.0


func _die() -> void:
	dead = true
	invulnerable = false
	hit_invulnerable = false
	_hit_invuln_left = 0.0
	_dodge_time_left = 0.0
	var weapons: Node = get_node_or_null("WeaponController")
	if weapons != null:
		weapons.process_mode = Node.PROCESS_MODE_DISABLED
	modulate = Color(1.0, 1.0, 1.0, 0.45)
	if _death_sfx != null:
		_death_sfx.play()
	died.emit()


## Runs the post-hit timer plus the red flash and blink.
func _update_hit_state(delta: float) -> void:
	if dead or not hit_invulnerable:
		return
	_hit_invuln_left -= delta
	if _hit_invuln_left <= 0.0:
		hit_invulnerable = false
		modulate = Color.WHITE
		return
	if _hit_flash_left > 0.0:
		_hit_flash_left -= delta
		modulate = HIT_COLOR
	else:
		var visible_phase: bool = int(_hit_invuln_left / BLINK_INTERVAL) % 2 == 0
		modulate = Color(1.0, 1.0, 1.0, 1.0 if visible_phase else 0.3)


## Moves the player instantly and snaps the camera to the new position.
func teleport_to(pos: Vector2) -> void:
	global_position = pos
	_camera.reset_smoothing()


func set_camera_limits(rect: Rect2) -> void:
	_camera.limit_left = int(rect.position.x)
	_camera.limit_top = int(rect.position.y)
	_camera.limit_right = int(rect.end.x)
	_camera.limit_bottom = int(rect.end.y)


## Right stick aims while it is pushed. Otherwise the mouse aims, once it moves.
func _update_aim() -> void:
	var stick: Vector2 = Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down")
	var mouse_pos: Vector2 = get_viewport().get_mouse_position()
	if stick != Vector2.ZERO:
		_stick_aiming = true
		aim_direction = stick.normalized()
	elif mouse_pos != _last_mouse_pos:
		_stick_aiming = false
	if not _stick_aiming:
		var to_mouse: Vector2 = get_global_mouse_position() - global_position
		if to_mouse.length_squared() > 1.0:
			aim_direction = to_mouse.normalized()
	_last_mouse_pos = mouse_pos
	_aim_indicator.rotation = aim_direction.angle()
	if absf(aim_direction.x) > 0.05:
		_facing_left = aim_direction.x < 0.0
	# The pistol is drawn in the character art, so the old separate gun stays hidden.
	_aim_indicator.scale.y = -1.0 if _facing_left else 1.0


## Eight-direction idle, walk and dodge. West-facing art is the east art mirrored.
func _update_body_anim(delta: float) -> void:
	_face_sector = _stable_sector(aim_direction)
	var moving: bool = not dead and _move_velocity.length() > 24.0 and not invulnerable
	_anim_time += delta * (WALK_FPS if moving else 2.2)
	_body_sprite.texture = _lit_texture(_texture_for_sector(_face_sector, moving, invulnerable))
	_body_sprite.flip_h = _sector_flipped(_face_sector)
	var bob: float = sin(_anim_time) * (2.2 if moving else 1.0)
	if invulnerable:
		bob = 0.0
	_body_sprite.position = Vector2(0.0, -42.0 + bob)
	_body_sprite.rotation = 0.0
	if invulnerable:
		_body_sprite.scale = Vector2(1.06, 0.94)
		_afterimage_left -= delta
		if _afterimage_left <= 0.0:
			_afterimage_left = AFTERIMAGE_GAP
			_spawn_afterimage()
	else:
		_body_sprite.scale = Vector2.ONE
		_afterimage_left = 0.0


func _load_jack_frames() -> void:
	for source: String in ["e", "se", "s", "ne", "n"]:
		_idle[source] = load(JACK_DIR + "idle_%s.png" % source)
		_dodge[source] = load(JACK_DIR + "dodge_%s.png" % source)
		var frames: Array[Texture2D] = []
		for i: int in 4:
			frames.append(load(JACK_DIR + "walk_%s_%d.png" % [source, i]))
		_walk[source] = frames


var _lit: Dictionary = {}


func _lit_texture(diffuse: Texture2D) -> Texture2D:
	if diffuse == null:
		return null
	var path: String = diffuse.resource_path
	if _lit.has(path):
		return _lit[path] as Texture2D
	var canvas := CanvasTexture.new()
	canvas.diffuse_texture = diffuse
	var normal_path: String = path.get_basename() + "_n.png"
	if ResourceLoader.exists(normal_path):
		canvas.normal_texture = load(normal_path)
	_lit[path] = canvas
	return canvas


func _texture_for_sector(sector: int, moving: bool, dodging: bool) -> Texture2D:
	var source: String = _source_for_sector(sector)
	if dodging:
		return _dodge[source] as Texture2D
	if moving:
		var frames: Array = _walk[source]
		var index: int = int(_anim_time) % frames.size()
		return frames[index] as Texture2D
	return _idle[source] as Texture2D


func _source_for_sector(sector: int) -> String:
	match SECTOR_NAMES[sector]:
		"w":
			return "e"
		"sw":
			return "se"
		"nw":
			return "ne"
		_:
			return SECTOR_NAMES[sector]


func _sector_flipped(sector: int) -> bool:
	var name: String = SECTOR_NAMES[sector]
	return name == "w" or name == "sw" or name == "nw"


func _sector_from_dir(dir: Vector2) -> int:
	if dir == Vector2.ZERO:
		return _face_sector
	var step: float = PI / 4.0
	var index: int = int(round(dir.angle() / step))
	return posmod(index, 8)


func _stable_sector(dir: Vector2) -> int:
	var raw: int = _sector_from_dir(dir)
	if raw == _face_sector or dir == Vector2.ZERO:
		return _face_sector
	var center: float = float(_face_sector) * (PI / 4.0)
	if absf(angle_difference(dir.angle(), center)) > (PI / 4.0) + 0.16:
		return raw
	return _face_sector


func _spawn_afterimage() -> void:
	var ghost: Sprite2D = Sprite2D.new()
	ghost.texture = _body_sprite.texture
	ghost.flip_h = _body_sprite.flip_h
	ghost.centered = true
	ghost.top_level = true
	ghost.z_index = -1
	ghost.modulate = Color(0.35, 0.95, 1.0, 0.4)
	add_child(ghost)
	ghost.global_position = _body_sprite.global_position
	ghost.global_rotation = 0.0
	var tween: Tween = ghost.create_tween()
	tween.tween_property(ghost, "modulate:a", 0.0, 0.16)
	tween.tween_callback(ghost.queue_free)


func _try_dodge(input_dir: Vector2) -> void:
	if invulnerable or dodge_charges <= 0:
		return
	_dodge_direction = input_dir if input_dir != Vector2.ZERO else aim_direction
	_dodge_time_left = DODGE_DURATION
	invulnerable = true
	dodge_charges -= 1
	dodge_charges_changed.emit(dodge_charges)
	_emit_dodge_refresh()
	dodged.emit()


func can_heal() -> bool:
	return health < stats.max_health


## Restores health in half-hearts, up to the maximum.
func heal(amount: int) -> void:
	health = mini(health + amount, stats.max_health)
	health_changed.emit(health, stats.max_health)


## Seconds for one dodge charge to refresh. Cybernetics and powerups will adjust this later.
func get_dodge_refresh_time() -> float:
	return stats.dodge_refresh_time


## Re-sends the current health and dodge state so a HUD can initialise itself.
func emit_state() -> void:
	health_changed.emit(health, stats.max_health)
	_emit_dodge_refresh()
	if _ability != null:
		_ability.emit_state()


## Equips a cybernetic for this run. Reward and shop code can call this later.
## Equipping the same id again replaces that implant. Pass null to do nothing.
func equip_cybernetic(data: Resource) -> void:
	if data == null:
		return
	var cyber: CyberneticData = data as CyberneticData
	if cyber == null:
		return
	var replaced: bool = false
	if cyber.id != "":
		for i: int in equipped_cybernetics.size():
			if equipped_cybernetics[i].id == cyber.id:
				equipped_cybernetics[i] = cyber
				replaced = true
				break
	if not replaced:
		equipped_cybernetics.append(cyber)
	if _ability != null:
		_ability.apply_cybernetics(equipped_cybernetics)


func get_equipped_cybernetics() -> Array[CyberneticData]:
	return equipped_cybernetics


func _on_ability_changed(progress: float, ready: bool, display_name: String) -> void:
	ability_changed.emit(progress, ready, display_name)


func _emit_dodge_refresh() -> void:
	var progress: float = 1.0
	if dodge_charges < stats.dodge_count:
		progress = clampf(_refresh_progress / maxf(get_dodge_refresh_time(), 0.01), 0.0, 1.0)
	dodge_refresh_changed.emit(progress, dodge_charges, stats.dodge_count)


func _update_dodge_refresh(delta: float) -> void:
	if dodge_charges >= stats.dodge_count:
		_refresh_progress = 0.0
		return
	_refresh_progress += delta
	if _refresh_progress >= get_dodge_refresh_time():
		_refresh_progress = 0.0
		dodge_charges += 1
		dodge_charges_changed.emit(dodge_charges)
	_emit_dodge_refresh()
