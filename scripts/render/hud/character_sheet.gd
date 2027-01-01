extends ColorRect
## Left side of the pause menu: the character, their numbers, weapon, parts and cybernetics.

const Graphics := preload("res://scripts/autoload/graphics.gd")
const Art := preload("res://scripts/render/hud/hud_art.gd")
const ItemView := preload("res://scripts/render/hud/item_view.gd")
const Body := preload("res://scripts/render/test_player_body.gd")
const Parts := preload("res://scripts/render/robot/robot_parts.gd")
const Toon := preload("res://scripts/render/test_toon.gd")
const SLOT_NAMES := {"hat": "HAT", "head": "HEAD", "chest": "CHEST", "arms": "ARMS", "hands": "HANDS", "legs": "LEGS", "feet": "FEET"}
const WIDTH := 420.0
const PORTRAIT := Vector2(150, 230)
## Spider legs need a wider portrait.
const WIDE := Vector2(185, 230)
const Records := preload("res://scripts/autoload/run_records.gd")
const UP := Color(0.45, 0.9, 0.55)

var _col := VBoxContainer.new()
var _view := SubViewport.new()
var _body: Node3D
var _camera := Camera3D.new()
var _frame_size := PORTRAIT
var _held := ""
var _icons: Dictionary = {}
var _detail_name: Label
var _detail_text: Label
var _cells: Array[Control] = []
var _active: VBoxContainer
var _pad: PanelContainer
var _hover_name: Label
var _hover_text: Label
var _worn: Dictionary = {}
var _past := false
var _painted := 0
## Set when the sheet sits inside another screen.
var bare := false

func _init() -> void:
	color = Color(Art.SHADE, 0.9)
	anchor_bottom = 1.0
	offset_right = WIDTH
	var pad := Art.group(24, 12, 10)
	_pad = pad
	pad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(pad)
	_col.add_theme_constant_override("separation", 4)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pad.clip_contents = true
	pad.add_child(scroll)
	_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_col)
	_view.size = Vector2i(PORTRAIT * 1.5)
	_view.own_world_3d = true
	_view.transparent_bg = true
	Graphics.follow(_view, Graphics.VIEW_GROUP)
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_view)
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.size = 2.4
	_camera.position = Vector3(0, 1.12, 8)
	_view.add_child(_camera)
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

## Everything the sheet shows, in a form that can be kept.
static func snapshot(player: Node) -> Dictionary:
	var gun: Node = player.get_node("Weapon")
	var body := {}
	for key in ["health", "max_health", "shielded", "gun_damage_mult", "melee_mult", "fire_interval_mult", "_speed_mult",
			"dodge_max", "_dodge_refresh_mult", "_damage_mult", "_radius_mult"]:
		body[key] = player.get(key)
	body["reload"] = float((player.get("parts") as Dictionary).get("reload", 1.0))
	body["cooldown"] = float(player.call("_ability_cooldown"))
	body["ammo"] = int(gun.get("ammo"))
	body["magazine"] = int(gun.call("_magazine"))
	return {"weapon": (gun.get("weapon") as Resource).resource_path, "chips": Records.paths(Run.chips),
		"cybernetics": Records.paths(Run.cybernetics), "body": body}

func show_sheet(player: Node) -> void:
	show_build(snapshot(player))

