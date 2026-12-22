class_name ItemPickup
extends Pickup
## Floor pickup for one weapon or cybernetic. Walking over it takes the item,
## unless this is a boss drop that waits for E or A.

const WEAPON_ICON: Texture2D = preload("res://assets/sprites/pistol.png")

var item: Dictionary = {}

var _icon: Sprite2D
var _label: Label


func setup(data: Dictionary) -> void:
	item = data
	_build()


func _collect(player: Node) -> bool:
	if item.is_empty() or player == null:
		return false
	var kind: String = str(item.get("kind", ""))
	var data: Resource = item.get("data") as Resource
	if kind == "weapon":
		var weapons: Node = player.get_node_or_null("WeaponController")
		if weapons == null or not weapons.has_method("set_weapon") or data == null:
			return false
		weapons.call("set_weapon", data)
		return true
	if kind == "cybernetic":
		if data == null or not player.has_method("equip_cybernetic"):
			return false
		player.call("equip_cybernetic", data)
		Run.add_cybernetic(data)
		return true
	return false


func _build() -> void:
	_icon = Sprite2D.new()
	_icon.texture = item.get("icon") as Texture2D
	if _icon.texture == null:
		_icon.texture = WEAPON_ICON
	if str(item.get("kind", "")) == "cybernetic":
		_icon.modulate = Color(0.45, 0.95, 1.0, 1.0)
	else:
		_icon.modulate = Color(1.0, 0.75, 0.35, 1.0)
	add_child(_icon)

	_label = Label.new()
	_label.position = Vector2(-70, -36)
	_label.size = Vector2(140, 22)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.add_theme_color_override("font_color", Color(0.85, 1.0, 0.95, 1.0))
	_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_label.add_theme_constant_override("outline_size", 4)
	_label.add_theme_font_size_override("font_size", 14)
	_label.text = str(item.get("display_name", "Item"))
	_label.visible = not require_interact
	add_child(_label)


func _set_name_visible(shown: bool) -> void:
	if _label != null:
		_label.visible = shown
