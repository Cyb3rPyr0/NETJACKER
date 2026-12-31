extends CenterContainer
## Settings page for the main menu and the pause menu. Categories open their own pages.

signal closed

const Art := preload("res://scripts/render/hud/hud_art.gd")
const HudButton := preload("res://scripts/render/hud/hud_button.gd")
const Sfx := preload("res://scripts/render/test_sfx.gd")
const GraphicsPanel := preload("res://scripts/render/hud/graphics_panel.gd")
const Keybinds := preload("res://scripts/render/test_keybinds.gd")

var graphics: GraphicsPanel
var binds: Keybinds

var _home: Control
var _audio: Control
var _category := ""
var _sliders: Dictionary = {}
var _values: Dictionary = {}
var _mute: Button
var _first: Button

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	graphics = GraphicsPanel.new()
	add_child(graphics)
	graphics.closed.connect(_back_home)
	binds = Keybinds.new()
	add_child(binds)
	binds.closed.connect(_back_home)
	_home = _page("SETTINGS")
	var col: VBoxContainer = _home.get_meta("col")
	_first = _button("AUDIO", _show_audio)
	col.add_child(_first)
	col.add_child(_button("GRAPHICS", _show_graphics))
	col.add_child(_button("CONTROLS", _show_controls))
	col.add_child(_button("BACK", close))
	_audio = _audio_page()

func open() -> void:
	visible = true
	_back_home()

func close() -> void:
	graphics.visible = false
	binds.visible = false
	_audio.visible = false
	_home.visible = false
	visible = false
	closed.emit()

## Closes the page on top. Returns false when settings itself should close.
func back() -> bool:
	if graphics.visible:
		graphics.close()
		return true
	if binds.visible:
		binds.close()
		return true
	if _audio.visible:
		_back_home()
		return true
	return false

func _page(title: String) -> Control:
	var wrap := VBoxContainer.new()
	wrap.add_theme_constant_override("separation", 12)
	wrap.custom_minimum_size = Vector2(420, 0)
	add_child(wrap)
	wrap.add_child(Art.title(title))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	wrap.add_child(col)
	wrap.set_meta("col", col)
	wrap.visible = false
	return wrap

func _audio_page() -> Control:
	var wrap := _page("AUDIO")
	var col: VBoxContainer = wrap.get_meta("col")
	for key in ["volume", "music", "sfx"]:
		col.add_child(_slider_row(key, {"volume": "MASTER", "music": "MUSIC", "sfx": "EFFECTS"}[key]))
	_mute = _button("MUTE ALL  OFF", _toggle_mute)
	col.add_child(_mute)
	col.add_child(_button("BACK", _back_home))
	return wrap

func _slider_row(key: String, title: String) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	var row := HBoxContainer.new()
	box.add_child(row)
	var name_label := Art.section(title, 20)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name_label)
	var value := Art.slant("100%", 22)
	value.custom_minimum_size.x = 80
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(value)
	_values[key] = value
	var bar := HSlider.new()
	bar.min_value = 0.0
	bar.max_value = 100.0
	bar.step = 1.0
	bar.custom_minimum_size = Vector2(400, 34)
	Art.slider(bar)
	bar.value_changed.connect(_on_level.bind(key))
	box.add_child(bar)
	_sliders[key] = bar
	return box

func _show_audio() -> void:
	_category = "audio"
	_home.visible = false
	_sync_audio()
	_audio.visible = true
	(_sliders["volume"] as HSlider).grab_focus()

func _show_graphics() -> void:
	_category = "graphics"
	_home.visible = false
	graphics.open()

func _show_controls() -> void:
	_category = "controls"
	_home.visible = false
	binds.open()

func _back_home() -> void:
	graphics.visible = false
	binds.visible = false
	_audio.visible = false
	_home.visible = true
	_first.grab_focus()

func _sync_audio() -> void:
	var settings: Node = get_node_or_null("/root/GameSettings")
	if settings == null:
		return
	for key in _sliders:
		var level: float = float(settings.get(key))
		(_sliders[key] as HSlider).set_value_no_signal(level * 100.0)
		(_values[key] as Label).text = "%d%%" % int(round(level * 100.0))
	_mute.text = "MUTE ALL  ON" if bool(settings.get("muted")) else "MUTE ALL  OFF"

func _on_level(value: float, key: String) -> void:
	var level: float = clampf(value / 100.0, 0.0, 1.0)
	(_values[key] as Label).text = "%d%%" % int(round(level * 100.0))
	var settings: Node = get_node_or_null("/root/GameSettings")
	if settings == null:
		return
	match key:
		"volume":
			settings.call("set_volume", level)
		"music":
			settings.call("set_music", level)
		"sfx":
			settings.call("set_sfx", level)
	Sfx.cue(self, "ui-hover", -6.0, 0.8 + level * 0.5, 0.0, 0.08)

func _toggle_mute() -> void:
	var settings: Node = get_node_or_null("/root/GameSettings")
	if settings == null:
		return
	settings.call("set_muted", not bool(settings.get("muted")))
	_sync_audio()

func _button(text: String, callback: Callable) -> Button:
	var button := HudButton.new(text)
	button.pressed.connect(func() -> void: Sfx.play(self, Sfx.MENU, "MenuSfx"))
	button.pressed.connect(callback)
	return button
