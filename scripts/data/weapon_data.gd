class_name WeaponData
extends Resource
## Data for one weapon. Create new weapons as .tres files in data/weapons/.

@export var display_name: String = "Pistol"
## A line about the weapon, shown when it is picked up.
@export var description: String = ""
## Shows the description in place of the plain stats when standing by the weapon.
@export var brief: bool = false
## When true, the weapon swings in front of the player instead of firing a bullet.
@export var melee: bool = false
## Bullets per shot. Each one deals `damage`.
@export var pellets: int = 1
## Full width of the random shot cone, in degrees.
@export var spread_degrees: float = 0.0
## Added to the cone while full-auto fire is held. The first shot is not affected.
@export var auto_spread_degrees: float = 0.0
@export var damage: float = 1.0
## Rounds in a full magazine. Zero means the weapon needs no ammo.
@export var magazine_size: int = 7
## Extra round that can be held in the chamber after a manual top-up reload.
@export var chamber_bonus: int = 1
## Seconds between shots.
@export var fire_interval: float = 0.25
@export var reload_time: float = 1.2
@export var bullet_speed: float = 700.0
## Distance in pixels before the bullet disappears.
@export var bullet_range: float = 700.0
## Push applied to a hit enemy, as a starting speed in px/s. 120 is a very small shove.
@export var knockback: float = 120.0
