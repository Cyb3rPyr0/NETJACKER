extends CanvasLayer
## Title screen. START RUN opens the lounge.

signal start_requested
signal test_requested
signal boss_test_requested(biome: String)
signal level_select_requested(biome: String)
signal tutorial_requested
signal quit_requested

const Art := preload("res://scripts/render/hud/hud_art.gd")
const HudButton := preload("res://scripts/render/hud/hud_button.gd")
const Backdrop := preload("res://scripts/render/hud/menu_backdrop.gd")
const StatsPanel := preload("res://scripts/render/hud/stats_panel.gd")
const SettingsMenu := preload("res://scripts/render/hud/settings_menu.gd")
const Sfx := preload("res://scripts/render/test_sfx.gd")
const FoeData := preload("res://scripts/render/foes/foe_data.gd")
const FoeBoss := preload("res://scripts/render/foes/foe_boss.gd")
const EnvBiome := preload("res://scripts/render/env/env_biome.gd")
## Right edge of the left menu column. The backdrop centres the robot in the space to the right.
const MENU_COL_RIGHT := 600.0
## Floor order for the boss list.
const BOSS_FLOORS: Array[String] = ["forge", "market", "vault", "clinic", "undercity", "transit", "casino", "station", "dojo", "plant"]

var _backdrop: Backdrop
var _logo: TextureRect
var _start: Button
var _menu_wrap: Control
var _items: VBoxContainer
var _settings: SettingsMenu
var _options_open: bool = false
var _boss_pick: Control
var _boss_open: bool = false
var _boss_button: Button
var _level_pick: Control
var _level_open: bool = false
var _level_button: Button
var _stats: StatsPanel
var _stats_button: Button
var _last := preload("res://scripts/render/hud/last_run.gd").new()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 40
	visible = false
	_backdrop = Backdrop.new()
	add_child(_backdrop)
	_menu_wrap = Control.new()
	_menu_wrap.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_menu_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_menu_wrap)
	_menu_wrap.visibility_changed.connect(func() -> void: _backdrop.dim = not _menu_wrap.visible)
	var col := VBoxContainer.new()
	col.anchor_bottom = 1.0
	col.offset_left = 70
	col.offset_right = MENU_COL_RIGHT
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 18)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu_wrap.add_child(col)
	_logo = Art.icon(Art.LOGO, 0)
	_logo.custom_minimum_size = Vector2(530, 217)
	_logo.pivot_offset = _logo.custom_minimum_size * 0.5
	col.add_child(_logo)
	_items = VBoxContainer.new()
	_items.add_theme_constant_override("separation", 6)
	_items.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	col.add_child(_items)
	_start = _button("START", func() -> void: start_requested.emit(), "left")
	_items.add_child(_start)
	_items.add_child(_button("TUTORIAL", func() -> void: tutorial_requested.emit(), "left"))
	_items.add_child(_button("TEST MODE", func() -> void: test_requested.emit(), "left"))
	_boss_button = _button("[test] BOSS TEST", _show_bosses, "left")
	_boss_button.custom_minimum_size = Vector2(460, 52)
	_items.add_child(_boss_button)
	_level_button = _button("[test] LEVEL SELECT", _show_levels, "left")
	_level_button.custom_minimum_size = Vector2(460, 52)
	_items.add_child(_level_button)
	_stats_button = _button("STATS", func() -> void:
		_menu_wrap.visible = false
		_stats.open(false), "left")
	_items.add_child(_stats_button)
	_items.add_child(_button("SETTINGS", _show_options, "left"))
	_items.add_child(_button("QUIT", func() -> void: quit_requested.emit(), "left"))
	_menu_wrap.add_child(_last)
	_settings = SettingsMenu.new()
	add_child(_settings)
	_settings.closed.connect(_close_options)
	_stats = StatsPanel.new()
	add_child(_stats)
	_stats.closed.connect(func() -> void:
		_menu_wrap.visible = true
		_stats_button.grab_focus())
	_boss_pick = _boss_page()
	add_child(_boss_pick)
	_level_pick = _level_page()
	add_child(_level_pick)

