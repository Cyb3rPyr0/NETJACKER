extends CanvasLayer
## Test-room readout, drawn as one unlit metal terminal.

const HeartIcon := preload("res://scripts/ui/heart_icon.gd")
const DodgePip := preload("res://scripts/ui/dodge_pip.gd")
const PistolIcon := preload("res://scripts/render/test_pistol_icon.gd")
const ScrapIcon := preload("res://scripts/ui/scrap_icon.gd")
const MinimapScript := preload("res://scripts/ui/minimap.gd")
const TerminalPanel := preload("res://scripts/ui/terminal_panel.gd")
const ReloadIcon := preload("res://scripts/ui/reload_icon.gd")
const FONT: FontFile = preload("res://assets/fonts/menu.ttf")
const FONT_BOLD: FontFile = preload("res://assets/fonts/menu_bold.ttf")

const CYAN: Color = Color(0.15, 0.95, 0.9, 1)
const AMBER: Color = Color(1.0, 0.72, 0.22, 1)
const DIM: Color = Color(0.45, 0.72, 0.7, 1)

var _health: int = 6
var _max_health: int = 6
var _shield: bool = false
var _shield_label: Label
var _dodge: int = 1
var _dodge_max: int = 1
var _dodge_caption: Label
var _dodge_progress: float = 1.0
var _ammo: int = 7
var _mag: int = 7
var _reloading: bool = false
var _reload_duration: float = 1.0
var _reload_elapsed: float = 0.0
var _reload_icon: Control
var _player: Node3D
var _status_label: Label
var _vitals: Control
var _weapon_panel: Control

var _hearts: Array[Control] = []
var _heart_box: HBoxContainer
var _pip: Control
var _ammo_label: Label
var _weapon_label: Label
var _gun: Control
var _room_label: Label
var _scrap_label: Label
var _ability_label: Label
var _cyber_label: Label
var _prompt: Label
var _prompt_panel: Control
var _summary: Label
var _summary_panel: Control
var _boss_label: Label
var _boss_panel: Control
var _minimap: Control
var _scrap: int = 0
var _ability_progress: float = 1.0
var _ability_ready: bool = true
var _built: bool = false

func _ready() -> void:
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
	_scrap = Run.scrap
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
	_refresh()

func set_room(text: String) -> void:
	_build()
	_room_label.text = text
	_refresh_status()

func set_minimap(visited: Array, kinds: Dictionary, current: Vector2i, cells: Array, shown: bool) -> void:
	_build()
	_minimap.visible = shown
	if shown:
		_minimap.call("show_rooms", visited, kinds, current, cells)
	_place_minimap()
	_place_minimap.call_deferred()

func show_prompt(text: String) -> void:
	_build()
	_prompt.text = text
	var shown: bool = not text.is_empty()
	_prompt.visible = shown
	_prompt_panel.visible = shown

func show_summary(text: String) -> void:
	_build()
	_summary.text = text
	_summary_panel.visible = not text.is_empty()

func hide_summary() -> void:
	_build()
	_summary_panel.visible = false

func set_boss(health: float, max_health: float) -> void:
	_build()
	if max_health <= 0.0 or health <= 0.0:
		_boss_panel.visible = false
		return
	_boss_panel.visible = true
	_boss_label.text = "BOSS %d / %d" % [ceili(health), int(max_health)]

func _on_scrap(scrap: int) -> void:
	_scrap = scrap
	_refresh()

func _on_keys(_keys: int) -> void:
	_on_cybernetics()

func _on_cybernetics() -> void:
	_build()
	var names: PackedStringArray = PackedStringArray()
	for cyber in Run.cybernetics:
		if cyber == null:
			continue
		var title: String = str(cyber.get("display_name"))
		if not title.is_empty():
			names.append(title.to_upper())
	for chip in Run.chips:
		if chip == null:
			continue
		var chip_name: String = str(chip.get("display_name"))
		if not chip_name.is_empty():
			names.append(chip_name.to_upper())
	if Run.keys > 0:
		names.append("KEYS %d" % Run.keys)
	if _cyber_label != null:
		_cyber_label.text = "  ".join(names)
		_cyber_label.visible = not names.is_empty()
	_refresh_status()
	_refresh()

func _on_ability(progress: float, ready: bool) -> void:
	_ability_progress = progress
	_ability_ready = ready
	_refresh()

func _on_weapon(display_name: String, weapon_id: String) -> void:
	_build()
	_weapon_label.text = display_name.to_upper()
	_gun.call("set_weapon", weapon_id)

func _on_health(health: int, max_health: int) -> void:
	_health = health
	_max_health = max_health
	_refresh()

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
	if _reload_icon != null:
		_reload_icon.visible = true
		_reload_icon.set("progress", 0.0)
	set_process(true)
	_refresh()

