extends StaticBody3D
## The casino prize wheel. A shot makes it slow to a stop.

var _piece: Node3D


func bind(piece: Node3D) -> void:
	_piece = piece


func take_damage(_amount: float, _dir: Vector2 = Vector2.ZERO, _knockback: float = 0.0) -> void:
	if _piece == null:
		return
	var spin := _piece.get_node_or_null("WheelSpin")
	if spin != null:
		spin.call("brake")
