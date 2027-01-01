class_name ChipData
extends Resource
## One passive cybernetic, shown as a computer chip. Lost when the run ends.
## A chip with part_slot set is a body mod instead, and only one fits in that slot.

@export var id: String = ""
@export var display_name: String = "Chip"
@export var description: String = ""
@export var speed_multiplier: float = 1.0
@export var dodge_refresh_multiplier: float = 1.0
@export var gun_damage_multiplier: float = 1.0
@export var fire_interval_multiplier: float = 1.0
@export var magazine_delta: int = 0
@export var pulse_cooldown_multiplier: float = 1.0
@export var homing: bool = false
@export var pierce: bool = false
@export var shop_discount: float = 0.0
@export var dodge_bonus: int = 0
@export var kill_heal_every: int = 0
## Robot slot this part fits. Empty for a plain chip. Special effects live in robot_parts.gd.
@export var part_slot: String = ""


## Body mods share this resource, but they are not chips.
func is_body_mod() -> bool:
	return part_slot != ""
