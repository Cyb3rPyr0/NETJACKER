extends Node
## Holds the state of the current run. Scrap and items are lost when the run ends.

signal scrap_changed(scrap: int)

var scrap: int = 0


func add_scrap(amount: int) -> void:
	scrap += amount
	scrap_changed.emit(scrap)


## Spends scrap if the player can afford it. Returns whether it was spent.
func spend_scrap(amount: int) -> bool:
	if amount > scrap:
		return false
	scrap -= amount
	scrap_changed.emit(scrap)
	return true


## Clears everything for a fresh run.
func reset() -> void:
	scrap = 0
	scrap_changed.emit(scrap)
