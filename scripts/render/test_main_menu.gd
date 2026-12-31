extends CanvasLayer
## Title screen. START RUN opens the lounge.

signal start_requested
signal test_requested
signal boss_test_requested(biome: String)
signal tutorial_requested
signal quit_requested

const Art := preload("res://scripts/render/hud/hud_art.gd")
const Backdrop := preload("res://scripts/render/hud/menu_backdrop.gd")
const StatsPanel := preload("res://scripts/render/hud/stats_panel.gd")
const SettingsMenu := preload("res://scripts/render/hud/settings_menu.gd")
const Sfx := preload("res://scripts/render/test_sfx.gd")
const FoeData := preload("res://scripts/render/foes/foe_data.gd")
const FoeBoss := preload("res://scripts/render/foes/foe_boss.gd")
const EnvBiome := preload("res://scripts/render/env/env_biome.gd")
## Floor order for the boss list.
const BOSS_FLOORS: Array[String] = ["forge", "market", "vault", "clinic", "undercity", "transit", "casino", "station", "dojo"]
const COPPER := Color(0.86, 0.58, 0.28)
const MINT := Color(0.45, 0.92, 0.76)
const DIM := Color(0.62, 0.70, 0.70)
const PALE := Color(0.93, 0.95, 0.92)

var _backdrop: Backdrop
var _logo: Control
var _start: Button
var _menu_wrap: Control
var _items: VBoxContainer
var _settings: SettingsMenu
var _options_open: bool = false
var _boss_pick: Control
var _boss_open: bool = false
var _boss_button: Button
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
	col.offset_left = 48
	col.offset_right = 500
	col.offset_top = 58
	col.offset_bottom = -48
	col.alignment = BoxContainer.ALIGNMENT_BEGIN
	col.add_theme_constant_override("separation", 10)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu_wrap.add_child(col)
	_logo = _title_plate()
	col.add_child(_logo)
	_items = VBoxContainer.new()
	_items.add_theme_constant_override("separation", 2)
	_items.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	col.add_child(_items)
	_start = _button("START RUN", func() -> void: start_requested.emit())
	_items.add_child(_start)
	_items.add_child(_button("TEST MODE", func() -> void: test_requested.emit()))
	_boss_button = _button("BOSS TEST", _show_bosses)
	_items.add_child(_boss_button)
	_stats_button = _button("STATS", func() -> void:
		_menu_wrap.visible = false
		_stats.open(false))
	_items.add_child(_stats_button)
	_items.add_child(_button("TUTORIAL", func() -> void: tutorial_requested.emit()))
	_items.add_child(_button("SETTINGS", _show_options))
	_items.add_child(_button("QUIT", func() -> void: quit_requested.emit()))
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

func show_menu() -> void:
	visible = true
	_backdrop.wake(true)
	var latest: Dictionary = Run.records.latest()
	_backdrop.dress(latest)
	_last.fill(latest)
	_close_options()
	_start.grab_focus()
	_logo.scale = Vector2.ONE * 1.06
	_logo.modulate.a = 0.0
	var intro := create_tween().set_parallel()
	intro.tween_property(_logo, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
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
	if not visible or not _options_open:
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		if not _settings.back():
			_close_options()
		get_viewport().set_input_as_handled()

func _button(text: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.custom_minimum_size = Vector2(340, 38)
	button.focus_mode = Control.FOCUS_ALL
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_override("font", Art.FONT_BOLD)
	button.add_theme_font_size_override("font_size", 22)
	button.add_theme_color_override("font_color", DIM)
	for state in ["font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		button.add_theme_color_override(state, PALE)
	for state in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
		var box := StyleBoxFlat.new()
		box.content_margin_left = 18
		box.content_margin_right = 12
		box.content_margin_top = 6
		box.content_margin_bottom = 6
		box.bg_color = Color(0.08, 0.11, 0.11, 0.0)
		box.border_width_left = 0
		if state in ["hover", "focus", "pressed", "hover_pressed"]:
			box.bg_color = Color(0.10, 0.16, 0.15, 0.92)
			box.border_width_left = 4
			box.border_color = COPPER if state != "pressed" else MINT
		button.add_theme_stylebox_override(state, box)
	button.mouse_entered.connect(func() -> void:
		if not button.disabled and not button.has_focus():
			Sfx.cue(button, "ui-hover", -8.0, 1.0, 0.03, 0.05)
			button.grab_focus())
	button.pressed.connect(func() -> void: Sfx.play(self, Sfx.MENU, "MenuSfx"))
	button.pressed.connect(callback)
	return button

func _title_plate() -> Control:
	var plate := Control.new()
	plate.custom_minimum_size = Vector2(430, 118)
	plate.pivot_offset = plate.custom_minimum_size * 0.5
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.draw.connect(func() -> void:
		var r := Rect2(Vector2.ZERO, plate.size)
		plate.draw_rect(r, Color(0.08, 0.10, 0.10, 0.95))
		plate.draw_rect(r, Color(COPPER, 0.85), false, 2.0)
		plate.draw_rect(Rect2(0, 0, 8, plate.size.y), COPPER)
		for p: Vector2 in [Vector2(18, 12), Vector2(plate.size.x - 18, 12), Vector2(18, plate.size.y - 12), Vector2(plate.size.x - 18, plate.size.y - 12)]:
			plate.draw_circle(p, 3.0, Color(0.95, 0.74, 0.34))
		plate.draw_string(Art.FONT, Vector2(24, 22), "SERIAL  J4CK-04", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, MINT)
		plate.draw_string(Art.FONT_BOLD, Vector2(22, 72), "NETJACKER", HORIZONTAL_ALIGNMENT_LEFT, -1, 46, Color(0.96, 0.78, 0.38))
		plate.draw_string(Art.FONT, Vector2(24, 108), "LINK THE UNIT TO THE NET", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.62, 0.70, 0.70)))
	return plate

func _boss_page() -> Control:
	var wrap := CenterContainer.new()
	wrap.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	wrap.mouse_filter = Control.MOUSE_FILTER_STOP
	wrap.visible = false
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	wrap.add_child(col)
	var head := Art.label("BOSS TEST", 36, COPPER, true)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(head)
	var first: Button = null
	for biome in BOSS_FLOORS:
		var boss_id: String = FoeData.FLOORS[biome].boss
		var title: String = str(FoeBoss.BOSSES[boss_id].title)
		var label := "%s  %s" % [EnvBiome.title(biome), title]
		var button := _button(label, func() -> void: boss_test_requested.emit(biome))
		button.custom_minimum_size = Vector2(520, 38)
		col.add_child(button)
		if first == null:
			first = button
	col.add_child(_button("BACK", _close_bosses))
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

func _show_options() -> void:
	_options_open = true
	_menu_wrap.visible = false
	_settings.open()

func _close_options() -> void:
	_options_open = false
	_boss_open = false
	if _boss_pick != null:
		_boss_pick.visible = false
	_stats.visible = false
	if _settings != null:
		_settings.visible = false
	if _menu_wrap != null:
		_menu_wrap.visible = true
	if _start != null:
		_start.grab_focus()
