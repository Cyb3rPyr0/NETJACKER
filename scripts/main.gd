extends Node2D
## Entry point. Starts floor 1, binds the HUD and handles the temporary death restart.

const FloorManagerScript = preload("res://scripts/floor/floor_manager.gd")
const FLOOR_1: Resource = preload("res://data/floors/floor_1.tres")
const DEATH_DELAY: float = 1.5

var _restarting: bool = false

@onready var _player: Player = $Player
# Untyped on purpose: avoids depending on the HUD's global class cache.
@onready var _hud = $Hud
@onready var _floor: FloorManagerScript = $FloorManager


func _ready() -> void:
	_hud.bind(_player.get_node("WeaponController"))
	_hud.bind_player(_player)
	_player.died.connect(_on_player_died)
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
	_floor.start(FLOOR_1, _player)
	await _floor.fade_in()
	_restarting = false
