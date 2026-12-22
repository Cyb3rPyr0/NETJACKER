class_name AbilityData
extends Resource
## Data for the player's main ability. Create new abilities as .tres files in data/abilities/.

@export var display_name: String = "Cyber Pulse"
## Seconds to fully recharge after use.
@export var cooldown: float = 6.0
## Damage dealt to each enemy in range. 2 is one full heart of player health.
@export var damage: float = 2.0
## Blast radius in pixels.
@export var radius: float = 100.0
## Push applied to a hit enemy, as a starting speed in px/s.
@export var knockback: float = 160.0
## Scene spawned at the player when the ability fires. Root must have `execute(params)`.
@export var effect_scene: PackedScene
