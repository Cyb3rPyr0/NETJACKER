class_name ShopRoom
extends Room
## Enemy-free shop. Stock comes from a ShopStock resource so prices and items stay editable.

const DEFAULT_STOCK: ShopStock = preload("res://data/shops/floor_1_shop.tres")
const OFFER_SCRIPT: Script = preload("res://scripts/shop/shop_offer.gd")

@export var stock: ShopStock = DEFAULT_STOCK

var _offers: Array[ShopOffer] = []
var _message_left: float = 0.0
var _message_offer: ShopOffer = null


func _ready() -> void:
	super._ready()
	add_to_group("shop_room")
	if stock == null:
		stock = DEFAULT_STOCK
	_spawn_offers()


func _physics_process(delta: float) -> void:
	if _message_left > 0.0:
		_message_left -= delta
		if _message_left <= 0.0 and _message_offer != null:
			_message_offer.set_result("")
			_message_offer = null
	var player: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	for stand: ShopOffer in _offers:
		stand.set_name_visible(stand.is_player_close(player))
	var offer: ShopOffer = _closest_offer(player)
	if offer != null and Input.is_action_just_pressed("interact"):
		_message_left = 1.4
		_message_offer = offer
		offer.set_result(offer.try_buy(player))


func _spawn_offers() -> void:
	var slots: Array[Vector2] = [Vector2(400, 250), Vector2(576, 250), Vector2(752, 250)]
	if has_method("get_offer_slots"):
		var generated: Variant = call("get_offer_slots")
		if generated is Array and not generated.is_empty():
			slots.clear()
			for slot: Variant in generated:
				slots.append(slot)
	var count: int = mini(stock.items.size(), slots.size())
	for i: int in count:
		var data: ShopItemData = stock.items[i]
		if data == null:
			continue
		var offer: ShopOffer = OFFER_SCRIPT.new() as ShopOffer
		offer.name = "Offer%d" % (i + 1)
		offer.position = slots[i]
		add_child(offer)
		offer.setup(data)
		if has_meta("painted_room"):
			offer.scale = Vector2(1.8, 1.8)
		_offers.append(offer)


func _closest_offer(player: Node2D) -> ShopOffer:
	if player == null:
		return null
	var best: ShopOffer = null
	var best_dist: float = INF
	for offer: ShopOffer in _offers:
		if not offer.is_player_close(player):
			continue
		var dist: float = offer.global_position.distance_to(player.global_position)
		if dist < best_dist:
			best = offer
			best_dist = dist
	return best
