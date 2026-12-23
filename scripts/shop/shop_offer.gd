class_name ShopOffer
extends Area2D
## One shop stand. The player buys it with the interact action while standing close.

signal purchased(offer: ShopOffer)

const BUY_RANGE: float = 72.0

var item: ShopItemData
var sold: bool = false

var _icon: Sprite2D
var _name_label: Label
var _price_label: Label


func setup(data: ShopItemData) -> void:
	item = data
	_build()
	_refresh()


func is_player_close(player: Node2D) -> bool:
	return player != null and global_position.distance_to(player.global_position) <= BUY_RANGE


## Tries to buy this offer. Returns a short message for the shop prompt.
func try_buy(player: Node) -> String:
	if sold or item == null or player == null:
		return ""
	if item.kind == ShopItemData.Kind.HEALTH and player.has_method("can_heal") and not player.can_heal():
		return "HEALTH FULL"
	if Run.scrap < item.price:
		return "NEED %d SCRAP" % item.price
	if not Run.spend_scrap(item.price):
		return "NEED %d SCRAP" % item.price
	if not _grant(player):
		Run.add_scrap(item.price)
		return "CAN'T BUY"
	sold = true
	_refresh()
	purchased.emit(self)
	return "BOUGHT %s" % item.display_name.to_upper()


func _grant(player: Node) -> bool:
	match item.kind:
		ShopItemData.Kind.HEALTH:
			if not player.has_method("heal"):
				return false
			player.call("heal", item.heal_amount)
			return true
		ShopItemData.Kind.WEAPON:
			if item.weapon == null:
				return false
			var weapons: Node = player.get_node_or_null("WeaponController")
			if weapons == null or not weapons.has_method("set_weapon"):
				return false
			weapons.call("set_weapon", item.weapon)
			return true
	return false


func _build() -> void:
	collision_layer = 0
	collision_mask = 0
	monitoring = false

	var shadow: Polygon2D = Polygon2D.new()
	shadow.color = Color(0.0, 0.0, 0.0, 0.42)
	shadow.polygon = PackedVector2Array([Vector2(-28, 10), Vector2(28, 10), Vector2(22, 24), Vector2(-22, 24)])
	add_child(shadow)
	var stand := Sprite2D.new()
	stand.texture = load("res://assets/sprites/scrapyard/scrap_crate_open.png")
	stand.position = Vector2(0, 8)
	stand.scale = Vector2(1.15, 1.15)
	add_child(stand)

	_icon = Sprite2D.new()
	_icon.position = Vector2(0, -22)
	_icon.scale = Vector2(1.35, 1.35)
	if item != null and item.icon != null:
		_icon.texture = item.icon
		if item.kind == ShopItemData.Kind.HEALTH and item.heal_amount < 2:
			_icon.scale = Vector2(1.2, 1.2)
		elif item.kind == ShopItemData.Kind.WEAPON:
			_icon.modulate = Color(1.0, 0.75, 0.35, 1.0)
	add_child(_icon)

	_name_label = _make_label(Vector2(-70, -78), Color(0.75, 0.95, 1.0, 1.0), 14)
	_name_label.visible = false
	_price_label = _make_label(Vector2(-70, -58), Color(1.0, 0.88, 0.3, 1.0), 16)
	_price_label.visible = false
	add_child(_name_label)
	add_child(_price_label)


## Shows this item's name and price only while the player is standing close.
func set_name_visible(shown: bool) -> void:
	if _name_label != null:
		_name_label.visible = shown
	if _price_label != null:
		_price_label.visible = shown


## Short buy result, shown on this stand instead of a banner over the van.
func set_result(text: String) -> void:
	if _price_label == null:
		return
	if text == "":
		_refresh()
		return
	_price_label.text = text
	_price_label.visible = true
	if _name_label != null:
		_name_label.visible = true


func _refresh() -> void:
	if item == null:
		return
	_name_label.text = item.display_name
	if sold:
		_price_label.text = "SOLD"
		_price_label.add_theme_color_override("font_color", Color(0.6, 0.65, 0.7, 1.0))
		modulate = Color(1, 1, 1, 0.45)
	else:
		_price_label.text = "%d SCRAP" % item.price
		_price_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.3, 1.0))
		modulate = Color.WHITE


func _make_label(pos: Vector2, color: Color, size: int) -> Label:
	var label: Label = Label.new()
	label.position = pos
	label.size = Vector2(140, 22)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 4)
	label.add_theme_font_size_override("font_size", size)
	return label
