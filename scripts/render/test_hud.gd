extends CanvasLayer
signal reroll_purchased
signal reroll_dismissed
## Readout of the 3D game: hearts, scrap, Burst, weapon, dodge, map, boss and messages.

const Art := preload("res://scripts/render/hud/hud_art.gd")
const HudKey := preload("res://scripts/render/hud/hud_key.gd")
const HudBar := preload("res://scripts/render/hud/hud_bar.gd")
const HudDial := preload("res://scripts/render/hud/hud_dial.gd")
const HudAmmo := preload("res://scripts/render/hud/hud_ammo.gd")
const HudMap := preload("res://scripts/render/hud/hud_map.gd")
const TalkBox := preload("res://scripts/render/hud/talk_box.gd")
const RerollChoice := preload("res://scripts/render/hud/reroll_choice.gd")
const Models := preload("res://scripts/render/test_weapon_models.gd")
const GUNS: Dictionary = {
	"pistol": preload("res://assets/ui/hud/gun_pistol.png"),
	"rifle": preload("res://assets/ui/hud/gun_rifle.png"),
	"mac10": preload("res://assets/ui/hud/gun_mac10.png"),
	"ak47": preload("res://assets/ui/hud/gun_ak47.png"),
	"shotgun": preload("res://assets/ui/hud/gun_shotgun.png"),
	"katana": preload("res://assets/ui/hud/gun_katana.png"),
	"revolver": preload("res://assets/ui/hud/gun_revolver.png"),
	"desert_eagle": preload("res://assets/ui/hud/gun_desert_eagle.png"),
	"dual_pistols": preload("res://assets/ui/hud/gun_dual_pistols.png"),
	"dual_mac10s": preload("res://assets/ui/hud/gun_dual_mac10s.png"),
	"mp5": preload("res://assets/ui/hud/gun_mp5.png"),
}

const MARGIN: int = 20
const HEART_SIZE: float = 44.0
## Hearts wrap onto another row after this many, and shrink past two rows.
const HEARTS_PER_ROW: int = 8
## Messages sit above the weapon panel, which reaches the middle of the screen.
const PROMPT_LIFT: int = 128
## On a touch screen the item list hangs this far down the left side, below the scrap and keys.
const TOUCH_LIST_DROP: float = 160.0
## Above the combat hurt overlay (hit_feel.gd OVERLAY_LAYER).
const LAYER := 10

var _health: int = 6
var _max_health: int = 6
var _shield: bool = false
var _dodge: int = 1
var _dodge_max: int = 1
var _dodge_progress: float = 1.0
var _ammo: int = 7
var _mag: int = 7
var _melee_reach: float = 0.0
var _reloading: bool = false
var _reload_duration: float = 1.0
var _reload_elapsed: float = 0.0
var _scrap: int = 0
var _ability_progress: float = 1.0
var _ability_ready: bool = true
var _player: Node3D
var _built: bool = false

var _hearts: Array[TextureRect] = []
var _heart_box: GridContainer
var _shield_label: Label
var _scrap_label: Label
var _ability_label: Label
var _ability_icon: Control
var _ability_form: String = ""
var _ability_bar: HudBar
var _gun: TextureRect
var _gun_live: Control
var _weapon_label: Label
var _ammo_label: Label
var _ammo_row: HudAmmo
var _dials: Array[HudDial] = []
var _dial_box: HBoxContainer
var _status_panel: PanelContainer
var _status_label: Label
var _map_panel: PanelContainer
var _minimap: HudMap
var _prompt_box: VBoxContainer
var _prompt: Label
var _prompt_detail: Label
var _prompt_key: HudKey
var _prompt_shown: String = ""
var _head_prompt: HBoxContainer
var _talk: TalkBox
var _reroll: RerollChoice
var _head_key: HudKey
var _head_label: Label
var _key_label: Label
var _data_label: Label
var _coin_label: Label
## In the workshop the data count is what is stored. In a run it is what is carried.
var _data_home := false
var _summary_panel: PanelContainer
var _summary: Label
var _summary_rows: GridContainer
var _summary_shade: Control
var _asked: HBoxContainer
var _boss_panel: PanelContainer
var _boss_name: Label
var _boss_bar: HudBar
var _reload_icon: HudDial
var _weapon_panel: PanelContainer
var _dodge_box: VBoxContainer
## Where each docked part sits: [preset, margin, extra drop].
var _docks: Dictionary = {}