func show_menu() -> void:
	visible = true
	_backdrop.wake(true)
	var latest: Dictionary = Run.records.latest()
	_backdrop.set_floor_theme(Backdrop.theme_from_records())
	_backdrop.dress(latest)
	_last.fill(latest)
	_close_options()
	_start.grab_focus()
	_logo.scale = Vector2.ONE * 1.25
	_logo.modulate.a = 0.0
	var intro := create_tween().set_parallel()
	intro.tween_property(_logo, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	intro.tween_property(_logo, "modulate:a", 1.0, 0.25)
	var i := 0
	for item: Control in _items.get_children():
		item.modulate.a = 0.0
		intro.tween_property(item, "modulate:a", 1.0, 0.25).set_delay(0.2 + i * 0.07)
		i += 1
	_last.modulate.a = 0.0
	intro.tween_property(_last, "modulate:a", 1.0, 0.4).set_delay(0.35)

func hide_menu() -> void:
	_close_options()
	_close_bosses()
	_close_levels()
	_backdrop.wake(false)
	visible = false

func _unhandled_input(event: InputEvent) -> void:
	if visible and _stats.visible and (event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel")):
		_stats.close()
		get_viewport().set_input_as_handled()
		return
	if visible and _boss_open and (event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel")):
		_close_bosses()
		get_viewport().set_input_as_handled()
		return
	if visible and _level_open and (event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel")):
		_close_levels()
		get_viewport().set_input_as_handled()
		return
	if not visible or not _options_open:
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		if not _settings.back():
			_close_options()
		get_viewport().set_input_as_handled()

func _button(text: String, callback: Callable, mark: String = "sides") -> Button:
	var button := HudButton.new(text, mark, 32 if mark == "left" else 24)
	if mark == "left":
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.custom_minimum_size = Vector2(340, 52)
	button.pressed.connect(func() -> void: Sfx.play(self, Sfx.MENU, "MenuSfx"))
	button.pressed.connect(callback)
	return button

func _boss_page() -> Control:
	var wrap := CenterContainer.new()
	wrap.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	wrap.mouse_filter = Control.MOUSE_FILTER_STOP
	wrap.visible = false
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	wrap.add_child(col)
	col.add_child(Art.title("BOSS TEST"))
	var first: Button = null
	for biome in BOSS_FLOORS:
		var boss_id: String = FoeData.FLOORS[biome].boss
		var title: String = str(FoeBoss.BOSSES[boss_id].title)
		var label := "%s  %s" % [EnvBiome.title(biome), title]
		var button := _button(label, func() -> void: boss_test_requested.emit(biome), "left")
		button.custom_minimum_size = Vector2(520, 40)
		col.add_child(button)
		if first == null:
			first = button
	col.add_child(_button("BACK", _close_bosses, "left"))
	wrap.set_meta("first", first)
	return wrap

func _show_bosses() -> void:
	_boss_open = true
	_menu_wrap.visible = false
	_boss_pick.visible = true
	var first: Button = _boss_pick.get_meta("first")
	if first != null:
		first.grab_focus()

func _close_bosses() -> void:
	_boss_open = false
	if _boss_pick != null:
		_boss_pick.visible = false
	if _menu_wrap != null:
		_menu_wrap.visible = true
	if _boss_button != null:
		_boss_button.grab_focus()

func _level_page() -> Control:
	var wrap := CenterContainer.new()
	wrap.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	wrap.mouse_filter = Control.MOUSE_FILTER_STOP
	wrap.visible = false
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	wrap.add_child(col)
	col.add_child(Art.title("LEVEL SELECT"))
	var first: Button = null
	for biome in BOSS_FLOORS:
		var button := _button(EnvBiome.title(biome), func() -> void: level_select_requested.emit(biome), "left")
		button.custom_minimum_size = Vector2(520, 40)
		col.add_child(button)
		if first == null:
			first = button
	col.add_child(_button("BACK", _close_levels, "left"))
	wrap.set_meta("first", first)
	return wrap

func _show_levels() -> void:
	_level_open = true
	_menu_wrap.visible = false
	_level_pick.visible = true
	var first: Button = _level_pick.get_meta("first")
	if first != null:
		first.grab_focus()

func _close_levels() -> void:
	_level_open = false
	if _level_pick != null:
		_level_pick.visible = false
	if _menu_wrap != null:
		_menu_wrap.visible = true
	if _level_button != null:
		_level_button.grab_focus()

func _show_options() -> void:
	_options_open = true
	_menu_wrap.visible = false
	_settings.open()

func _close_options() -> void:
	_options_open = false
	_boss_open = false
	_level_open = false
	if _boss_pick != null:
		_boss_pick.visible = false
	if _level_pick != null:
		_level_pick.visible = false
	_stats.visible = false
	if _settings != null:
		_settings.visible = false
	if _menu_wrap != null:
		_menu_wrap.visible = true
	if _start != null:
		_start.grab_focus()

