class_name ShopItemData
extends Resource
## One item a shop can sell. Prices are in scrap.

enum Kind { HEALTH, WEAPON, CYBERNETIC }

@export var kind: Kind = Kind.HEALTH
@export var display_name: String = "Heart"
@export var price: int = 4
## Half-hearts restored when `kind` is HEALTH. A full heart is 2.
@export var heal_amount: int = 2
@export var weapon: WeaponData
@export var cybernetic: Resource
@export var icon: Texture2D
