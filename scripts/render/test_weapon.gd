extends Node3D
## Test-room pistol. Magazine is 7. Reload always fills to 7.

signal ammo_changed(ammo: int, magazine_size: int)
signal reload_started(duration: float)
signal reload_finished
signal shot_fired

const Scale := preload("res://scripts/render/world_scale.gd")
const PROJECTILE: PackedScene = preload("res://scenes/render/test_projectile.tscn")
const WEAPON: Resource = preload("res://data/weapons/pistol.tres")
const MUZZLE: float = 36.0

var ammo: int = 0

var _cooldown: float = 0.0
var _reloading: bool = false
var _reload_left: float = 0.0

@onready var _player: CharacterBody3D = get_parent() as CharacterBody3D

func _ready() -> void:
	ammo = int(WEAPON.get("magazine_size"))
	ammo_changed.emit(ammo, int(WEAPON.get("magazine_size")))

func _physics_process(delta: float) -> void:
	if bool(_player.get("dead")):
		return
	_cooldown = maxf(_cooldown - delta, 0.0)
	if _reloading:
		_reload_left -= delta
		if _reload_left <= 0.0:
			_reloading = false
			ammo = int(WEAPON.get("magazine_size"))
			ammo_changed.emit(ammo, int(WEAPON.get("magazine_size")))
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
	shot.set("speed", float(WEAPON.get("bullet_speed")))
	shot.set("max_range", float(WEAPON.get("bullet_range")))
	shot.set("damage", float(WEAPON.get("damage")))
	shot.set("knockback", float(WEAPON.get("knockback")))
	ammo -= 1
	_cooldown = float(WEAPON.get("fire_interval"))
	ammo_changed.emit(ammo, int(WEAPON.get("magazine_size")))
	shot_fired.emit()

func _start_reload() -> void:
	if _reloading or ammo >= int(WEAPON.get("magazine_size")):
		return
	_reloading = true
	_reload_left = float(WEAPON.get("reload_time"))
	reload_started.emit(_reload_left)
