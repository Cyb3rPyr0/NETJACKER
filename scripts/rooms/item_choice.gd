class_name ItemChoice
extends Area2D
## One choice stand. The player takes it with the interact action while standing close.

signal chosen(choice: ItemChoice)

const TAKE_RANGE: float = 72.0

var item: Dictionary = {}
var taken: bool = false
var gone: bool = false

var _icon: Sprite2D
var _name_label: Label
var _kind_label: Label


func setup(data: Dictionary) -> void:
	item = data
	_build()
	_refresh()


func is_player_close(player: Node2D) -> bool:
	return player != null and not gone and global_position.distance_to(player.global_position) <= TAKE_RANGE


## Grants this item to the player. Returns a short prompt message.
func try_take(player: Node) -> String:
	if gone or taken or item.is_empty() or player == null:
		return ""
	if not _grant(player):
		return "CAN'T TAKE"
	taken = true
	_refresh()
	chosen.emit(self)
	return "TOOK %s" % str(item.get("display_name", "ITEM")).to_upper()


## Removes the stand after the other choice was taken.
func discard() -> void:
	gone = true
	visible = false
	queue_free()


func _grant(player: Node) -> bool:
	var kind: String = str(item.get("kind", ""))
	var data: Resource = item.get("data") as Resource
	if kind == "weapon":
		var weapon: WeaponData = data as WeaponData
		if weapon == null:
			return false
		var weapons: Node = player.get_node_or_null("WeaponController")
		if weapons == null or not weapons.has_method("set_weapon"):
			return false
		weapons.call("set_weapon", weapon)
		return true
	if kind == "cybernetic":
		return _grant_cybernetic(player, data)
	return false


## Passes the implant into the player's ability system when that node exists.
## The run still records the cybernetic so it is not lost if the player hook is missing.
func _grant_cybernetic(player: Node, data: Resource) -> bool:
	if data == null:
		return false
	if player.has_method("equip_cybernetic"):
		player.call("equip_cybernetic", data)
	elif player.has_method("add_cybernetic"):
		player.call("add_cybernetic", data)
	else:
		return false
	Run.add_cybernetic(data)
	return true


func _build() -> void:
	collision_layer = 0
	collision_mask = 0
	monitoring = false

	var stand: Polygon2D = Polygon2D.new()
	stand.color = Color(0.1, 0.16, 0.2, 1.0)
	stand.polygon = PackedVector2Array([-28, 10, 28, 10, 22, 28, -22, 28])
	add_child(stand)

	_icon = Sprite2D.new()
	_icon.position = Vector2(0, -8)
	var icon: Texture2D = item.get("icon") as Texture2D
	if icon != null:
		_icon.texture = icon
		if str(item.get("kind", "")) == "cybernetic":
			_icon.modulate = Color(0.45, 0.95, 1.0, 1.0)
		else:
			_icon.modulate = Color(1.0, 0.75, 0.35, 1.0)
	add_child(_icon)

	_name_label = _make_label(Vector2(-70, -78), Color(0.75, 0.95, 1.0, 1.0), 14)
	_kind_label = _make_label(Vector2(-70, -58), Color(0.7, 1.0, 0.85, 1.0), 16)
	add_child(_name_label)
	add_child(_kind_label)


func _refresh() -> void:
	if item.is_empty():
		return
	_name_label.text = str(item.get("display_name", "Item"))
	if taken:
		_kind_label.text = "TAKEN"
		_kind_label.add_theme_color_override("font_color", Color(0.6, 0.65, 0.7, 1.0))
		modulate = Color(1, 1, 1, 0.45)
	else:
		var kind: String = str(item.get("kind", "item")).to_upper()
		_kind_label.text = kind
		_kind_label.add_theme_color_override("font_color", Color(0.7, 1.0, 0.85, 1.0))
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
