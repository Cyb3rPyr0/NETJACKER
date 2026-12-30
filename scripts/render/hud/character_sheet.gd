extends ColorRect
## Left side of the pause menu: the character, their numbers, weapon and cybernetics.

const Graphics := preload("res://scripts/autoload/graphics.gd")
const Art := preload("res://scripts/render/hud/hud_art.gd")
const ItemView := preload("res://scripts/render/hud/item_view.gd")
const Body := preload("res://scripts/render/test_player_body.gd")
const WIDTH := 420.0
const PORTRAIT := Vector2(150, 250)
const UP := Color(0.45, 0.9, 0.55)
## More cybernetics than this are shown as icons, with one description at a time.
const LISTED := 3

var _col := VBoxContainer.new()
var _view := SubViewport.new()
var _body: Node3D
var _held := ""
var _icons: Dictionary = {}
var _detail_name: Label
var _detail_text: Label
var _grid: GridContainer

func _init() -> void:
	color = Color(0.02, 0.025, 0.04, 0.86)
	anchor_bottom = 1.0
	offset_right = WIDTH
	var pad := Art.group(24, 18, 14)
	pad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(pad)
	_col.add_theme_constant_override("separation", 6)
	pad.add_child(_col)
	_view.size = Vector2i(PORTRAIT * 1.5)
	_view.own_world_3d = true
	_view.transparent_bg = true
	Graphics.follow(_view, Graphics.VIEW_GROUP)
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_view)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 2.3
	camera.position = Vector3(0, 1.08, 8)
	_view.add_child(camera)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.7, -0.5, 0)
	_view.add_child(sun)
	set_process(false)

func _process(delta: float) -> void:
	_body.animate(delta, Vector2.ZERO, false)

func hide_sheet() -> void:
	visible = false
	set_process(false)
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED

func show_sheet(player: Node) -> void:
	visible = true
	for child in _col.get_children():
		_col.remove_child(child)
		child.queue_free()
	for icon in _icons.values():
		if icon.get_parent() != null:
			icon.get_parent().remove_child(icon)
	var gun: Node = player.get_node("Weapon")
	var data := gun.get("weapon") as WeaponData
	_col.add_child(Art.label("CHARACTER", 26, Art.CYAN, true))
	_pose(data.resource_path.get_file().get_basename())

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 14)
	_col.add_child(top)
	var frame := Control.new()
	frame.custom_minimum_size = PORTRAIT
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.draw.connect(func() -> void:
		frame.draw_set_transform(Vector2(PORTRAIT.x * 0.5, PORTRAIT.y * 0.96), 0.0, Vector2(1, 0.2))
		frame.draw_circle(Vector2.ZERO, 62, Color(Art.CYAN, 0.16))
		frame.draw_arc(Vector2.ZERO, 62, 0, TAU, 48, Color(Art.CYAN, 0.7), 4.0))
	top.add_child(frame)
	var portrait := Art.icon(_view.get_texture(), 0)
	portrait.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.add_child(portrait)
	var numbers := VBoxContainer.new()
	numbers.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	numbers.alignment = BoxContainer.ALIGNMENT_CENTER
	numbers.add_theme_constant_override("separation", 3)
	top.add_child(numbers)
	_numbers(numbers, player)

	_section("WEAPON")
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	_col.add_child(row)
	row.add_child(_icon(data, Vector2(170, 110)))
	var facts := VBoxContainer.new()
	facts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	facts.alignment = BoxContainer.ALIGNMENT_CENTER
	facts.add_theme_constant_override("separation", 0)
	row.add_child(facts)
	facts.add_child(Art.label(data.display_name.to_upper(), 17, Art.GOLD, true))
	var hit := data.damage * _damage_mult(player)
	_fact(facts, "DAMAGE", _num(hit) + (" x %d" % data.pellets if data.pellets > 1 and not data.melee else ""))
	_fact(facts, "SWINGS" if data.melee else "FIRE RATE", "%.1f/S" % (1.0 / maxf(data.fire_interval * float(player.get("fire_interval_mult")), 0.01)))
	if not data.melee:
		_fact(facts, "AMMO", "%d / %d" % [int(gun.get("ammo")), int(gun.call("_magazine"))])
		_fact(facts, "RELOAD", "%.1fS" % data.reload_time)

	var owned: Array[Resource] = []
	owned.append_array(Run.cybernetics)
	owned.append_array(Run.chips)
	_section("CYBERNETICS  %d" % owned.size() if not owned.is_empty() else "CYBERNETICS")
	if owned.is_empty():
		_col.add_child(Art.label("None installed yet.", 15, Art.DIM))
	elif owned.size() <= LISTED:
		for item in owned:
			var line := HBoxContainer.new()
			line.add_theme_constant_override("separation", 10)
			_col.add_child(line)
			line.add_child(_icon(item, Vector2(50, 50)))
			var words := VBoxContainer.new()
			words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			words.add_theme_constant_override("separation", 0)
			line.add_child(words)
			words.add_child(Art.label(str(item.get("display_name")).to_upper(), 15, Art.PALE, true))
			words.add_child(_wrapped(str(item.get("description"))))
	else:
		var grid := GridContainer.new()
		grid.columns = 7
		grid.add_theme_constant_override("h_separation", 3)
		grid.add_theme_constant_override("v_separation", 3)
		_col.add_child(grid)
		_grid = grid
		for item in owned:
			var cell := Button.new()
			cell.flat = true
			cell.custom_minimum_size = Vector2(50, 50)
			for state in ["normal", "hover", "pressed", "focus"]:
				cell.add_theme_stylebox_override(state, StyleBoxEmpty.new())
			var icon := _icon(item, Vector2(50, 50))
			icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			cell.add_child(icon)
			cell.mouse_entered.connect(cell.grab_focus)
			cell.focus_entered.connect(_detail.bind(item))
			cell.draw.connect(func() -> void:
				if cell.get_meta("lit", false):
					cell.draw_rect(Rect2(Vector2.ZERO, cell.size), Color(Art.CYAN, 0.18))
					cell.draw_rect(Rect2(Vector2.ONE, cell.size - Vector2.ONE * 2), Art.CYAN, false, 2.0))
			cell.set_meta("item", item)
			cell.pressed.connect(_detail.bind(item))
			grid.add_child(cell)
		_detail_name = Art.label("", 16, Art.PALE, true)
		_detail_text = _wrapped("")
		_col.add_child(_detail_name)
		_col.add_child(_detail_text)
		_detail(owned[0])

