extends Node2D
## Entry point. The player starts in the lounge, runs floor 1, and returns to the lounge
## after death or after choosing to leave a beaten boss.

const FloorManagerScript = preload("res://scripts/floor/floor_manager.gd")
const FLOOR_1: Resource = preload("res://data/floors/floor_1.tres")
const LOUNGE_SCENE: PackedScene = preload("res://scenes/lounge/lounge.tscn")
const PISTOL: Resource = preload("res://data/weapons/pistol.tres")
const DEATH_DELAY: float = 1.5
const LOUNGE_BOUNDS: Rect2 = Rect2(0, 0, 1152, 704)

var _restarting: bool = false
var _in_lounge: bool = false
var _boss: Node = null
var _lounge: Lounge = null
var _exit_prompt: Label = null

@onready var _player: Player = $Player
# Untyped on purpose: avoids depending on the HUD's global class cache.
@onready var _hud = $Hud
@onready var _floor: FloorManagerScript = $FloorManager


func _ready() -> void:
	_hud.bind(_player.get_node("WeaponController"))
	_hud.bind_player(_player)
	_player.died.connect(_on_player_died)
	_floor.room_changed.connect(_on_room_changed)
	_enter_lounge()


func _process(_delta: float) -> void:
	if _exit_prompt == null or not _exit_prompt.visible or _in_lounge or _restarting:
		return
	if Input.is_action_just_pressed("interact"):
		_return_to_lounge()


## Clears the run and puts the player in the lounge.
func _enter_lounge() -> void:
	_in_lounge = true
	_hide_exit_prompt()
	_unbind_boss()
	_hud.hide_boss()
	_hud.hide_banner()
	_hud.set_minimap_visible(false)
	_floor.stop()
	Run.reset()
	_player.revive()
	_player.get_node("WeaponController").call("set_weapon", PISTOL)
	if _lounge == null or not is_instance_valid(_lounge):
		_lounge = LOUNGE_SCENE.instantiate() as Lounge
		_lounge.run_requested.connect(_start_run)
		add_child(_lounge)
		move_child(_lounge, 0)
	_lounge.visible = true
	_lounge.configure([])
	_lounge.activate()
	_player.teleport_to(_lounge.get_player_spawn())
	_player.set_camera_limits(LOUNGE_BOUNDS)


func _start_run() -> void:
	if not _in_lounge or _restarting:
		return
	_in_lounge = false
	if _lounge != null:
		_lounge.deactivate()
		_lounge.visible = false
	_hud.set_minimap_visible(true)
	_hud.bind_floor(_floor)
	_floor.start(FLOOR_1, _player)


func _on_player_died() -> void:
	if _restarting or _in_lounge:
		return
	_restarting = true
	await get_tree().create_timer(DEATH_DELAY).timeout
	await _floor.fade_out()
	_enter_lounge()
	await _floor.fade_in()
	_restarting = false


func _return_to_lounge() -> void:
	if _restarting or _in_lounge:
		return
	_restarting = true
	await _floor.fade_out()
	_enter_lounge()
	await _floor.fade_in()
	_restarting = false


func _on_room_changed(_cell: Vector2i, room: Room) -> void:
	_unbind_boss()
	_hud.hide_boss()
	_hide_exit_prompt()
	if room == null:
		return
	if not room.cleared.is_connected(_on_room_cleared):
		room.cleared.connect(_on_room_cleared)
	if room.is_in_group("boss_room") and room.is_cleared:
		_show_exit_prompt()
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
		_show_exit_prompt()


func _on_boss_health_changed(health: float, max_health: float) -> void:
	_hud.show_boss("WARDEN", health, max_health)


func _on_boss_died() -> void:
	_hud.hide_boss()


func _show_exit_prompt() -> void:
	if _exit_prompt == null:
		_exit_prompt = Label.new()
		_exit_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_exit_prompt.position = Vector2(340, 86)
		_exit_prompt.size = Vector2(600, 28)
		_exit_prompt.add_theme_color_override("font_color", Color(0.85, 1.0, 0.95, 1.0))
		_exit_prompt.add_theme_color_override("font_outline_color", Color.BLACK)
		_exit_prompt.add_theme_constant_override("outline_size", 5)
		_exit_prompt.add_theme_font_size_override("font_size", 18)
	var room: Room = _floor.current_room
	if room != null and _exit_prompt.get_parent() != room:
		if _exit_prompt.get_parent() != null:
			_exit_prompt.get_parent().remove_child(_exit_prompt)
		room.add_child(_exit_prompt)
	_exit_prompt.text = "E / A  RETURN TO THE LOUNGE"
	_exit_prompt.visible = true


func _hide_exit_prompt() -> void:
	if _exit_prompt != null:
		_exit_prompt.visible = false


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