func _ready() -> void:
	layer = LAYER
	add_to_group("game_hud")
	_build()

func bind(player: Node, weapon: Node) -> void:
	_build()
	_player = player as Node3D
	player.health_changed.connect(_on_health)
	if player.has_signal("shield_changed"):
		player.shield_changed.connect(_on_shield)
		_shield = bool(player.get("shielded"))
	player.dodge_charges_changed.connect(_on_dodge)
	player.dodge_refresh_changed.connect(_on_dodge_refresh)
	weapon.ammo_changed.connect(_on_ammo)
	weapon.reload_started.connect(_on_reload_started)
	weapon.reload_finished.connect(_on_reload_finished)
	if weapon.has_signal("weapon_changed"):
		weapon.weapon_changed.connect(_on_weapon)
	if player.has_signal("ability_changed"):
		player.ability_changed.connect(_on_ability)
	if not Run.scrap_changed.is_connected(_on_scrap):
		Run.scrap_changed.connect(_on_scrap)
	if not Run.cybernetics_changed.is_connected(_on_cybernetics):
		Run.cybernetics_changed.connect(_on_cybernetics)
	if not Run.keys_changed.is_connected(_on_keys):
		Run.keys_changed.connect(_on_keys)
	if not Run.data_changed.is_connected(_on_data):
		Run.data_changed.connect(_on_data)
	_on_data()
	_scrap = Run.scrap
	_on_keys(Run.keys)
	_on_cybernetics()
	var held: Resource = weapon.get("weapon") as Resource
	var held_name: String = "Pistol"
	if held != null:
		held_name = str(held.get("display_name"))
	_on_weapon(held_name, "pistol")
	_health = int(player.get("health"))
	_max_health = int(player.get("MAX_HEALTH"))
	_dodge = int(player.get("dodge_charges"))
	_dodge_max = int(player.get("dodge_max"))
	_ammo = int(weapon.get("ammo"))
	_show_burst_form()
	_refresh()

## The map shows where the player is, so the room name is not drawn.
func set_room(_text: String) -> void:
	_build()

func set_minimap(visited: Array, kinds: Dictionary, current: Vector2i, cells: Array, shown: bool, whole: bool = false) -> void:
	_build()
	_minimap.set("whole", whole)
	_map_panel.visible = shown
	if shown:
		_minimap.show_rooms(visited, kinds, current, cells)

## The thumbs cover the bottom corners, so the weapon and the item list make room for them.
func set_touch(on: bool) -> void:
	_build()
	HudKey.touch = on
	_prompt_shown = ""
	_docks[_weapon_panel][0] = Control.PRESET_CENTER_BOTTOM if on else Control.PRESET_BOTTOM_LEFT
	_docks[_status_panel] = [Control.PRESET_TOP_LEFT, MARGIN, TOUCH_LIST_DROP] if on else [Control.PRESET_BOTTOM_RIGHT, MARGIN, 0.0]
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if on else HORIZONTAL_ALIGNMENT_RIGHT
	_status_panel.queue_redraw()
	_weapon_panel.queue_redraw()
	_gun.custom_minimum_size.x = 84.0 if on else 124.0
	for panel in [_weapon_panel, _status_panel]:
		_place(panel)
	_refresh()

## The prompt on screen that asks for a button, or an empty area.
func prompt_rect() -> Rect2:
	if talking():
		return _talk.box_rect()
	if _head_prompt.visible:
		return _head_prompt.get_global_rect()
	return _prompt_box.get_global_rect() if _prompt_box.visible and _prompt_key.visible else Rect2(Vector2.INF, Vector2.ZERO)

