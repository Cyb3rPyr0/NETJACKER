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
	var size: int = int(weapon.get("magazine_size"))
	if _player != null:
		size += int(_player.get("magazine_delta"))
	return maxi(size, 1)


func refresh_ammo_cap() -> void:
	ammo = mini(ammo, _capacity())
	ammo_changed.emit(ammo, _capacity())

func fill_magazine() -> bool:
	if ammo >= _capacity():
		return false
	var was_reloading: bool = _reloading
	_reloading = false
	_reload_left = 0.0
	ammo = _capacity()
	ammo_changed.emit(ammo, _capacity())
	if was_reloading:
		reload_finished.emit()
	return true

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
	if bool(weapon.get("melee")):
		_swing(aim)
		return
	var shot: Area3D = PROJECTILE.instantiate() as Area3D
	var room: Node = _player.get_parent()
	room.add_child(shot)
	var offset: Vector3 = Vector3(aim.x, 0.0, aim.y) * Scale.metres(MUZZLE)
	shot.global_position = _player.global_position + offset + Vector3(0.0, 0.7, 0.0)
	shot.set("direction", Vector3(aim.x, 0.0, aim.y).normalized())
	shot.set("speed", float(weapon.get("bullet_speed")))
	shot.set("max_range", float(weapon.get("bullet_range")))
	var damage_mult: float = float(_player.get("gun_damage_mult")) if _player != null else 1.0
	if _player != null and int(_player.get("health")) <= 2:
		damage_mult *= 1.25
	var interval_mult: float = float(_player.get("fire_interval_mult")) if _player != null else 1.0
	shot.set("damage", float(weapon.get("damage")) * damage_mult)
	shot.set("homing", bool(_player.get("homing_shots")))
	shot.set("pierce", 1 if bool(_player.get("pierce_shots")) else 0)
	shot.set("knockback", float(weapon.get("knockback")))
	ammo -= 1
	_cooldown = float(weapon.get("fire_interval")) * interval_mult
	ammo_changed.emit(ammo, _capacity())
	Sfx.play(self, Sfx.SHOT, "PistolShotSfx")
	ShotFx.muzzle(room, shot.global_position, Vector3(aim.x, 0.0, aim.y))
	shot_fired.emit()

func _swing(aim: Vector2) -> void:
	var room: Node = _player.get_parent()
	var reach: float = Scale.metres(float(weapon.get("bullet_range")))
	var damage_mult: float = float(_player.get("gun_damage_mult"))
	var interval_mult: float = float(_player.get("fire_interval_mult"))
	if int(_player.get("health")) <= 2:
		damage_mult *= 1.25
	var damage: float = float(weapon.get("damage")) * damage_mult
	var knockback: float = float(weapon.get("knockback"))
	for node in get_tree().get_nodes_in_group("enemy"):
		_swing_hit(node, aim, reach, damage, knockback)
	for node in get_tree().get_nodes_in_group("breakable"):
		_swing_hit(node, aim, reach, damage, knockback)
	ammo -= 1
	_cooldown = float(weapon.get("fire_interval")) * interval_mult
	ammo_changed.emit(ammo, _capacity())
	Sfx.play(self, Sfx.SHOT, "PistolShotSfx")
	shot_fired.emit()
	if room != null:
		ShotFx.muzzle(room, _player.global_position + Vector3(aim.x, 0.7, aim.y), Vector3(aim.x, 0.0, aim.y))


func _swing_hit(node: Node, aim: Vector2, reach: float, damage: float, knockback: float) -> void:
	var body := node as Node3D
	if body == null or not body.has_method("take_damage"):
		return
	var offset := Vector2(body.global_position.x - _player.global_position.x, body.global_position.z - _player.global_position.z)
	if offset.length() > reach or offset.length() < 0.01:
		return
	if offset.normalized().dot(aim) < 0.35:
		return
	body.call("take_damage", damage, aim, knockback)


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
