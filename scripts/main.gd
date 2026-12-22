extends Node2D
## Temporary entry point. Loads a hand-built room, places the player and binds the HUD.
## Debug builds: press F2 to cycle rooms until real room transitions exist.

const ROOMS: Array[PackedScene] = [
	preload("res://scenes/rooms/start_room.tscn"),
	preload("res://scenes/rooms/combat_room_1.tscn"),
]

var _room: Room
var _room_index: int = 0

@onready var _player: Player = $Player
# Untyped on purpose: avoids depending on the HUD's global class cache.
@onready var _hud = $Hud


func _ready() -> void:
	_hud.bind(_player.get_node("WeaponController"))
	_hud.bind_player(_player)
	_load_room(0)


func _unhandled_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if OS.is_debug_build() and key != null and key.pressed and not key.echo and key.keycode == KEY_F2:
		_load_room((_room_index + 1) % ROOMS.size())


func _load_room(index: int) -> void:
	if _room != null:
		_room.queue_free()
	_room_index = index
	_room = ROOMS[index].instantiate() as Room
	add_child(_room)
	move_child(_room, 0)
	_player.teleport_to(_room.get_player_spawn())
	_player.set_camera_limits(_room.get_bounds())