## `past` shows a finished run: no current health or ammo.
func show_build(build: Dictionary, past := false, heading := "J4CK") -> void:
	visible = true
	_past = past
	for icon in _icons.values():
		if icon.get_parent() != null:
			icon.get_parent().remove_child(icon)
	if _painted != Parts.Paint.stamp:
		_painted = Parts.Paint.stamp
		_exit_tree()
		_icons.clear()
	for child in _col.get_children():
		_col.remove_child(child)
		child.queue_free()
	var data := Records.weapon(build) as WeaponData
	var chips := Records.items(build, "chips")
	var player: Dictionary = build.get("body", {})
	var head := Art.slant(heading, 26)
	Art.shadow(head, 2.0)
	head.draw.connect(func() -> void: Art.slashes(head, Vector2(head.size.x - 70, 10), 14, 5, Art.PINK))
	_col.add_child(head)
	_pose(data.resource_path.get_file().get_basename(), chips)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 14)
	_col.add_child(top)
	var frame := Control.new()
	var box := _frame_size
	var wide := box != PORTRAIT
	frame.custom_minimum_size = box
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.draw.connect(func() -> void:
		Art.brackets(frame, Rect2(Vector2.ZERO, box), 18, Color(Art.CYAN, 0.7), 2.0)
		Art.slab(frame, Rect2(14, 20, box.x - 28, 190), Color(Art.PINK, 0.1), 0.0, 50)
		var r := box.x * 0.5 - 13.0
		frame.draw_set_transform(Vector2(box.x * 0.5, box.y * (0.8 if wide else 0.96)), 0.0, Vector2(1, 0.34 if wide else 0.2))
		frame.draw_circle(Vector2.ZERO, r, Color(Art.CYAN, 0.2))
		frame.draw_arc(Vector2.ZERO, r, 0, TAU, 48, Color(Art.CYAN, 0.8), 5.0))
	top.add_child(frame)
	var portrait := Art.icon(_view.get_texture(), 0)
	portrait.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.add_child(portrait)
	var numbers := VBoxContainer.new()
	numbers.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	numbers.alignment = BoxContainer.ALIGNMENT_CENTER
	numbers.add_theme_constant_override("separation", 0)
	top.add_child(numbers)
	_numbers(numbers, player)

	_section("WEAPON")
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	_col.add_child(row)
	row.add_child(_icon(data, Vector2(150, 96)))
	var facts := VBoxContainer.new()
	facts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	facts.alignment = BoxContainer.ALIGNMENT_CENTER
	facts.add_theme_constant_override("separation", 0)
	row.add_child(facts)
	facts.add_child(Art.slant(data.display_name.to_upper(), 19, Art.GOLD))
	var hit := data.damage * _damage_mult(player) * (float(_v(player, "melee_mult")) if data.melee else 1.0)
	_fact(facts, "DAMAGE", _num(hit) + (" x %d" % data.pellets if data.pellets > 1 and not data.melee else ""))
	_fact(facts, "SWINGS" if data.melee else "FIRE RATE", "%.1f/S" % (1.0 / maxf(data.fire_interval * float(_v(player, "fire_interval_mult")), 0.01)))
	if not data.melee:
		_fact(facts, "AMMO", str(int(_v(player, "magazine"))) if past else "%d / %d" % [int(_v(player, "ammo")), int(_v(player, "magazine"))])
		_fact(facts, "RELOAD", "%.1fS" % (data.reload_time * _v(player, "reload")))

	var parts: Array[Resource] = []
	var owned: Array[Resource] = []
	owned.append_array(Records.items(build, "cybernetics"))
	for chip in chips:
		if str(chip.get("part_slot")) != "":
			parts.append(chip)
		else:
			owned.append(chip)
	_cells.clear()
	_worn = Parts.worn(parts)
	_section("BODY MODS  %d" % parts.size() if not parts.is_empty() else "BODY MODS")
	var slots := HBoxContainer.new()
	slots.add_theme_constant_override("separation", 3)
	_col.add_child(slots)
	var under: Array[Resource] = []
	for slot in SLOT_NAMES:
		var shown: Resource = null
		for part in parts:
			if part.get("id") == _worn.get(slot, ""):
				shown = part
			elif part.get("part_slot") == slot:
				under.append(part)
		if shown != null:
			slots.add_child(_cell(shown, SLOT_NAMES[slot]))
		else:
			slots.add_child(_empty_slot(SLOT_NAMES[slot]))
	# Earlier parts in a taken slot are hidden on the body but still work.
	var rest: Array[Resource] = under
	rest.append_array(owned)
	if not rest.is_empty():
		_section("MORE BODY MODS AND CYBERNETICS  %d" % rest.size() if not under.is_empty() else "CYBERNETICS  %d" % rest.size())
		var side := 50.0 if rest.size() <= 14 else 38.0
		var grid := GridContainer.new()
		grid.columns = 7 if rest.size() <= 14 else 9
		grid.add_theme_constant_override("h_separation", 3)
		grid.add_theme_constant_override("v_separation", 3)
		_col.add_child(grid)
		for item in rest:
			grid.add_child(_cell(item, "", side))
	if _cells.is_empty():
		_col.add_child(Art.label("None installed." if past else "None installed yet.", 15, Art.DIM))
	else:
		_detail_name = Art.slant("", 17, Art.GOLD)
		_detail_text = _wrapped("")
		_col.add_child(_detail_name)
		_col.add_child(_detail_text)
		_detail(chips[-1] if not chips.is_empty() else owned[0])
	_show_active(owned)
	# Leave room under the scrolling sheet so the active list does not cover it.
	var rows := 1 if owned.is_empty() else ceili(float(owned.size()) / 8.0)
	_pad.offset_bottom = -(118.0 + float(rows) * 46.0)