## Opens the talk box with the merchant's face beside `words`.
func say(words: String) -> void:
	_build()
	show_prompt("")
	_talk.say(words)

func hush() -> void:
	_build()
	_talk.hush()

func talking() -> bool:
	return _talk != null and _talk.visible

func advance_talk() -> void:
	_talk.advance()

func show_reroll(price: int) -> void:
	_build()
	_reroll.show_choice(price)

func hide_reroll() -> void:
	_build()
	_reroll.hide_choice()

func reroll_shown() -> bool:
	return _reroll != null and _reroll.visible

func press_reroll(at: Vector2) -> bool:
	return _reroll != null and _reroll.press_at(at)

func choice_hit(at: Vector2) -> bool:
	if not reroll_shown():
		return false
	return _reroll.buy_rect().grow(8.0).has_point(at) or _reroll.dismiss_rect().grow(8.0).has_point(at)

## `action` puts the key bound to it in front of the first line. Later lines go below.
func show_prompt(text: String, action: String = "") -> void:
	_build()
	_head_prompt.visible = false
	var asked: String = action + "|" + text
	if asked == _prompt_shown:
		return
	var fresh := not _prompt_box.visible or action.is_empty() or _prompt.text != text.get_slice("\n", 0)
	_prompt_shown = asked
	if action != "" and text != "":
		preload("res://scripts/render/test_sfx.gd").cue(self, "prompt", -6.0, 1.0, 0.0, 0.15)
	_prompt.text = text.get_slice("\n", 0)
	_prompt_detail.text = text.substr(_prompt.text.length() + 1)
	_prompt_detail.visible = not _prompt_detail.text.is_empty()
	_prompt_key.visible = not action.is_empty()
	if _prompt_key.visible:
		_prompt_key.show_action(action)
	_prompt_box.visible = not text.is_empty()
	_prompt.add_theme_color_override("font_color", Art.GOLD if _prompt_key.visible else Art.PALE)
	_prompt_box.reset_size()
	_prompt_box.queue_redraw()
	if fresh and _prompt_box.visible and _prompt_box.is_inside_tree():
		_pop(_asked, 1.12)

## A short prompt over the player's head, without a panel.
func show_head_prompt(text: String, action: String) -> void:
	show_prompt("")
	_head_label.text = text
	_head_key.show_action(action)
	_head_prompt.visible = true
	set_process(true)
	_place_head_prompt()

func show_summary(text: String) -> void:
	_build()
	_summary.text = text.get_slice("\n", 0)
	var won := _summary.text.contains("COMPLETE") or _summary.text.contains("EXTRACTED")
	Art.shadow(_summary, 5.0, Art.CYAN if won else Art.PINK)
	for row in _summary_rows.get_children():
		_summary_rows.remove_child(row)
		row.queue_free()
	for line in text.split("\n").slice(1):
		var gap := line.rfind(" ")
		var numbered := gap > 0 and line.substr(gap + 1).is_valid_int()
		var what := Art.label(line.left(gap) if numbered else line, 20, Art.DIM, true)
		what.custom_minimum_size.x = 200
		_summary_rows.add_child(what)
		var figure := Art.slant(line.substr(gap + 1) if numbered else "", 24)
		figure.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		figure.custom_minimum_size.x = 90
		_summary_rows.add_child(figure)
	_summary_panel.visible = not text.is_empty()
	_summary_shade.visible = _summary_panel.visible
	_summary_panel.reset_size()
	if _summary_panel.visible and _summary_panel.is_inside_tree():
		_pop(_summary, 1.5)

func hide_summary() -> void:
	_build()
	_summary_panel.visible = false
	_summary_shade.visible = false

func name_boss(title: String) -> void:
	_build()
	_boss_name.text = title.to_upper()

func set_boss(health: float, max_health: float) -> void:
	_build()
	var was := _boss_panel.visible
	_boss_panel.visible = max_health > 0.0 and health > 0.0
	if _boss_panel.visible and not was and _boss_panel.is_inside_tree():
		_boss_bar.fill = "cyan"
		_boss_bar.fill = "boss"
		_pop(_boss_name, 1.6)
	if _boss_panel.visible:
		_boss_bar.share = health / max_health

