class_name ShopStock
extends Resource
## Configurable shop inventory. Edit the .tres file to change what a shop sells.

@export var items: Array[ShopItemData] = []
## Each shop offers one of these, picked at random.
@export var weapons: Array[ShopItemData] = []
## Scrap cost of the robot part on the cybernetic stand.
@export var part_price: int = 25
## Scrap cost of the shop reroll.
@export var reroll_price: int = 10
