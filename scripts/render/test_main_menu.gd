extends CanvasLayer
## 3D test title screen. START RUN opens the lounge.

signal start_requested
signal quit_requested

const Art := preload("res://scripts/render/hud/hud_art.gd")
const Keybinds := preload("res://scripts/render/test_keybinds.gd")
const StatsPanel := preload("res://scripts/render/hud/stats_panel.gd")
const Sfx := preload("res://scripts/render/test_sfx.gd")
const FONT: FontFile = preload("res://assets/fonts/menu.ttf")
const FONT_BOLD: FontFile = preload("res://assets/fonts/menu_bold.ttf")
const CYAN: Color = Color(0.15, 0.95, 0.9, 1)
const AMBER: Color = Color(1.0, 0.72, 0.22, 1)
const DIM: Color = Color(0.42, 0.62, 0.60, 1)

var _start: Button
var _note: Label
var _menu_wrap: Control
var _options_wrap: Control
var _volume: HSlider
var _volume_value: Label
var _fullscreen: Button
var _back: Button
var _options_open: bool = false
var _binds: Keybinds
var _binds_button: Button
var _stats: StatsPanel
var _stats_button: Button

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 40
	visible = false
	var backdrop := ColorRect.new()
	backdrop.color = Color(0.02, 0.025, 0.03, 1)
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(backdrop)
	_menu_wrap = _centered_panel()
	add_child(_menu_wrap)
	var col := _menu_wrap.get_meta("col") as VBoxContainer
	var caption := _label("NETJACKER // TERMINAL", FONT, 14, DIM)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(caption)
	var title := _label("NETJACKER", FONT_BOLD, 36, CYAN)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(title)
	var sub := _label("FLOOR TEST", FONT, 14, AMBER)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(sub)
	_start = _button("START RUN", func() -> void: start_requested.emit())
	col.add_child(_start)
	_stats_button = _button("STATS", func() -> void:
		_menu_wrap.visible = false
		_stats.open(false))
	col.add_child(_stats_button)
	col.add_child(_button("OPTIONS", _show_options))
	col.add_child(_button("QUIT", func() -> void: quit_requested.emit()))
	_note = _label("", FONT, 14, DIM)
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_note)
	_options_wrap = _build_options()
	add_child(_options_wrap)
	_options_wrap.visible = false
	_stats = StatsPanel.new()
	add_child(_stats)
	_stats.closed.connect(func() -> void:
		_menu_wrap.visible = true
		_stats_button.grab_focus())
	_binds = Keybinds.new()
	add_child(_binds)
	_binds.closed.connect(func() -> void:
		_options_wrap.visible = true
		_binds_button.grab_focus()
	)

func show_menu() -> void:
	visible = true
	_note.text = ""
	_close_options()
	_start.grab_focus()

func hide_menu() -> void:
	_close_options()
	visible = false

func _unhandled_input(event: InputEvent) -> void:
	if visible and _stats.visible and (event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel")):
		_stats.close()
		get_viewport().set_input_as_handled()
		return
	if not visible or not _options_open:
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		if _binds.visible:
			_binds.close()
		else:
			_close_options()
			_start.grab_focus()
		get_viewport().set_input_as_handled()

func _button(text: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(280, 42)
	Art.bare_button(button, FONT, 20, CYAN, AMBER)
	button.pressed.connect(func() -> void: Sfx.play(self, Sfx.MENU, "MenuSfx"))
	button.pressed.connect(callback)
	return button

func _show_options() -> void:
	_options_open = true
	_note.text = ""
	_menu_wrap.visible = false
	_options_wrap.visible = true
	_sync_options()
	_volume.grab_focus()

func _close_options() -> void:
	_options_open = false
	_stats.visible = false
	if _binds != null:
		_binds.visible = false
	if _options_wrap != null:
		_options_wrap.visible = false
	if _menu_wrap != null:
		_menu_wrap.visible = true

func _build_options() -> Control:
	var wrap := _centered_panel()
	var col := wrap.get_meta("col") as VBoxContainer
	var title := _label("NETJACKER // OPTIONS", FONT_BOLD, 20, CYAN)
	col.add_child(title)
	var volume_row := HBoxContainer.new()
	volume_row.add_theme_constant_override("separation", 10)
	col.add_child(volume_row)
	volume_row.add_child(_label("VOLUME", FONT, 14, CYAN))
	_volume_value = _label("100%", FONT, 14, AMBER)
	_volume_value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_volume_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	volume_row.add_child(_volume_value)
	_volume = HSlider.new()
	_volume.min_value = 0.0
	_volume.max_value = 100.0
	_volume.step = 1.0
	_volume.custom_minimum_size = Vector2(280, 22)
	_style_slider(_volume)
	_volume.value_changed.connect(_on_volume_changed)
	col.add_child(_volume)
	_fullscreen = _button("FULLSCREEN  OFF", _toggle_fullscreen)
	col.add_child(_fullscreen)
	_binds_button = _button("KEYBINDS", func() -> void:
		_options_wrap.visible = false
		_binds.open()
	)
	col.add_child(_binds_button)
	_back = _button("BACK", func() -> void:
		_close_options()
		_start.grab_focus()
	)
	col.add_child(_back)
	return wrap

func _centered_panel() -> Control:
	var wrap := CenterContainer.new()
	wrap.set_anchors_preset(Control.PRESET_FULL_RECT)
	wrap.mouse_filter = Control.MOUSE_FILTER_STOP
	var panel: PanelContainer = Art.group()
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.custom_minimum_size = Vector2(380, 0)
	wrap.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(col)
	wrap.set_meta("col", col)
	return wrap

func _label(text: String, font: FontFile, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	return label

func _style_slider(slider: HSlider) -> void:
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0.07, 0.075, 0.09, 1)
	track.border_color = Color(0.20, 0.22, 0.25, 1)
	track.set_border_width_all(2)
	track.set_corner_radius_all(0)
	track.content_margin_top = 6
	track.content_margin_bottom = 6
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.15, 0.95, 0.9, 0.45)
	fill.set_corner_radius_all(0)
	slider.add_theme_stylebox_override("slider", track)
	slider.add_theme_stylebox_override("grabber_area", fill)
	slider.add_theme_stylebox_override("grabber_area_highlight", fill)

func _sync_options() -> void:
	var settings: Node = get_node_or_null("/root/GameSettings")
	var volume: float = 1.0
	var fullscreen: bool = false
	if settings != null:
		volume = float(settings.get("volume"))
		fullscreen = bool(settings.get("fullscreen"))
	_volume.set_value_no_signal(volume * 100.0)
	_refresh_volume_label(volume)
	_refresh_fullscreen_label(fullscreen)

func _on_volume_changed(value: float) -> void:
	var volume: float = clampf(value / 100.0, 0.0, 1.0)
	_refresh_volume_label(volume)
	var settings: Node = get_node_or_null("/root/GameSettings")
	if settings != null:
		settings.call("set_volume", volume)

func _toggle_fullscreen() -> void:
	var settings: Node = get_node_or_null("/root/GameSettings")
	var on: bool = true
	if settings != null:
		on = not bool(settings.get("fullscreen"))
		settings.call("set_fullscreen", on)
	_refresh_fullscreen_label(on)

func _refresh_volume_label(volume: float) -> void:
	_volume_value.text = "%d%%" % int(round(volume * 100.0))

func _refresh_fullscreen_label(on: bool) -> void:
	_fullscreen.text = "FULLSCREEN  ON" if on else "FULLSCREEN  OFF"
