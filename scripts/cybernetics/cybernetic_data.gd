class_name CyberneticData
extends Resource
## One cybernetic implant. Create new implants as .tres files in data/cybernetics/.
## Multipliers stack by multiplying together, so two implants both apply.

@export var id: String = ""
@export var display_name: String = "Cybernetic"
@export var description: String = ""
@export var buff_text: String = ""
@export var debuff_text: String = ""
## Multiplies the main ability recharge time. Below 1 is faster.
@export var ability_cooldown_multiplier: float = 1.0
## Multiplies the main ability blast radius.
@export var ability_radius_multiplier: float = 1.0
## Multiplies the main ability damage.
@export var ability_damage_multiplier: float = 1.0
## Optional replacement for the default main ability.
@export var ability_override: AbilityData
## When true, the pulse jumps once to the nearest other enemy.
@export var chain_pulse: bool = false
## Empty keeps the blast. "laser", "ghost", "freeze", "pull" or "mine" replaces Burst.
@export var ability_form: String = ""
## Multiplies how long a timed Burst lasts.
@export var ability_duration_multiplier: float = 1.0