func _on_reload_finished() -> void:
	_reloading = false
	if _reload_icon != null:
		_reload_icon.visible = false
		_reload_icon.set("progress", 0.0)
	set_process(false)
	_refresh()

func _process(delta: float) -> void:
	if not _reloading or _reload_icon == null:
		return
	_reload_elapsed += delta
	_reload_icon.set("progress", clampf(_reload_elapsed / _reload_duration, 0.0, 1.0))
	_place_reload_icon()

func _place_reload_icon() -> void:
	if _reload_icon == null or _player == null or not is_instance_valid(_player):
		return
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return
	var head: Vector3 = _player.global_position + Vector3(0.0, 1.55, 0.0)
	if camera.is_position_behind(head):
		_reload_icon.visible = false
		return
	_reload_icon.visible = true
	var screen: Vector2 = camera.unproject_position(head)
	_reload_icon.size = Vector2(22, 22)
	_reload_icon.position = screen + Vector2(10, -24)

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

	var vitals := _panel()
	_vitals = vitals
	vitals.position = Vector2(16, 14)
	root.add_child(vitals)
	var vitals_col := _column(vitals)
	_ability_label = _caption("PULSE READY")
	vitals_col.add_child(_ability_label)
	_heart_box = HBoxContainer.new()
	_heart_box.add_theme_constant_override("separation", 3)
	_heart_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vitals_col.add_child(_heart_box)
	_shield_label = _caption("SHIELD")
	_shield_label.visible = false
	vitals_col.add_child(_shield_label)
	var scrap_row := HBoxContainer.new()
	scrap_row.add_theme_constant_override("separation", 8)
	scrap_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scrap_row.add_child(ScrapIcon.new())
	_scrap_label = Label.new()
	_scrap_label.text = "0"
	_scrap_label.add_theme_font_override("font", FONT_BOLD)
	_scrap_label.add_theme_font_size_override("font_size", 20)
	_scrap_label.add_theme_color_override("font_color", AMBER)
	_scrap_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scrap_row.add_child(_scrap_label)
	vitals_col.add_child(scrap_row)

	var weapon := _panel()
	_weapon_panel = weapon
	weapon.set_anchors_preset(Control.PRESET_TOP_LEFT)
	root.add_child(weapon)
	if not root.resized.is_connected(_place_weapon):
		root.resized.connect(_place_weapon)
	_place_weapon()
	_place_weapon.call_deferred()
	var weapon_row := HBoxContainer.new()
	weapon_row.add_theme_constant_override("separation", 12)
	weapon_row.alignment = BoxContainer.ALIGNMENT_CENTER
	weapon_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	weapon.add_child(weapon_row)
	_gun = PistolIcon.new()
	weapon_row.add_child(_gun)
	var ammo_col := VBoxContainer.new()
	ammo_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ammo_col.add_theme_constant_override("separation", 0)
	weapon_row.add_child(ammo_col)
	_weapon_label = _caption("PISTOL")
	ammo_col.add_child(_weapon_label)
	_ammo_label = Label.new()
	_ammo_label.add_theme_font_override("font", FONT_BOLD)
	_ammo_label.add_theme_font_size_override("font_size", 26)
	_ammo_label.add_theme_color_override("font_color", AMBER)
	ammo_col.add_child(_ammo_label)
	var dodge_col := VBoxContainer.new()
	dodge_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dodge_col.add_theme_constant_override("separation", 2)
	dodge_col.alignment = BoxContainer.ALIGNMENT_CENTER
	weapon_row.add_child(dodge_col)
	_pip = DodgePip.new()
	dodge_col.add_child(_pip)
	_dodge_caption = _caption("DODGE 1/1")
	_dodge_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dodge_caption.custom_minimum_size = Vector2(96, 0)
	_dodge_caption.clip_text = false
	dodge_col.add_child(_dodge_caption)

	var status := _panel()
	status.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	status.position = Vector2(-246, -78)
	status.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	status.grow_vertical = Control.GROW_DIRECTION_BEGIN
	status.custom_minimum_size = Vector2(230, 52)
	root.add_child(status)
	_status_label = Label.new()
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_label.add_theme_font_override("font", FONT)
	_status_label.add_theme_font_size_override("font_size", 13)
	_status_label.add_theme_color_override("font_color", CYAN)
	_status_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status.add_child(_status_label)
	_room_label = _caption("ROOM")
	_cyber_label = _caption("")
	_cyber_label.visible = false

	_reload_icon = ReloadIcon.new()
	_reload_icon.name = "ReloadIcon"
	_reload_icon.visible = false
	_reload_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_reload_icon)
	set_process(false)

	_minimap = MinimapScript.new()
	_minimap.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_minimap.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	root.add_child(_minimap)
	if not root.resized.is_connected(_place_minimap):
		root.resized.connect(_place_minimap)
	_place_minimap()
	_vitals.position = Vector2(16, 14)

	_prompt_panel = _panel()
	_prompt_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt_panel.position = Vector2(-260, -88)
	_prompt_panel.custom_minimum_size = Vector2(520, 72)
	_prompt_panel.visible = false
	root.add_child(_prompt_panel)
	_prompt = Label.new()
	_prompt.set_anchors_preset(Control.PRESET_FULL_RECT)
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_prompt.add_theme_font_override("font", FONT_BOLD)
	_prompt.add_theme_font_size_override("font_size", 16)
	_prompt.add_theme_color_override("font_color", CYAN)
	_prompt.visible = false
	_prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt_panel.add_child(_prompt)

	_summary_panel = _panel()
	_summary_panel.set_anchors_preset(Control.PRESET_CENTER)
	_summary_panel.position = Vector2(-180, -70)
	_summary_panel.custom_minimum_size = Vector2(360, 140)
	_summary_panel.visible = false
	root.add_child(_summary_panel)
	_summary = Label.new()
	_summary.set_anchors_preset(Control.PRESET_FULL_RECT)
	_summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_summary.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_summary.add_theme_font_override("font", FONT_BOLD)
	_summary.add_theme_font_size_override("font_size", 18)
	_summary.add_theme_color_override("font_color", AMBER)
	_summary.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_summary_panel.add_child(_summary)

	_boss_panel = _panel()
	_boss_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_boss_panel.position = Vector2(-140, 16)
	_boss_panel.custom_minimum_size = Vector2(280, 36)
	_boss_panel.visible = false
	root.add_child(_boss_panel)
	_boss_label = Label.new()
	_boss_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_boss_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_boss_label.add_theme_font_override("font", FONT_BOLD)
	_boss_label.add_theme_font_size_override("font_size", 16)
	_boss_label.add_theme_color_override("font_color", AMBER)
	_boss_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_panel.add_child(_boss_label)

