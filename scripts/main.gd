extends Node2D
## Milestone 1 entry point: places the player in the starting room.

@onready var _room: Room = $StartRoom
@onready var _player: Player = $Player


func _ready() -> void:
	_player.teleport_to(_room.get_player_spawn())
	_player.set_camera_limits(_room.get_bounds())
