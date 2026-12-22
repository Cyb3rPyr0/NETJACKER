class_name ItemChoice
extends Area2D
## One reward plinth. The player takes its weapon or cybernetic with interact while close.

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


## Rises the plinth into place. `delay` staggers the second plinth.
func play_spawn(delay: float = 0.0) -> void:
	scale = Vector2(0.2, 0.2)
	modulate.a = 0.0
	var tween: Tween = create_tween()
	if delay > 0.0:
		tween.tween_interval(delay)
	tween.set_parallel(true)
	tween.tween_property(self, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "modulate:a", 1.0, 0.18)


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

	var shadow: Polygon2D = Polygon2D.new()
	shadow.color = Color(0.0, 0.0, 0.0, 0.4)
	shadow.polygon = PackedVector2Array([Vector2(-32, 30), Vector2(32, 30), Vector2(26, 44), Vector2(-26, 44)])
	add_child(shadow)

	var base: Polygon2D = Polygon2D.new()
	base.color = Color(0.55, 0.42, 0.28, 1.0)
	base.polygon = PackedVector2Array([Vector2(-30, 14), Vector2(30, 14), Vector2(24, 36), Vector2(-24, 36)])
	add_child(base)

	var column: Polygon2D = Polygon2D.new()
	column.color = Color(0.78, 0.64, 0.42, 1.0)
	column.polygon = PackedVector2Array([Vector2(-18, -10), Vector2(18, -10), Vector2(20, 16), Vector2(-20, 16)])
	add_child(column)

	var top: Polygon2D = Polygon2D.new()
	top.color = Color(1.0, 0.86, 0.28, 1.0)
	top.polygon = PackedVector2Array([Vector2(-26, -18), Vector2(26, -18), Vector2(20, -6), Vector2(-20, -6)])
	add_child(top)

	var rim: Line2D = Line2D.new()
	rim.points = PackedVector2Array([Vector2(-26, -18), Vector2(26, -18), Vector2(20, -6), Vector2(-20, -6)])
	rim.closed = true
	rim.width = 2.0
	rim.default_color = Color(1.0, 0.95, 0.65, 1.0)
	add_child(rim)

	_icon = Sprite2D.new()
	_icon.position = Vector2(0, -36)
	var icon: Texture2D = item.get("icon") as Texture2D
	if icon != null:
		_icon.texture = icon
		if str(item.get("kind", "")) == "cybernetic":
			_icon.modulate = Color(0.45, 0.95, 1.0, 1.0)
		else:
			_icon.modulate = Color(1.0, 0.75, 0.35, 1.0)
	add_child(_icon)

	_name_label = _make_label(Vector2(-70, -78), Color(0.75, 0.95, 1.0, 1.0), 14)
	_name_label.visible = false
	_kind_label = _make_label(Vector2(-70, -58), Color(0.7, 1.0, 0.85, 1.0), 16)
	_kind_label.visible = false
	add_child(_name_label)
	add_child(_kind_label)


## Shows this item's name and kind only while the player is standing close.
func set_name_visible(shown: bool) -> void:
	if _name_label != null:
		_name_label.visible = shown
	if _kind_label != null:
		_kind_label.visible = shown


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