func _detail(item: Resource) -> void:
	for cell: Control in _grid.get_children():
		cell.set_meta("lit", cell.get_meta("item") == item)
		cell.queue_redraw()
	_detail_name.text = str(item.get("display_name")).to_upper()
	_detail_text.text = str(item.get("description"))

func _damage_mult(player: Node) -> float:
	# Matches the low-health bonus in test_weapon.gd.
	return float(player.get("gun_damage_mult")) * (1.25 if int(player.get("health")) <= 2 else 1.0)

func _numbers(box: Control, player: Node) -> void:
	var health := int(player.get("health"))
	var most := int(player.get("max_health"))
	_fact(box, "HEALTH", "%s / %s" % [_num(health * 0.5), _num(most * 0.5)], 1.0 if most > 6 else 0.0)
	_fact(box, "SHIELD", "ON" if player.get("shielded") else "NONE", 1.0 if player.get("shielded") else 0.0)
	var damage := _damage_mult(player)
	_fact(box, "DAMAGE", _times(damage), damage - 1.0)
	var rate := 1.0 / float(player.get("fire_interval_mult"))
	_fact(box, "FIRE RATE", _times(rate), rate - 1.0)
	var speed := float(player.get("_speed_mult"))
	_fact(box, "SPEED", _times(speed), speed - 1.0)
	var dodges := int(player.get("dodge_max"))
	_fact(box, "DODGES", str(dodges), dodges - 1)
	var refresh := 3.0 * float(player.get("_dodge_refresh_mult"))
	_fact(box, "DODGE RECHARGE", "%.1fS" % refresh, 3.0 - refresh)
	var cooldown := float(player.call("_ability_cooldown"))
	_fact(box, "PULSE RECHARGE", "%.1fS" % cooldown, 6.0 - cooldown)
	var blast := float(player.get("_damage_mult"))
	_fact(box, "PULSE DAMAGE", _num(2.0 * blast), blast - 1.0)
	var reach := float(player.get("_radius_mult"))
	_fact(box, "PULSE RANGE", _times(reach), reach - 1.0)

func _num(value: float) -> String:
	return ("%.2f" % value).rstrip("0").rstrip(".")

func _times(value: float) -> String:
	return "%sX" % _num(value)

## `change` colours the value: above zero is better than the start, below is worse.
func _fact(box: Control, text: String, value: String, change: float = 0.0) -> void:
	var row := HBoxContainer.new()
	var name_label := Art.label(text, 14, Art.DIM)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name_label)
	var tint := Art.PALE
	if change > 0.005:
		tint = UP
	elif change < -0.005:
		tint = Art.PINK
	row.add_child(Art.label(value, 14, tint, true))
	box.add_child(row)

func _section(text: String) -> void:
	var line := ColorRect.new()
	line.color = Color(Art.CYAN, 0.35)
	line.custom_minimum_size.y = 2
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_col.add_child(line)
	_col.add_child(Art.label(text, 16, Art.CYAN, true))

func _wrapped(text: String) -> Label:
	var label := Art.label(text, 13, Art.DIM)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = 280
	return label

## Each item is drawn once and kept.
func _icon(data: Resource, size: Vector2) -> Control:
	var key := data.resource_path
	if not _icons.has(key):
		var icon := ItemView.new(Vector2i(size * 1.5), true)
		icon.custom_minimum_size = size
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		icon.show_item(data)
		_icons[key] = icon
	return _icons[key]

func _pose(weapon_id: String) -> void:
	if _body == null:
		_body = Body.new()
		_view.add_child(_body)
		_body.set_tint(Color(1.15, 1.15, 1.2) if Body.ROBOT else Color(1.7, 1.7, 1.8))
		_body.face(Vector2(0.45, 1.0))
		_body.set("_yaw", _body.get("_target_yaw"))
	if _held != weapon_id:
		_held = weapon_id
		_body.equip(weapon_id)
		preload("res://scripts/render/test_toon.gd").unlit(_body)
		for i in 20:
			_body.animate(0.05, Vector2.ZERO, false)
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	set_process(true)

func _exit_tree() -> void:
	for icon in _icons.values():
		if is_instance_valid(icon) and icon.get_parent() == null:
			icon.free()
