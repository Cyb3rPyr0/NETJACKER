class_name BasicEnemy
extends Enemy
## Grunt: wanders inside its room, chases the player when close and hurts on contact.

@export var wander_speed: float = 60.0
@export var chase_speed: float = 100.0
@export var detection_range: float = 380.0


func _think(delta: float) -> Vector2:
	var player: Node2D = get_player()
	if player != null and global_position.distance_to(player.global_position) <= detection_range:
		return global_position.direction_to(player.global_position) * chase_speed
	return _wander(delta, wander_speed)
