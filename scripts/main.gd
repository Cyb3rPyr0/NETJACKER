extends Node2D
## Entry point. Starts floor 1, binds the HUD and handles the temporary death restart.

const FloorManagerScript = preload("res://scripts/floor/floor_manager.gd")
const FLOOR_1: Resource = preload("res://data/floors/floor_1.tres")
const DEATH_DELAY: float = 1.5

var _restarting: bool = false
var _boss: Node = null

@onready var _player: Player = $Player
# Untyped on purpose: avoids depending on the HUD's global class cache.
@onready var _hud = $Hud
@onready var _floor: FloorManagerScript = $FloorManager


func _ready() -> void:
	_hud.bind(_player.get_node("WeaponController"))
	_hud.bind_player(_player)
	_hud.bind_floor(_floor)
	_player.died.connect(_on_player_died)
	_floor.room_changed.connect(_on_room_changed)
	_floor.start(FLOOR_1, _player)


## TEMPORARY stand-in for the lounge (not built yet): after dying, fade out and restart
## floor 1 with a fresh run. Replace this with the trip back to the lounge later.
func _on_player_died() -> void:
	if _restarting:
		return
	_restarting = true
	await get_tree().create_timer(DEATH_DELAY).timeout
	await _floor.fade_out()
	Run.reset()
	_player.revive()
	var weapons: Node = _player.get_node("WeaponController")
	weapons.call("set_weapon", load("res://data/weapons/pistol.tres"))
	_hud.hide_banner()
	_floor.start(FLOOR_1, _player)
	_hud.bind_floor(_floor)
	await _floor.fade_in()
	_restarting = false


func _on_room_changed(_cell: Vector2i, room: Room) -> void:
	_unbind_boss()
	_hud.hide_boss()
	if room == null:
		return
	if not room.cleared.is_connected(_on_room_cleared):
		room.cleared.connect(_on_room_cleared)
	var boss: Node = _find_boss(room)
	if boss == null or room.is_cleared:
		return
	_boss = boss
	if boss.has_signal("health_changed"):
		boss.health_changed.connect(_on_boss_health_changed)
	if boss.has_signal("died"):
		boss.died.connect(_on_boss_died)
	_hud.show_boss("WARDEN", boss.get("health"), boss.get("max_health"))


func _on_room_cleared() -> void:
	var room: Room = _floor.current_room
	if room != null and room.is_in_group("boss_room"):
		_hud.hide_boss()
		_hud.show_banner("WARDEN DOWN")


func _on_boss_health_changed(health: float, max_health: float) -> void:
	_hud.show_boss("WARDEN", health, max_health)


func _on_boss_died() -> void:
	_hud.hide_boss()


func _find_boss(room: Room) -> Node:
	var enemies: Node = room.get_node_or_null("Enemies")
	if enemies == null:
		return null
	for enemy: Node in enemies.get_children():
		if enemy.is_in_group("boss"):
			return enemy
	return null


func _unbind_boss() -> void:
	if _boss == null:
		return
	if is_instance_valid(_boss):
		if _boss.has_signal("health_changed") and _boss.health_changed.is_connected(_on_boss_health_changed):
			_boss.health_changed.disconnect(_on_boss_health_changed)
		if _boss.has_signal("died") and _boss.died.is_connected(_on_boss_died):
			_boss.died.disconnect(_on_boss_died)
	_boss = null
