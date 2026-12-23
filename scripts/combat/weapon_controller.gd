class_name WeaponController
extends Node2D
## Handles all fire/reload input, ammo and bullet spawning.
## Meant to be a child of the Player. Reads `aim_direction`, `stats.attack_multiplier`
## and `global_position` from its parent (duck-typed).

signal weapon_changed(weapon: WeaponData)
signal ammo_changed(ammo: int, magazine_size: int)
signal reload_started(duration: float)
signal reload_finished

const PROJECTILE_SCENE: PackedScene = preload("res://scenes/combat/projectile.tscn")
const DEFAULT_WEAPON: WeaponData = preload("res://data/weapons/pistol.tres")
const PISTOL_PATH: String = "res://data/weapons/pistol.tres"
const PISTOL_SHOT_SFX: AudioStream = preload("res://assets/audio/pistol-shot.ogg")
const PISTOL_RELOAD_SFX: AudioStream = preload("res://assets/audio/pistol-reload.ogg")
const MUZZLE_OFFSET: float = 36.0

@export var weapon: WeaponData = DEFAULT_WEAPON

var ammo: int = 0

var _cooldown: float = 0.0
var _reloading: bool = false
var _reload_left: float = 0.0
var _reload_target: int = 0
var _reload_sfx: AudioStreamPlayer


func _ready() -> void:
	if weapon == null:
		weapon = DEFAULT_WEAPON
	ammo = weapon.magazine_size
	_reload_sfx = AudioStreamPlayer.new()
	_reload_sfx.name = "PistolReloadSfx"
	_reload_sfx.stream = PISTOL_RELOAD_SFX
	_reload_sfx.bus = "Master"
	add_child(_reload_sfx)


func _physics_process(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)

	if _reloading:
		_reload_left -= delta
		if _reload_left <= 0.0:
			_finish_reload()
		return

	if Input.is_action_just_pressed("reload"):
		_try_manual_reload()
		if _reloading:
			return

	if Input.is_action_pressed("shoot") and _cooldown <= 0.0 and ammo > 0:
		_fire()


func emit_state() -> void:
	weapon_changed.emit(weapon)
	ammo_changed.emit(ammo, weapon.magazine_size)


func set_weapon(new_weapon: WeaponData) -> void:
	if new_weapon == null:
		return
	weapon = new_weapon
	ammo = weapon.magazine_size
	_reloading = false
	_reload_left = 0.0
	_cooldown = 0.0
	emit_state()


func _fire() -> void:
	var owner_node: Node = get_parent()
	var direction: Vector2 = owner_node.get("aim_direction") as Vector2
	if direction == Vector2.ZERO:
		return
	direction = direction.normalized()

	var multiplier: float = 1.0
	var stats: Object = owner_node.get("stats") as Object
	if stats != null:
		multiplier = stats.get("attack_multiplier") as float

	var bullet: Projectile = PROJECTILE_SCENE.instantiate() as Projectile
	bullet.damage = weapon.damage * multiplier
	bullet.direction = direction
	bullet.speed = weapon.bullet_speed
	bullet.max_range = weapon.bullet_range
	bullet.knockback = weapon.knockback
	get_tree().current_scene.add_child(bullet)
	bullet.global_position = global_position + direction * MUZZLE_OFFSET

	_cooldown = weapon.fire_interval
	ammo -= 1
	ammo_changed.emit(ammo, weapon.magazine_size)
	_play_pistol_shot()
	if ammo <= 0:
		_start_reload(weapon.magazine_size)


func _try_manual_reload() -> void:
	if _reloading:
		return
	if ammo <= 0:
		_start_reload(weapon.magazine_size)
	elif ammo < weapon.magazine_size + weapon.chamber_bonus:
		_start_reload(weapon.magazine_size + weapon.chamber_bonus)


func _start_reload(target_ammo: int) -> void:
	_reloading = true
	_reload_left = weapon.reload_time
	_reload_target = target_ammo
	_play_pistol_reload()
	reload_started.emit(weapon.reload_time)


func _is_pistol() -> bool:
	return weapon != null and (weapon.resource_path == PISTOL_PATH or weapon.display_name == "Pistol")


func _play_pistol_shot() -> void:
	if not _is_pistol():
		return
	var shot: AudioStreamPlayer = AudioStreamPlayer.new()
	shot.name = "PistolShotSfx"
	shot.stream = PISTOL_SHOT_SFX
	shot.bus = "Master"
	add_child(shot)
	shot.finished.connect(shot.queue_free)
	shot.play()


func _play_pistol_reload() -> void:
	if not _is_pistol() or _reload_sfx == null:
		return
	_reload_sfx.play()


func _finish_reload() -> void:
	_reloading = false
	_reload_left = 0.0
	ammo = _reload_target
	ammo_changed.emit(ammo, weapon.magazine_size)
	reload_finished.emit()
