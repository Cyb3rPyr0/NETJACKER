class_name ShopRoom
extends Room
## Enemy-free shop. Stock comes from a ShopStock resource so prices and items stay editable.

const DEFAULT_STOCK: ShopStock = preload("res://data/shops/floor_1_shop.tres")
const OFFER_SCRIPT: Script = preload("res://scripts/shop/shop_offer.gd")

@export var stock: ShopStock = DEFAULT_STOCK

var _offers: Array[ShopOffer] = []
var _prompt: Label
var _message_left: float = 0.0


func _ready() -> void:
	super._ready()
	add_to_group("shop_room")
	if stock == null:
		stock = DEFAULT_STOCK
	_spawn_offers()
	_prompt = Label.new()
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.position = Vector2(276, 118)
	_prompt.size = Vector2(600, 28)
	_prompt.add_theme_color_override("font_color", Color(0.85, 1.0, 0.95, 1.0))
	_prompt.add_theme_color_override("font_outline_color", Color.BLACK)
	_prompt.add_theme_constant_override("outline_size", 5)
	_prompt.add_theme_font_size_override("font_size", 18)
	_prompt.text = ""
	_prompt.visible = false
	add_child(_prompt)


func _physics_process(delta: float) -> void:
	if _message_left > 0.0:
		_message_left -= delta
		if _message_left <= 0.0:
			_prompt.text = ""
			_prompt.visible = false
	var player: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	for stand: ShopOffer in _offers:
		stand.set_name_visible(stand.is_player_close(player))
	var offer: ShopOffer = _closest_offer(player)
	if offer != null and not offer.sold and _message_left <= 0.0:
		_prompt.text = "E / A  BUY %s  ·  %d SCRAP" % [offer.item.display_name.to_upper(), offer.item.price]
		_prompt.visible = true
	elif _message_left <= 0.0:
		_prompt.text = ""
		_prompt.visible = false
	if offer != null and Input.is_action_just_pressed("interact"):
		_message_left = 1.4
		_prompt.text = offer.try_buy(player)
		_prompt.visible = _prompt.text != ""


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
