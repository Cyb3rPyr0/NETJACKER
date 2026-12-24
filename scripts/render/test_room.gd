extends Node3D
## First visual test room. Floor, walls, light, shadows, and player systems.

func _ready() -> void:
	var hud: CanvasLayer = $Hud
	hud.bind($Player, $Player/Weapon)
