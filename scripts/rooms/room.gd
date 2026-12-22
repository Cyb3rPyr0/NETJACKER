class_name Room
extends Node2D
## Base script for a hand-built room. Rooms are laid out with their top-left at (0, 0).
## Add doors later by placing Marker2D nodes under the "Doors" node.

@export var size: Vector2 = Vector2(1600, 900)


## Returns the room's rectangle in global coordinates.
func get_bounds() -> Rect2:
	return Rect2(global_position, size)


## Returns the global position where the player should start in this room.
func get_player_spawn() -> Vector2:
	var spawn: Marker2D = get_node("PlayerSpawn") as Marker2D
	return spawn.global_position
