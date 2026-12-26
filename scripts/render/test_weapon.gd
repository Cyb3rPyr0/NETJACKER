extends Node3D
## Test-room guns. A hand reload fills the magazine plus the chambered round.
## An empty reload fills the magazine only. Blades use no ammo.

signal ammo_changed(ammo: int, magazine_size: int)
signal reload_started(duration: float)
signal reload_finished
signal shot_fired
signal weapon_changed(display_name: String, weapon_id: String)

const Scale := preload("res://scripts/render/world_scale.gd")
const Sfx := preload("res://scripts/render/test_sfx.gd")
const ShotFx := preload("res://scripts/render/test_shot_fx.gd")
## Number keys swap the held weapon in debug builds, to look at each one.
const DEBUG_KEYS: Array[String] = ["pistol", "rifle", "mac10", "ak47", "shotgun", "katana"]
const PROJECTILE: PackedScene = preload("res://scenes/render/test_projectile.tscn")
const PISTOL: Resource = preload("res://data/weapons/pistol.tres")
const Slash := preload("res://scripts/render/test_slash.gd")
## Bullets fly at this height, where every enemy can be hit.
const FLIGHT_HEIGHT: float = 0.7

var ammo: int = 0
var weapon: Resource = PISTOL

var _cooldown: float = 0.0
var _reloading: bool = false
var _reload_left: float = 0.0
var _reload_target: int = 0

@onready var _player: CharacterBody3D = get_parent() as CharacterBody3D

func _ready() -> void:
	set_weapon(PISTOL)

func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo or not OS.is_debug_build() or bool(_player.get("dead")):
		return
	var slot: int = key.physical_keycode - KEY_1
	if slot >= 0 and slot < DEBUG_KEYS.size():
		set_weapon(load("res://data/weapons/%s.tres" % DEBUG_KEYS[slot]))

func set_weapon(data: Resource, drop_previous: bool = false) -> void:
	if data == null:
		return
	var previous: Resource = weapon
	var changed: bool = previous != null and previous.resource_path != data.resource_path
	weapon = data
	if _reloading:
		_reloading = false
		reload_finished.emit()
	ammo = int(weapon.get("magazine_size"))
	ammo_changed.emit(ammo, _capacity())
	weapon_changed.emit(str(weapon.get("display_name")), _weapon_id())
	if _player != null:
		_player.call("hold_weapon", _weapon_id())
	if drop_previous and changed:
		var room: Node = _player.get_parent() if _player != null else null
		if room != null and room.has_method("drop_weapon"):
			room.call("drop_weapon", previous, _player.global_position)

func _uses_ammo() -> bool:
	return int(weapon.get("magazine_size")) > 0

func _magazine() -> int:
	var size: int = int(weapon.get("magazine_size"))
	if size <= 0:
		return 0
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
	if ammo <= 0 and _uses_ammo():
		_start_reload()
		return
	var aim: Vector2 = _player.get("aim_direction") as Vector2
	if aim == Vector2.ZERO:
		aim = Vector2.RIGHT
	if bool(weapon.get("melee")):
		_swing(aim)
		return
	var room: Node = _player.get_parent()
	var barrel: Vector3 = _player.call("aim_weapon", aim) as Vector3
	var line: Vector3 = _shot_line(barrel, aim)
	var start: Vector3 = _clear_start(barrel)
	var damage_mult: float = float(_player.get("gun_damage_mult"))
	if int(_player.get("health")) <= 2:
		damage_mult *= 1.25
	var spread: float = deg_to_rad(float(weapon.get("spread_degrees")))
	var pellets: int = maxi(int(weapon.get("pellets")), 1)
	for i in pellets:
		var shot: Area3D = PROJECTILE.instantiate() as Area3D
		shot.set("lift", barrel.y - start.y)
		if pellets > 1:
			shot.set("bolt_size", 0.75)
			shot.set("bolt_glow", 0.35)
		else:
			shot.set("bolt_size", clampf(0.78 + 0.2 * float(weapon.get("damage")), 0.8, 1.2))
		shot.set("direction", line.rotated(Vector3.UP, randf_range(-0.5, 0.5) * spread))
		shot.set("speed", float(weapon.get("bullet_speed")))
		shot.set("max_range", float(weapon.get("bullet_range")))
		shot.set("damage", float(weapon.get("damage")) * damage_mult)
		shot.set("homing", bool(_player.get("homing_shots")))
		shot.set("pierce", 1 if bool(_player.get("pierce_shots")) else 0)
		shot.set("knockback", float(weapon.get("knockback")))
		room.add_child(shot)
		shot.global_position = start
	ammo -= 1
	_cooldown = float(weapon.get("fire_interval")) * float(_player.get("fire_interval_mult"))
	ammo_changed.emit(ammo, _capacity())
	Sfx.play(self, Sfx.SHOT, "PistolShotSfx")
	ShotFx.muzzle(room, barrel, line)
	shot_fired.emit()

## From the barrel to the cursor, so the shot lands where the player points. Straight ahead when the cursor is too close.
func _shot_line(barrel: Vector3, aim: Vector2) -> Vector3:
	var ahead := Vector3(aim.x, 0.0, aim.y).normalized()
	var to_cursor: Vector3 = _player.global_position + ahead * float(_player.get("aim_distance")) - barrel
	to_cursor.y = 0.0
	if to_cursor.length() < 1.0 or to_cursor.normalized().dot(ahead) < 0.5:
		return ahead
	return to_cursor.normalized()

## The barrel tip, pulled back when a wall or enemy is already closer than the tip.
func _clear_start(barrel: Vector3) -> Vector3:
	var chest: Vector3 = _player.global_position + Vector3(0.0, FLIGHT_HEIGHT, 0.0)
	var tip := Vector3(barrel.x, chest.y, barrel.z)
	var ray := PhysicsRayQueryParameters3D.create(chest, tip, 1, [_player.get_rid()])
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(ray)
	if hit.is_empty():
		return tip
	return (hit["position"] as Vector3).move_toward(chest, 0.05)

func _swing(aim: Vector2) -> void:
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
	if _uses_ammo():
		ammo -= 1
	_cooldown = float(weapon.get("fire_interval")) * interval_mult
	ammo_changed.emit(ammo, _capacity())
	Slash.spawn(_player, aim, float(_player.call("swing_weapon", aim)), reach)
	shot_fired.emit()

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
	if _reloading or not _uses_ammo():
		return
	var target: int = _magazine() if ammo <= 0 else _capacity()
	if ammo >= target:
		return
	_reloading = true
	_reload_target = target
	_reload_left = float(weapon.get("reload_time"))
	Sfx.play(self, Sfx.RELOAD, "PistolReloadSfx")
	reload_started.emit(_reload_left)
