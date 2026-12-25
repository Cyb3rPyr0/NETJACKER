extends Node3D
## Test-room guns. A hand reload fills the magazine plus the chambered round.
## An empty reload fills the magazine only.

signal ammo_changed(ammo: int, magazine_size: int)
signal reload_started(duration: float)
signal reload_finished
signal shot_fired
signal weapon_changed(display_name: String, weapon_id: String)

const Scale := preload("res://scripts/render/world_scale.gd")
const Sfx := preload("res://scripts/render/test_sfx.gd")
const ShotFx := preload("res://scripts/render/test_shot_fx.gd")
const PROJECTILE: PackedScene = preload("res://scenes/render/test_projectile.tscn")
const PISTOL: Resource = preload("res://data/weapons/pistol.tres")
const MUZZLE: float = 36.0

var ammo: int = 0
var weapon: Resource = PISTOL

var _cooldown: float = 0.0
var _reloading: bool = false
var _reload_left: float = 0.0
var _reload_target: int = 0

@onready var _player: CharacterBody3D = get_parent() as CharacterBody3D

func _ready() -> void:
	set_weapon(PISTOL)

func set_weapon(data: Resource, drop_previous: bool = false) -> void:
	if data == null:
		return
	var previous: Resource = weapon
	var changed: bool = previous != null and previous.resource_path != data.resource_path
	weapon = data
	_reloading = false
	ammo = int(weapon.get("magazine_size"))
	ammo_changed.emit(ammo, _capacity())
	weapon_changed.emit(str(weapon.get("display_name")), _weapon_id())
	if drop_previous and changed:
		var room: Node = _player.get_parent() if _player != null else null
		if room != null and room.has_method("drop_weapon"):
			room.call("drop_weapon", previous, _player.global_position)

func _magazine() -> int:
	return int(weapon.get("magazine_size"))

func _chamber() -> int:
	return int(weapon.get("chamber_bonus"))

func _capacity() -> int:
	return _magazine() + _chamber()

func _weapon_id() -> String:
	var path: String = weapon.resource_path
	return path.get_file().get_basename()

func _physics_process(delta: float) -> void:
	if bool(_player.get("dead")):
		return
	_cooldown = maxf(_cooldown - delta, 0.0)
	if _reloading:
		_reload_left -= delta
		if _reload_left <= 0.0:
			_reloading = false
			ammo = _reload_target
			ammo_changed.emit(ammo, _capacity())
			reload_finished.emit()
		return
	if Input.is_action_just_pressed("reload"):
		_start_reload()
		return
	if Input.is_action_pressed("shoot") and _cooldown <= 0.0:
		_fire()

func _fire() -> void:
	if ammo <= 0:
		_start_reload()
		return
	var aim: Vector2 = _player.get("aim_direction") as Vector2
	if aim == Vector2.ZERO:
		aim = Vector2.RIGHT
	var shot: Area3D = PROJECTILE.instantiate() as Area3D
	var room: Node = _player.get_parent()
	room.add_child(shot)
	var offset: Vector3 = Vector3(aim.x, 0.0, aim.y) * Scale.metres(MUZZLE)
	shot.global_position = _player.global_position + offset + Vector3(0.0, 0.7, 0.0)
	shot.set("direction", Vector3(aim.x, 0.0, aim.y).normalized())
	shot.set("speed", float(weapon.get("bullet_speed")))
	shot.set("max_range", float(weapon.get("bullet_range")))
	shot.set("damage", float(weapon.get("damage")))
	shot.set("knockback", float(weapon.get("knockback")))
	ammo -= 1
	_cooldown = float(weapon.get("fire_interval"))
	ammo_changed.emit(ammo, _capacity())
	Sfx.play(self, Sfx.SHOT, "PistolShotSfx")
	ShotFx.muzzle(room, shot.global_position, Vector3(aim.x, 0.0, aim.y))
	shot_fired.emit()

func _start_reload() -> void:
	if _reloading:
		return
	var target: int = _magazine() if ammo <= 0 else _capacity()
	if ammo >= target:
		return
	_reloading = true
	_reload_target = target
	_reload_left = float(weapon.get("reload_time"))
	Sfx.play(self, Sfx.RELOAD, "PistolReloadSfx")
	reload_started.emit(_reload_left)