## Active chips and pulse cybernetics, pinned to the bottom of the sheet.
func _show_active(owned: Array[Resource]) -> void:
	if _active != null:
		_active.queue_free()
	_active = VBoxContainer.new()
	_active.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_active.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_active.offset_left = 24
	_active.offset_right = -16
	_active.offset_bottom = -14
	_active.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_active.add_theme_constant_override("separation", 2)
	add_child(_active)
	var head := Art.section("ACTIVE", 17)
	head.custom_minimum_size.y = 26
	_active.add_child(head)
	_hover_name = Art.slant("", 15, Art.GOLD)
	_hover_text = _wrapped("")
	_hover_text.custom_minimum_size = Vector2(360, 36)
	_active.add_child(_hover_name)
	_active.add_child(_hover_text)
	if owned.is_empty():
		_active.add_child(Art.label("No chips or Burst cybernetics.", 14, Art.DIM))
		return
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 4)
	row.add_theme_constant_override("v_separation", 4)
	_active.add_child(row)
	for item in owned:
		row.add_child(_active_icon(item))
	_hover(owned[0])

func _active_icon(item: Resource) -> Button:
	var cell := Button.new()
	cell.flat = true
	cell.custom_minimum_size = Vector2(42, 42)
	cell.mouse_filter = Control.MOUSE_FILTER_STOP
	for state in ["normal", "hover", "pressed", "focus"]:
		cell.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	var icon := ItemView.new(Vector2i(63, 63), true)
	icon.show_item(item)
	icon.position = Vector2.ZERO
	icon.size = Vector2(42, 42)
	cell.add_child(icon)
	_icons["active:" + item.resource_path] = icon
	cell.mouse_entered.connect(_hover.bind(item))
	cell.focus_entered.connect(_hover.bind(item))
	cell.draw.connect(func() -> void:
		Art.ring(cell, Art.cut(Rect2(1, 1, 40, 40), 8), Color(Art.CYAN, 0.55), 1.5))
	return cell

func _hover(item: Resource) -> void:
	if _hover_name == null or item == null:
		return
	_hover_name.text = str(item.get("display_name")).to_upper()
	_hover_text.text = str(item.get("description"))

func _empty_slot(text: String) -> Control:
	var cell := Control.new()
	cell.custom_minimum_size = Vector2(50, 66)
	cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cell.draw.connect(func() -> void: Art.ring(cell, Art.cut(Rect2(1, 1, 48, 48), 9), Color(Art.DIM, 0.3), 1.5))
	_caption(cell, text, Color(Art.DIM, 0.7))
	return cell

func _caption(cell: Control, text: String, tint: Color) -> void:
	var label := Art.label(text, 11, tint, true)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.position = Vector2(0, 51)
	label.size = Vector2(50, 14)
	cell.add_child(label)

func _cell(item: Resource, caption: String = "", side: float = 50.0) -> Button:
	var cell := Button.new()
	cell.flat = true
	cell.custom_minimum_size = Vector2(side, side + (16.0 if caption != "" else 0.0))
	for state in ["normal", "hover", "pressed", "focus"]:
		cell.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	var icon := _icon(item, Vector2(50, 50))
	icon.custom_minimum_size = Vector2.ZERO
	icon.position = Vector2.ZERO
	icon.size = Vector2(side, side)
	cell.add_child(icon)
	if caption != "":
		_caption(cell, caption, Art.CYAN)
	cell.mouse_entered.connect(cell.grab_focus)
	cell.focus_entered.connect(_detail.bind(item))
	cell.draw.connect(func() -> void:
		var box := Art.cut(Rect2(1, 1, side - 2, side - 2), 9)
		if cell.get_meta("lit", false):
			cell.draw_colored_polygon(box, Color(Art.PINK, 0.22))
			Art.ring(cell, box, Art.PINK, 2.5)
		elif caption != "":
			Art.ring(cell, box, Color(Art.CYAN, 0.45), 1.5))
	cell.set_meta("item", item)
	cell.pressed.connect(_detail.bind(item))
	cell.pressed.connect(func() -> void: preload("res://scripts/render/test_sfx.gd").cue(self, "ui-select", -8.0))
	_cells.append(cell)
	return cell

func _detail(item: Resource) -> void:
	for cell in _cells:
		cell.set_meta("lit", cell.get_meta("item") == item)
		cell.queue_redraw()
	_detail_name.text = str(item.get("display_name")).to_upper()
	_detail_text.text = str(item.get("description"))
	if item is ChipData and (item as ChipData).part_slot != "":
		var part := item as ChipData
		_detail_name.text += "  (%s)" % SLOT_NAMES.get(part.part_slot, "")
		if _worn.get(part.part_slot, "") != part.id:
			_detail_text.text += " Hidden under a newer body mod, still active."

