extends CanvasLayer
## Title screen. START RUN opens the lounge.

signal start_requested
signal tutorial_requested
signal quit_requested

const Art := preload("res://scripts/render/hud/hud_art.gd")
const HudButton := preload("res://scripts/render/hud/hud_button.gd")
const Backdrop := preload("res://scripts/render/hud/menu_backdrop.gd")
const Keybinds := preload("res://scripts/render/test_keybinds.gd")
const StatsPanel := preload("res://scripts/render/hud/stats_panel.gd")
const GraphicsPanel := preload("res://scripts/render/hud/graphics_panel.gd")
const Sfx := preload("res://scripts/render/test_sfx.gd")

var _backdrop: Backdrop
var _logo: TextureRect
var _start: Button
var _menu_wrap: Control
var _items: VBoxContainer
var _options_wrap: Control
var _volume: HSlider
var _volume_value: Label
var _graphics: GraphicsPanel
var _graphics_button: Button
var _back: Button
var _options_open: bool = false
var _binds: Keybinds
var _binds_button: Button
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
	col.offset_right = 600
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
	_start = _button("START RUN", func() -> void: start_requested.emit(), "left")
	_items.add_child(_start)
	_stats_button = _button("STATS", func() -> void:
		_menu_wrap.visible = false
		_stats.open(false), "left")
	_items.add_child(_stats_button)
	_items.add_child(_button("TUTORIAL", func() -> void: tutorial_requested.emit(), "left"))
	_items.add_child(_button("OPTIONS", _show_options, "left"))
	_items.add_child(_button("QUIT", func() -> void: quit_requested.emit(), "left"))
	_menu_wrap.add_child(_last)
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

	_graphics = GraphicsPanel.new()
	add_child(_graphics)
	_graphics.closed.connect(func() -> void:
		_options_wrap.visible = true
		_graphics_button.grab_focus()
	)

func show_menu() -> void:
	visible = true
	_backdrop.wake(true)
	var latest: Dictionary = Run.records.latest()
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
	_backdrop.wake(false)
	visible = false

func _unhandled_input(event: InputEvent) -> void:
	if visible and _stats.visible and (event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel")):
		_stats.close()
		get_viewport().set_input_as_handled()
		return
	if not visible or not _options_open:
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		if _graphics.visible:
			_graphics.close()
		elif _binds.visible:
			_binds.close()
		else:
			_close_options()
			_start.grab_focus()
		get_viewport().set_input_as_handled()

func _button(text: String, callback: Callable, mark: String = "sides") -> Button:
	var button := HudButton.new(text, mark, 32 if mark == "left" else 24)
	if mark == "left":
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.custom_minimum_size = Vector2(340, 52)
	button.pressed.connect(func() -> void: Sfx.play(self, Sfx.MENU, "MenuSfx"))
	button.pressed.connect(callback)
	return button

func _show_options() -> void:
	_options_open = true
	_menu_wrap.visible = false
	_options_wrap.visible = true
	_sync_options()
	_volume.grab_focus()

func _close_options() -> void:
	_options_open = false
	_stats.visible = false
	_graphics.visible = false
	if _binds != null:
		_binds.visible = false
	if _options_wrap != null:
		_options_wrap.visible = false
	if _menu_wrap != null:
		_menu_wrap.visible = true

func _build_options() -> Control:
	var wrap := CenterContainer.new()
	wrap.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	wrap.mouse_filter = Control.MOUSE_FILTER_STOP
	var col := VBoxContainer.new()
	col.custom_minimum_size = Vector2(420, 0)
	col.add_theme_constant_override("separation", 12)
	wrap.add_child(col)
	col.add_child(Art.title("OPTIONS"))
	var volume_row := HBoxContainer.new()
	col.add_child(volume_row)
	var name_label := Art.section("VOLUME", 20)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	volume_row.add_child(name_label)
	_volume_value = Art.slant("100%", 22)
	_volume_value.custom_minimum_size.x = 80
	_volume_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	volume_row.add_child(_volume_value)
	_volume = HSlider.new()
	_volume.min_value = 0.0
	_volume.max_value = 100.0
	_volume.step = 1.0
	_volume.custom_minimum_size = Vector2(400, 34)
	Art.slider(_volume)
	_volume.value_changed.connect(_on_volume_changed)
	col.add_child(_volume)
	_graphics_button = _button("GRAPHICS", func() -> void:
		_options_wrap.visible = false
		_graphics.open()
	)
	col.add_child(_graphics_button)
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

func _sync_options() -> void:
	var settings: Node = get_node_or_null("/root/GameSettings")
	var volume: float = 1.0
	if settings != null:
		volume = float(settings.get("volume"))
	_volume.set_value_no_signal(volume * 100.0)
	_refresh_volume_label(volume)

func _on_volume_changed(value: float) -> void:
	var volume: float = clampf(value / 100.0, 0.0, 1.0)
	_refresh_volume_label(volume)
	Sfx.cue(self, "ui-hover", -6.0, 0.8 + volume * 0.5, 0.0, 0.08)
	var settings: Node = get_node_or_null("/root/GameSettings")
	if settings != null:
		settings.call("set_volume", volume)

func _refresh_volume_label(volume: float) -> void:
	_volume_value.text = "%d%%" % int(round(volume * 100.0))
