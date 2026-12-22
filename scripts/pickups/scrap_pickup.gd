class_name ScrapPickup
extends Pickup
## Adds scrap to the current run.


func _collect(_player: Node) -> bool:
	Run.add_scrap(amount)
	return true