func _v(player: Dictionary, key: String) -> float:
	return float(player.get(key, 6.0 if key in ["health", "max_health", "cooldown"] else 1.0))

func _damage_mult(player: Dictionary) -> float:
	# Matches the low-health bonus in test_weapon.gd.
	return _v(player, "gun_damage_mult") * (1.25 if not _past and int(_v(player, "health")) <= 2 else 1.0)

func _numbers(box: Control, player: Dictionary) -> void:
	var health := int(_v(player, "health"))
	var most := int(_v(player, "max_health"))
	if _past:
		_fact(box, "MAX HEALTH", _num(most * 0.5), 1.0 if most > 6 else 0.0)
	else:
		_fact(box, "HEALTH", "%s / %s" % [_num(health * 0.5), _num(most * 0.5)], 1.0 if most > 6 else 0.0)
		_fact(box, "SHIELD", "ON" if player.get("shielded") else "NONE", 1.0 if player.get("shielded") else 0.0)
	var damage := _damage_mult(player)
	_fact(box, "DAMAGE", _times(damage), damage - 1.0)
	var rate := 1.0 / float(_v(player, "fire_interval_mult"))
	_fact(box, "FIRE RATE", _times(rate), rate - 1.0)
	var speed := float(_v(player, "_speed_mult"))
	_fact(box, "SPEED", _times(speed), speed - 1.0)
	var dodges := int(_v(player, "dodge_max"))
	_fact(box, "DODGES", str(dodges), dodges - 1)
	var refresh := 3.0 * float(_v(player, "_dodge_refresh_mult"))
	_fact(box, "DODGE RECHARGE", "%.1fS" % refresh, 3.0 - refresh)
	var cooldown := float(_v(player, "cooldown"))
	_fact(box, "BURST RECHARGE", "%.1fS" % cooldown, 6.0 - cooldown)
	var blast := float(_v(player, "_damage_mult"))
	_fact(box, "BURST POWER", _num(2.0 * blast), blast - 1.0)
	var reach := float(_v(player, "_radius_mult"))
	_fact(box, "BURST REACH", _times(reach), reach - 1.0)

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
	box.add_child(Art.ruled(row))

func _section(text: String) -> void:
	var head := Art.section(text, 17)
	head.custom_minimum_size.y = 26
	_col.add_child(head)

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

func _pose(weapon_id: String, chips: Array) -> void:
	if _body == null:
		_body = Body.new()
		_view.add_child(_body)
		_body.set_tint(Color(1.15, 1.15, 1.2))
		_body.face(Vector2(0.45, 1.0))
		_body.set("_yaw", _body.get("_target_yaw"))
	var worn := Parts.worn(chips)
	for slot in Parts.SLOTS:
		_body.fit_part(slot, str(worn.get(slot, "")))
	_body.repaint()
	Toon.unlit(_body)
	var crawls: bool = _body.get("spider") != null
	_frame_size = WIDE if crawls else PORTRAIT
	_view.size = Vector2i(_frame_size * 1.5)
	if crawls:
		# Look down a little so all six legs show.
		var tilt := Basis(Vector3.RIGHT, -0.35)
		_camera.size = 3.1
		_camera.transform = Transform3D(tilt, Vector3(0, 0.95, 0) + tilt * Vector3(0, 0, 8))
		_body.get("spider").reset()
		_body.animate(0.05, Vector2.ZERO, false)
	else:
		var boxed: bool = _body.get("cabinet") != null
		_camera.size = 3.0 if boxed else 2.4
		_camera.transform = Transform3D(Basis.IDENTITY, Vector3(0, 1.3 if boxed else 1.12, 8))
	if _held != weapon_id + str(worn):
		_held = weapon_id + str(worn)
		_body.equip(weapon_id)
		Toon.unlit(_body)
		for i in 20:
			_body.animate(0.05, Vector2.ZERO, false)
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	set_process(true)

func _exit_tree() -> void:
	for icon in _icons.values():
		if is_instance_valid(icon) and icon.get_parent() == null:
			icon.free()

func _draw() -> void:
	if bare:
		return
	draw_rect(Rect2(size.x - 2, 0, 2, size.y), Color(Art.CYAN, 0.35))
	draw_rect(Rect2(size.x - 5, 0, 5, 120), Art.PINK)