## A quick swell back to size. Leaves modulate alone, which menus use to hide messages.
func _pop(part: Control, from: float = 1.25) -> void:
	if not part.is_inside_tree():
		return
	part.pivot_offset = part.get_combined_minimum_size() * 0.5
	part.scale = Vector2.ONE * from
	part.create_tween().tween_property(part, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _on_scrap(scrap: int) -> void:
	if scrap != _scrap:
		_pop(_scrap_label)
	_scrap = scrap
	_refresh()

func set_data_home(home: bool) -> void:
	_build()
	_data_home = home
	_data_label.text = ""
	_coin_label.text = ""
	_on_data()

func _on_data() -> void:
	_build()
	var now := "INF" if Run.test_mode else str(Run.records.data if _data_home else Run.data)
	if _data_label.text != "" and _data_label.text != now:
		_pop(_data_label)
	_data_label.text = now
	var coin := "INF" if Run.test_mode else str(Run.records.netcoin if _data_home else Run.netcoin)
	if _coin_label.text != "" and _coin_label.text != coin:
		_pop(_coin_label)
	_coin_label.text = coin

func _on_keys(keys: int) -> void:
	_build()
	if _key_label.text != "" and _key_label.text != str(keys):
		_pop(_key_label)
	_key_label.text = str(keys)

func _on_cybernetics() -> void:
	_build()
	var names: PackedStringArray = PackedStringArray()
	for item in Run.cybernetics + Run.chips:
		if item == null or str(item.get("display_name")).is_empty():
			continue
		# Body mods stay off the cybernetic list.
		if item is ChipData and (item as ChipData).is_body_mod():
			continue
		names.append(str(item.get("display_name")).to_upper())
	_status_label.text = "\n".join(names)
	_status_panel.visible = not names.is_empty()
	_show_burst_form()

func _show_burst_form() -> void:
	if _ability_icon == null or _player == null:
		return
	_ability_icon.call("set_form", str(_player.get("_burst_form")))

func _on_ability(progress: float, ready: bool) -> void:
	_show_burst_form()
	if ready and not _ability_ready:
		_pop(_ability_label, 1.2)
	_ability_progress = progress
	_ability_ready = ready
	_refresh()

func _on_weapon(display_name: String, weapon_id: String) -> void:
	_build()
	_weapon_label.text = display_name.to_upper()
	var id: String = Models.model_id(weapon_id)
	var data: Resource = load("res://data/weapons/%s.tres" % id)
	_melee_reach = 0.0
	if data != null and bool(data.get("melee")):
		_melee_reach = preload("res://scripts/render/world_scale.gd").metres(float(data.get("bullet_range")))
	var icon := "res://assets/ui/hud/gun_%s.png" % id
	_gun.texture = GUNS[id] if GUNS.has(id) else (load(icon) if ResourceLoader.exists(icon) else null)
	# Custom colours need the model itself. So does a gun with no flat icon.
	var painted: bool = not Models.Paint.chosen("weapon").is_empty() or _gun.texture == null
	if painted and _gun_live == null:
		_gun_live = preload("res://scripts/render/hud/item_view.gd").new(Vector2i(248, 132), true)
		_gun_live.set("zoom", 1.22)
		_gun_live.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_gun.add_child(_gun_live)
	_gun.self_modulate.a = 0.0 if painted else 1.0
	if _gun_live != null:
		_gun_live.visible = painted
		if painted:
			_gun_live.call("show_item", load("res://data/weapons/%s.tres" % id))
		else:
			_gun_live.call("clear")

func _on_health(health: int, max_health: int) -> void:
	var before := _health
	_health = health
	_max_health = max_health
	_refresh()
	if before != health and not _hearts.is_empty():
		_pop(_hearts[clampi(int(mini(before, health) * 0.5), 0, _hearts.size() - 1)], 1.4)

func _on_shield(active: bool) -> void:
	_shield = active
	_refresh()

func _on_dodge(charges: int) -> void:
	_dodge = charges
	_refresh()

func _on_dodge_refresh(progress: float, charges: int, max_charges: int) -> void:
	_dodge = charges
	_dodge_max = max_charges
	_dodge_progress = progress
	_refresh()

func _on_ammo(ammo: int, magazine_size: int) -> void:
	_ammo = ammo
	_mag = magazine_size
	_refresh()

func _on_reload_started(duration: float) -> void:
	_reloading = true
	_reload_duration = maxf(duration, 0.05)
	_reload_elapsed = 0.0
	_reload_icon.value = 0.0
	set_process(true)
	_refresh()

func _on_reload_finished() -> void:
	_reloading = false
	_reload_icon.visible = false
	set_process(false)
	_refresh()

func _process(delta: float) -> void:
	if _head_prompt != null and _head_prompt.visible:
		_place_head_prompt()
	elif not _reloading:
		set_process(false)
	if not _reloading:
		return
	_reload_elapsed += delta
	_reload_icon.value = _reload_elapsed / _reload_duration
	_place_reload_icon()

func _place_reload_icon() -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null or not is_instance_valid(_player):
		_reload_icon.visible = false
		return
	var head: Vector3 = _player.global_position + Vector3(0.0, 1.55, 0.0)
	_reload_icon.visible = not camera.is_position_behind(head)
	_reload_icon.position = camera.unproject_position(head) + Vector2(12, -40)

func _place_head_prompt() -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null or not is_instance_valid(_player):
		_head_prompt.visible = false
		return
	_head_prompt.reset_size()
	# Sits higher while the reload ring is over the head.
	var lift: float = 56.0 if _reloading else 14.0
	var head: Vector2 = camera.unproject_position(_player.global_position + Vector3(0.0, 1.55, 0.0))
	_head_prompt.position = (head - Vector2(_head_prompt.size.x * 0.5, _head_prompt.size.y + lift)).round()

func _build() -> void:
	if _built:
		return
	_built = true
	var old: Label = get_node_or_null("Label") as Label
	if old != null:
		old.visible = false
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_build_vitals(root)
	_build_weapon(root)

	_map_panel = Art.group()
	_minimap = HudMap.new()
	_map_panel.add_child(_minimap)
	_dock(root, _map_panel, Control.PRESET_TOP_RIGHT)
	_map_panel.visible = false

	_status_panel = Art.group(14.0)
	_status_label = Art.label("", 14, Art.CYAN, true)
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_status_panel.add_child(_status_label)
	_status_panel.draw.connect(func() -> void:
		var x: float = 4.0 if HudKey.touch else _status_panel.size.x - 6.0
		var edge := Rect2(x, 2, 3, _status_panel.size.y - 4)
		_status_panel.draw_rect(edge.grow(2.0), Art.INK)
		_status_panel.draw_rect(edge, Art.PINK))
	_dock(root, _status_panel, Control.PRESET_BOTTOM_RIGHT)
	_status_panel.visible = false

	_prompt_box = VBoxContainer.new()
	_prompt_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt_box.add_theme_constant_override("separation", 4)
	_prompt_box.draw.connect(_draw_prompt)
	var asked := _row(_prompt_box, 12)
	_asked = asked
	asked.alignment = BoxContainer.ALIGNMENT_CENTER
	_prompt_key = HudKey.new(18)
	asked.add_child(_prompt_key)
	_prompt = _message(22, Art.PALE)
	_prompt.add_theme_font_override("font", Art.FONT_SLANT)
	asked.add_child(_prompt)
	_prompt_detail = _message(17, Art.PALE)
	_prompt_detail.add_theme_font_override("font", Art.FONT)
	_prompt_box.add_child(_prompt_detail)
	_dock(root, _prompt_box, Control.PRESET_CENTER_BOTTOM, PROMPT_LIFT)
	_prompt_box.visible = false

	_head_prompt = _row(root, 8)
	_head_key = HudKey.new()
	_head_prompt.add_child(_head_key)
	_head_label = _message(19, Art.GOLD)
	_head_label.add_theme_font_override("font", Art.FONT_SLANT)
	_head_prompt.add_child(_head_label)
	_head_prompt.visible = false

	_talk = TalkBox.new()
	root.add_child(_talk)

	_reroll = RerollChoice.new()
	_reroll.purchased.connect(func() -> void: reroll_purchased.emit())
	_reroll.dismissed.connect(func() -> void: reroll_dismissed.emit())
	root.add_child(_reroll)

	_summary_shade = Control.new()
	_summary_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_summary_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_summary_shade.draw.connect(_draw_summary)
	_summary_shade.visible = false
	root.add_child(_summary_shade)
	_summary_panel = Art.group()
	var ending := _column(_summary_panel, 22)
	_summary = Art.slant("", 76)
	_summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ending.add_child(_summary)
	_summary_rows = GridContainer.new()
	_summary_rows.columns = 2
	_summary_rows.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_summary_rows.add_theme_constant_override("v_separation", 6)
	_summary_rows.draw.connect(func() -> void: Art.brackets(_summary_rows, Rect2(Vector2.ZERO, _summary_rows.size).grow(16.0), 16.0, Art.CYAN, 3.0))
	ending.add_child(_summary_rows)
	_dock(root, _summary_panel, Control.PRESET_CENTER)
	_summary_panel.visible = false

	_boss_panel = Art.group()
	var boss := _column(_boss_panel, 5)
	var boss_name := _message(24, Art.PALE)
	boss_name.add_theme_font_override("font", Art.FONT_SLANT)
	Art.shadow(boss_name, 3.0)
	boss_name.text = "BOSS"
	_boss_name = boss_name
	boss.add_child(boss_name)
	_boss_bar = HudBar.new(480.0, 20.0)
	_boss_bar.fill = "boss"
	boss.add_child(_boss_bar)
	_dock(root, _boss_panel, Control.PRESET_CENTER_TOP)
	_boss_panel.visible = false

	_reload_icon = HudDial.new(38.0, true)
	_reload_icon.visible = false
	root.add_child(_reload_icon)
	set_process(false)

func _build_vitals(root: Control) -> void:
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 6)
	_heart_box = GridContainer.new()
	_heart_box.columns = HEARTS_PER_ROW
	_heart_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_heart_box.add_theme_constant_override("h_separation", 2)
	_heart_box.add_theme_constant_override("v_separation", 2)
	column.add_child(_heart_box)
	_shield_label = Art.slant("SHIELD", 16, Art.CYAN)
	_shield_label.add_theme_stylebox_override("normal", Art.padding(22.0, 0, 0))
	_shield_label.draw.connect(func() -> void:
		var shape := PackedVector2Array([Vector2(3, 3), Vector2(17, 3), Vector2(17, 11), Vector2(10, 18), Vector2(3, 11)])
		Art.ring(_shield_label, shape, Art.INK, 5.0)
		_shield_label.draw_colored_polygon(shape, Art.CYAN))
	_shield_label.visible = false
	column.add_child(_shield_label)

	var pulse := Art.group()
	pulse.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	column.add_child(pulse)
	var pulse_column := _column(pulse, 2)
	var burst_row := HBoxContainer.new()
	burst_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	burst_row.add_theme_constant_override("separation", 6)
	pulse_column.add_child(burst_row)
	_ability_icon = load("res://scripts/render/hud/burst_icon.gd").new()
	burst_row.add_child(_ability_icon)
	_ability_label = Art.slant("BURST READY", 15, Art.CYAN)
	_ability_label.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	burst_row.add_child(_ability_label)
	_ability_bar = HudBar.new(190.0)
	pulse_column.add_child(_ability_bar)

	var plate := Art.group()
	plate.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	column.add_child(plate)
	var scrap := HBoxContainer.new()
	scrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scrap.add_theme_constant_override("separation", 8)
	plate.add_child(scrap)
	scrap.add_child(Art.icon(Art.SCRAP, 38.0))
	_scrap_label = Art.slant("0", 26, Art.GOLD)
	_scrap_label.custom_minimum_size = Vector2(44, 0)
	_scrap_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	scrap.add_child(_scrap_label)
	scrap.add_child(Art.icon(Art.KEY, 38.0))
	_key_label = Art.slant("", 26, Art.GOLD)
	_key_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_key_label.custom_minimum_size = Vector2(36, 0)
	scrap.add_child(_key_label)
	scrap.add_child(Art.icon(Art.DATA, 38.0))
	_data_label = Art.slant("", 26, Art.VIOLET)
	_data_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_data_label.custom_minimum_size = Vector2(40, 0)
	scrap.add_child(_data_label)
	scrap.add_child(Art.icon(Art.NETCOIN, 38.0))
	_coin_label = Art.slant("", 26, Art.MINT)
	_coin_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	scrap.add_child(_coin_label)
	column.draw.connect(func() -> void: Art.backing(column, Rect2(-10, -10, column.size.x + 34, column.size.y + 18), 26.0, MARGIN))
	_dock(root, column, Control.PRESET_TOP_LEFT)

