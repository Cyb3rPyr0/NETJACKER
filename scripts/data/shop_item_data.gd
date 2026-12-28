class_name ShopItemData
extends Resource
## One item a shop can sell. Prices are in scrap.

enum Kind { HEALTH, WEAPON, CYBERNETIC, HEALTH_MODULE }

@export var kind: Kind = Kind.HEALTH
@export var display_name: String = "Heart"
@export var price: int = 4
## Chance that a shop has this item at all.
@export_range(0.0, 1.0) var chance: float = 1.0
## Half-hearts restored when `kind` is HEALTH. A full heart is 2.
@export var heal_amount: int = 2
@export var weapon: WeaponData
@export var cybernetic: Resource
@export var icon: Texture2D
