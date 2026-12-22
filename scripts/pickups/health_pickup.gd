class_name HealthPickup
extends Pickup
## Heals the player (amount is in half-hearts). Stays on the floor while the player is full.


func _collect(player: Node) -> bool:
	if not player.has_method("can_heal") or not player.can_heal():
		return false
	player.heal(amount)
	return true