func _build_weapon(root: Control) -> void:
	var panel := Art.group(6.0, 4.0, 14.0)
	panel.draw.connect(func() -> void:
		Art.backing(panel, Rect2(-8, -6, panel.size.x + 26, panel.size.y + 12), 22.0, 0.0 if HudKey.touch else MARGIN)
		var y := panel.size.y - 4.0
		Art.fade(panel, Vector2(0, y - 2), Vector2(panel.size.x, 6), Art.INK)
		Art.fade(panel, Vector2(0, y), Vector2(panel.size.x, 2), Art.CYAN)
		Art.slab(panel, Rect2(0, y - 3, 90, 6), Art.PINK, 2.0))
	var row := _row(panel, 16)
	_gun = Art.icon(GUNS["pistol"], 124.0)
	_gun.custom_minimum_size.y = 66.0
	row.add_child(_gun)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 2)
	row.add_child(column)
	var titles := _row(column, 12)
	_weapon_label = Art.slant("PISTOL", 18)
	_weapon_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_weapon_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	titles.add_child(_weapon_label)
	_ammo_label = Art.slant("", 24, Art.CYAN)
	titles.add_child(_ammo_label)
	_ammo_row = HudAmmo.new()
	column.add_child(_ammo_row)
	var dodge := VBoxContainer.new()
	dodge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dodge.alignment = BoxContainer.ALIGNMENT_CENTER
	dodge.add_theme_constant_override("separation", 0)
	row.add_child(dodge)
	_dial_box = _row(dodge, 2)
	_dial_box.alignment = BoxContainer.ALIGNMENT_CENTER
	var caption := Art.slant("DODGE", 13, Art.DIM)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dodge.add_child(caption)
	_weapon_panel = panel
	_dodge_box = dodge
	_dock(root, panel, Control.PRESET_BOTTOM_LEFT)

