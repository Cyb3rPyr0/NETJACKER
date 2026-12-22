extends Node2D
## Entry point. The lounge is loaded here on its own and is never a room on the floor
## layout. A lounge door starts the current floor at room 1. Later doors can name
## another destination without sharing the floor load path.

const FloorManagerScript = preload("res://scripts/floor/floor_manager.gd")
const FloorGeneratorScript = preload("res://scripts/floor/floor_generator.gd")
const LocationMusicScript = preload("res://scripts/audio/location_music.gd")
const LOUNGE_SCENE: PackedScene = preload("res://scenes/lounge/lounge.tscn")
const PISTOL: Resource = preload("res://data/weapons/pistol.tres")
const DEATH_DELAY: float = 1.5
const LOUNGE_BOUNDS: Rect2 = Rect2(0, 0, 1152, 704)
## Player walks north out of the lounge, so they arrive through the south door of room 1.
const LOUNGE_ENTRY: Vector2i = Vector2i.DOWN

var _restarting: bool = false
var _in_lounge: bool = false
var _on_main_menu: bool = false
var _boss: Node = null
var _lounge: Lounge = null
var _exit_prompt: Label = null
var _music: LocationMusicScript = null

@onready var _player: Player = $Player
# Untyped on purpose: avoids depending on the HUD's global class cache.
@onready var _hud = $Hud
@onready var _floor: FloorManagerScript = $FloorManager
@onready var _pause: CanvasLayer = $PauseMenu
@onready var _main_menu: CanvasLayer = $MainMenu


func _ready() -> void:
	_music = LocationMusicScript.new()
	_music.name = "LocationMusic"
	add_child(_music)
	_hud.bind(_player.get_node("WeaponController"))
	_hud.bind_player(_player)
	_player.died.connect(_on_player_died)
	_floor.room_changed.connect(_on_room_changed)
	_pause.lounge_requested.connect(_on_pause_lounge)
	_pause.main_menu_requested.connect(_on_pause_main_menu)
	_main_menu.start_requested.connect(_on_menu_start)
	_main_menu.quit_requested.connect(_on_menu_quit)
	_show_main_menu()


func _process(_delta: float) -> void:
	if _exit_prompt == null or not _exit_prompt.visible or _in_lounge or _restarting or _on_main_menu:
		return
	if Input.is_action_just_pressed("interact"):
		_return_to_lounge()


func _show_main_menu() -> void:
	_on_main_menu = true
	_in_lounge = false
	_hide_exit_prompt()
	_unbind_boss()
	_hud.hide_boss()
	_hud.hide_banner()
	_hud.set_minimap_visible(false)
	_hud.visible = false
	_floor.stop()
	Run.reset()
	_player.revive()
	_player.visible = false
	_player.set_physics_process(false)
	_unload_lounge()
	_pause.set_allow_pause(false)
	_pause.set_in_lounge(false)
	_music.stop_music()
	_main_menu.show_menu()


func _on_menu_start() -> void:
	_main_menu.hide_menu()
	_on_main_menu = false
	_hud.visible = true
	_player.visible = true
	_player.set_physics_process(true)
	_pause.set_allow_pause(true)
	_enter_lounge()


func _on_menu_quit() -> void:
	get_tree().quit()


func _on_pause_lounge() -> void:
	if _on_main_menu or _in_lounge:
		return
	_return_to_lounge()


func _on_pause_main_menu() -> void:
	if _restarting:
		return
	_show_main_menu()


## Clears the run and puts the player in the lounge. The lounge scene is not part of any floor.
func _enter_lounge() -> void:
	_in_lounge = true
	_on_main_menu = false
	_hide_exit_prompt()
	_unbind_boss()
	_hud.hide_boss()
	_hud.hide_banner()
	_hud.set_minimap_visible(false)
	_hud.visible = true
	_floor.stop()
	Run.reset()
	_player.revive()
	_player.visible = true
	_player.set_physics_process(true)
	_player.get_node("WeaponController").call("set_weapon", PISTOL)
	_load_lounge()
	_lounge.prepare_exit()
	_player.teleport_to(_lounge.get_player_spawn())
	_player.set_camera_limits(LOUNGE_BOUNDS)
	_pause.set_allow_pause(true)
	_pause.set_in_lounge(true)
	_music.stop_music()


## Starts the floor named by the lounge door. The lounge is unloaded from view first.
func _start_run(destination: String = "floor_1") -> void:
	if not _in_lounge or _restarting:
		return
	_in_lounge = false
	# Hidden lounge walls still collide, and they sit on the same spot as floor rooms.
	_unload_lounge()
	_hud.set_minimap_visible(true)
	_hud.bind_floor(_floor)
	_pause.set_in_lounge(false)
	var layout: Resource = _layout_for(destination)
	_floor.start(layout, _player, LOUNGE_ENTRY)
	_music.play_location(destination)


## Puts the lounge in the tree so the player can walk around it.
func _load_lounge() -> void:
	if _lounge == null or not is_instance_valid(_lounge):
		_lounge = LOUNGE_SCENE.instantiate() as Lounge
		_lounge.run_requested.connect(_start_run)
	if _lounge.get_parent() == null:
		add_child(_lounge)
		move_child(_lounge, 0)
	_lounge.visible = true
	_lounge.process_mode = Node.PROCESS_MODE_INHERIT


## Takes the lounge out of the tree. `visible = false` does not turn off its walls.
func _unload_lounge() -> void:
	if _lounge == null or not is_instance_valid(_lounge):
		return
	_lounge.deactivate()
	_lounge.visible = false
	if _lounge.get_parent() != null:
		_lounge.get_parent().remove_child(_lounge)


func _layout_for(destination: String) -> Resource:
	match destination:
		"floor_1":
			return FloorGeneratorScript.generate(Run.rng)
		_:
			return FloorGeneratorScript.generate(Run.rng)


func _on_player_died() -> void:
	if _restarting or _in_lounge or _on_main_menu:
		return
	_restarting = true
	await get_tree().create_timer(DEATH_DELAY).timeout
	await _floor.fade_out()
	_enter_lounge()
	await _floor.fade_in()
	_restarting = false


func _return_to_lounge() -> void:
	if _restarting or _in_lounge or _on_main_menu:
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
