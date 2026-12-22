class_name CharacterStats
extends Resource
## Stats for one playable character. Add new characters as new .tres files.

@export var display_name: String = "Basic"
## Health in half-hearts (6 = 3 hearts).
@export var max_health: int = 6
## Multiplies the base movement speed.
@export var speed_multiplier: float = 1.0
## Multiplies weapon damage.
@export var attack_multiplier: float = 1.0
## Dodges available before running out.
@export var dodge_count: int = 1
## Seconds for one spent dodge to refresh.
@export var dodge_refresh_time: float = 3.0