## Keeps `panel` at its edge of the screen, at its smallest size, whatever its content does.
func _dock(root: Control, panel: Control, preset: Control.LayoutPreset, margin: int = MARGIN) -> void:
	root.add_child(panel)
	_docks[panel] = [preset, margin, 0.0]
	panel.minimum_size_changed.connect(_place.bind(panel), CONNECT_DEFERRED)
	_place(panel)

func _place(panel: Control) -> void:
	var dock: Array = _docks[panel]
	panel.set_anchors_and_offsets_preset(dock[0], Control.PRESET_MODE_MINSIZE, dock[1])
	panel.position.y += dock[2]

func _row(parent: Control, gap: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", gap)
	parent.add_child(row)
	return row

func _column(parent: Control, gap: int) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", gap)
	parent.add_child(column)
	return column

## Messages and button prompts step aside while a menu is open, and come back as they were.
func set_messages_shown(shown: bool) -> void:
	for part in [_prompt_box, _head_prompt, _talk, _reroll]:
		part.modulate.a = 1.0 if shown else 0.0

func _message(size: int, color: Color) -> Label:
	var made := Art.label("", size, color, true)
	made.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	made.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return made

func _refresh() -> void:
	if not _built:
		return
	var count: int = ceili(_max_health / 2.0)
	while _hearts.size() < count:
		_hearts.append(Art.icon(Art.HEARTS[0], HEART_SIZE))
		_heart_box.add_child(_hearts[-1])
	while _hearts.size() > count:
		_hearts.pop_back().queue_free()
	var side: float = HEART_SIZE if count <= HEARTS_PER_ROW * 2 else HEART_SIZE * 0.7
	_heart_box.columns = HEARTS_PER_ROW if count <= HEARTS_PER_ROW * 2 else 11
	for i in count:
		_hearts[i].custom_minimum_size = Vector2(side, side)
		_hearts[i].texture = Art.HEARTS[clampi(_health - i * 2, 0, 2)]
	_shield_label.visible = _shield
	while _dials.size() < _dodge_max:
		_dials.append(HudDial.new())
		_dial_box.add_child(_dials[-1])
	while _dials.size() > _dodge_max:
		_dials.pop_back().queue_free()
	# The touch button shows a single dodge by itself.
	_dodge_box.visible = not HudKey.touch or _dodge_max > 1
	for i in _dials.size():
		_dials[i].show_charge(1.0 if i < _dodge else (_dodge_progress if i == _dodge else 0.0))
	_ammo_row.visible = _mag > 0
	_ammo_row.show_rounds(_ammo, _mag)
	if _mag <= 0:
		_ammo_label.text = "MELEE  %.1fm" % _melee_reach
	else:
		_ammo_label.text = "RELOAD" if _reloading else "%d/%d" % [_ammo, _mag]
	_ammo_label.add_theme_font_size_override("font_size", 18 if _mag <= 0 or _reloading else 26)
	_ammo_label.add_theme_color_override("font_color", Art.GOLD if _reloading else (Art.PINK if _mag > 1 and _ammo <= maxi(int(_mag * 0.25), 1) else Art.CYAN))
	_scrap_label.text = "INF" if Run.test_mode else str(_scrap)
	_ability_label.text = "BURST READY" if _ability_ready else "BURST %d%%" % int(_ability_progress * 100.0)
	_ability_label.add_theme_color_override("font_color", Art.CYAN if _ability_ready else Art.DIM)
	_ability_bar.fill = "cyan" if _ability_ready else "dim"
	_ability_bar.share = 1.0 if _ability_ready else _ability_progress

## Open marks either side of a message and a line under it.
func _draw_prompt() -> void:
	var color := Art.GOLD if _prompt_key.visible else Art.PINK
	var w := _asked.get_combined_minimum_size().x
	var mid := _prompt_box.size.x * 0.5
	var y := _asked.size.y * 0.5 - 7.0
	Art.slashes(_prompt_box, Vector2(mid - w * 0.5 - 40.0, y), 14.0, 2, color, 2.0)
	Art.slashes(_prompt_box, Vector2(mid + w * 0.5 + 18.0, y), 14.0, 2, color, 2.0)
	var under := Vector2(mid, _prompt_box.size.y + 6.0)
	for way in [-1.0, 1.0]:
		var reach: float = (maxf(w, _prompt_box.size.x) * 0.5 + 60.0) * way
		Art.fade(_prompt_box, under - Vector2(0, 2), Vector2(reach, 6), Art.INK)
		Art.fade(_prompt_box, under, Vector2(reach, 2), color)

func _draw_summary() -> void:
	var s := _summary_shade.size
	_summary_shade.draw_rect(Rect2(Vector2.ZERO, s), Color(Art.SHADE, 0.78))
	var color := Art.CYAN if _summary.text.contains("COMPLETE") else Art.PINK
	for y in [s.y * 0.5 - 190.0, s.y * 0.5 + 190.0]:
		for way in [-1.0, 1.0]:
			Art.fade(_summary_shade, Vector2(s.x * 0.5, y), Vector2(s.x * 0.5 * way, 3), color)
