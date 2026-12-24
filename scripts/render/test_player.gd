extends CharacterBody3D
## Stand-in for the first 3D room. Movement only. No art, weapons, or combat.

const SPEED: float = 6.0

func _physics_process(_delta: float) -> void:
	var input_dir: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = Vector3(input_dir.x, 0.0, input_dir.y) * SPEED
	move_and_slide()
	if input_dir.length() > 0.1:
		look_at(global_position + Vector3(input_dir.x, 0.0, input_dir.y), Vector3.UP)