func _panel() -> PanelContainer:
	var panel: PanelContainer = TerminalPanel.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return panel

func _column(panel: PanelContainer) -> VBoxContainer:
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 6)
	panel.add_child(col)
	return col

func _caption(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_override("font", FONT)
	label.add_theme_font_size_override("font_size", 14)
	label.add_theme_color_override("font_color", CYAN)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label

func _refresh() -> void:
	if not _built:
		return
	var count: int = ceili(_max_health / 2.0)
	if _hearts.size() != count:
		for heart in _hearts:
			heart.queue_free()
		_hearts.clear()
		for i in count:
			var heart: Control = HeartIcon.new()
			_heart_box.add_child(heart)
			_hearts.append(heart)
	for i in count:
		_hearts[i].set("state", clampi(_health - i * 2, 0, 2))
	if _shield_label != null:
		_shield_label.visible = _shield
	if _dodge > 0:
		_pip.set("state", 2)
	elif _dodge_progress > 0.0:
		_pip.set("state", 1)
		_pip.set("progress", _dodge_progress)
	else:
		_pip.set("state", 0)
	if _dodge_caption != null:
		_dodge_caption.text = "DODGE %d/%d" % [_dodge, _dodge_max]
	if _reloading:
		_ammo_label.text = "RELOAD"
		_ammo_label.add_theme_color_override("font_color", CYAN)
	else:
		_ammo_label.text = "%d / %d" % [_ammo, _mag] if _mag > 0 else "MELEE"
		_ammo_label.add_theme_color_override("font_color", AMBER)
	_scrap_label.text = str(_scrap)
	if _ability_ready:
		_ability_label.text = "PULSE READY"
		_ability_label.add_theme_color_override("font_color", CYAN)
	else:
		_ability_label.text = "PULSE %d%%" % int(_ability_progress * 100.0)
		_ability_label.add_theme_color_override("font_color", DIM)
	_refresh_status()
	_place_weapon()

func _refresh_status() -> void:
	if _status_label == null:
		return
	var lines: PackedStringArray = PackedStringArray()
	if _cyber_label != null and _cyber_label.visible:
		lines.append(_cyber_label.text)
	_status_label.text = "\n".join(lines)
	_status_label.get_parent().visible = not _status_label.text.is_empty()

func _place_weapon() -> void:
	if _weapon_panel == null:
		return
	var root: Control = _weapon_panel.get_parent() as Control
	if root == null:
		return
	var panel_h: float = maxf(_weapon_panel.size.y, _weapon_panel.get_combined_minimum_size().y)
	var view_h: float = get_viewport().get_visible_rect().size.y
	_weapon_panel.position = Vector2(8.0, view_h - panel_h - 8.0)

func _place_minimap() -> void:
	if _minimap == null:
		return
	var root: Control = _minimap.get_parent() as Control
	if root == null:
		return
	var map_w: float = maxf(_minimap.size.x, _minimap.custom_minimum_size.x)
	_minimap.position = Vector2(root.size.x - map_w - 16.0, 14.0)
	if _vitals != null:
		_vitals.position = Vector2(16, 14)
