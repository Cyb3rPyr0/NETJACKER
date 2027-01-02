extends CenterContainer
## Graphics page for the pause and main menus. Changes apply at once and are saved.

signal closed

const Art := preload("res://scripts/render/hud/hud_art.gd")
const HudButton := preload("res://scripts/render/hud/hud_button.gd")
const Graphics := preload("res://scripts/autoload/graphics.gd")
const Sfx := preload("res://scripts/render/test_sfx.gd")

const LEFT: Array[String] = ["preset", "aa", "scale", "fsr", "shadows", "lights", "glow", "pbr"]
const RIGHT: Array[String] = ["effects", "debris", "brightness", "fps", "vsync", "fullscreen", "show_fps", "shake", "zoom"]
const NAMES: Dictionary = {"preset": "QUALITY", "fullscreen": "FULLSCREEN"}
const HINTS: Dictionary = {
	"preset": "Sets everything that costs performance at once.",
	"aa": "Smooths jagged edges. Higher costs more.",
	"scale": "Draws the world at a lower resolution. The menus stay sharp.",
	"fsr": "Sharpens a lower render scale. FSR 2 also replaces anti-aliasing.",
	"shadows": "Shadows cast by the main light.",
	"lights": "Light thrown by lamps in the walls and floor.",
	"glow": "Soft bloom around bright things.",
	"pbr": "0 keeps the current look. 100 is full PBR. ] turns this amount off and on.",
	"effects": "Bubbles, embers, dust and the light from enemy shots.",
	"debris": "Pieces of smashed props stay on the floor.",
	"brightness": "How bright the world is drawn.",
	"fps": "Caps frames per second. A lower cap saves battery.",
	"vsync": "Matches your screen to stop tearing.",
	"fullscreen": "Fills the whole screen.",
	"show_fps": "Shows frames per second at the top of the screen.",
	"shake": "Shakes the screen on door slams and big moments.",
	"zoom": "How close the camera sits. The scroll wheel also changes this.",
}

var _settings: Node
var _gfx: Graphics
var _rows: Dictionary = {}
var _pbr_slider: HSlider
var _pbr_value: Label
var _hint: Label

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_settings = get_node_or_null("/root/GameSettings")
	if _settings == null:
		return
	_gfx = _settings.get("graphics")
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	add_child(col)
	col.add_child(Art.title("GRAPHICS"))
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 60)
	body.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(body)
	var left := LEFT.duplicate()
	var right := RIGHT.duplicate()
	if not _offered("fsr"):
		left.append(right.pop_front())
	for keys in [left, right]:
		var side := VBoxContainer.new()
		side.add_theme_constant_override("separation", 2)
		body.add_child(side)
		for key: String in keys:
			if _offered(key):
				side.add_child(_row(key))
	_hint = Art.label("", 17, Art.GOLD, true)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_hint)
	var foot := HBoxContainer.new()
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	foot.add_theme_constant_override("separation", 40)
	col.add_child(foot)
	var reset := _button("RESET TO DEFAULTS", _reset)
	reset.focus_entered.connect(func() -> void: _hint.text = "Back to the defaults for this device.")
	foot.add_child(reset)
	var back := _button("BACK", close)
	back.focus_entered.connect(func() -> void: _hint.text = "Changes are saved automatically.")
	foot.add_child(back)

func _offered(key: String) -> bool:
	if key == "fullscreen":
		return not OS.has_feature("mobile") and not OS.has_feature("web_ios")
	return Graphics.offered(key)

func _button(text: String, callback: Callable, mark: String = "sides") -> Button:
	var button := HudButton.new(text, mark)
	button.pressed.connect(func() -> void: Sfx.play(self, Sfx.MENU, "MenuSfx"))
	button.pressed.connect(callback)
	return button

func _row(key: String) -> Control:
	if key == "pbr":
		return _pbr_row()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	var name_label := Art.label(NAMES[key] if NAMES.has(key) else Graphics.OPTIONS[key][0], 18, Art.PALE, true)
	name_label.custom_minimum_size.x = 250
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(name_label)
	Art.ruled(row)
	var value := _button("", _step.bind(key, 1), "under")
	value.custom_minimum_size.x = 170
	value.add_theme_font_size_override("font_size", 20)
	value.add_theme_color_override("font_color", Art.CYAN)
	value.focus_entered.connect(func() -> void:
		_hint.text = HINTS[key]
		name_label.add_theme_color_override("font_color", Art.PINK))
	value.focus_exited.connect(func() -> void: name_label.add_theme_color_override("font_color", Art.PALE))
	value.gui_input.connect(func(event: InputEvent) -> void:
		for pair in [["ui_left", -1], ["ui_right", 1]]:
			if event.is_action_pressed(pair[0], true):
				value.accept_event()
				Sfx.play(self, Sfx.MENU, "MenuSfx")
				_step(key, pair[1]))
	_rows[key] = value
	row.add_child(_arrow("<", key, -1))
	row.add_child(value)
	row.add_child(_arrow(">", key, 1))
	return row

func _pbr_row() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var name_label := Art.label(Graphics.OPTIONS.pbr[0], 18, Art.PALE, true)
	name_label.custom_minimum_size.x = 250
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(name_label)
	Art.ruled(row)
	_pbr_slider = HSlider.new()
	_pbr_slider.min_value = 0.0
	_pbr_slider.max_value = float(Graphics.PBR_MAX)
	_pbr_slider.step = 1.0
	_pbr_slider.custom_minimum_size = Vector2(220, 34)
	_pbr_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Art.slider(_pbr_slider)
	_pbr_slider.focus_entered.connect(func() -> void:
		_hint.text = HINTS.pbr
		name_label.add_theme_color_override("font_color", Art.PINK))
	_pbr_slider.focus_exited.connect(func() -> void: name_label.add_theme_color_override("font_color", Art.PALE))
	_pbr_slider.value_changed.connect(_on_pbr_slider)
	row.add_child(_pbr_slider)
	_pbr_value = Art.label("OFF", 20, Art.CYAN, true)
	_pbr_value.custom_minimum_size.x = 56
	_pbr_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_pbr_value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(_pbr_value)
	return row

func _on_pbr_slider(value: float) -> void:
	_gfx.set_pbr_slider(int(round(value)))
	_settings.call("graphics_changed")
	_refresh()

func _arrow(text: String, key: String, by: int) -> Button:
	var arrow := Button.new()
	var way := -1.0 if text == "<" else 1.0
	arrow.draw.connect(func() -> void: Art.chevron(arrow, arrow.size * 0.5, 7.0 * way, Art.PINK if arrow.is_hovered() else Art.DIM, 3.5))
	arrow.custom_minimum_size = Vector2(56, 42)
	arrow.focus_mode = Control.FOCUS_NONE
	Art.bare_button(arrow, Art.FONT_BOLD, 22, Art.DIM, Art.PINK, "")
	arrow.mouse_entered.connect(func() -> void: (_rows[key] as Button).grab_focus())
	arrow.pressed.connect(func() -> void:
		Sfx.play(self, Sfx.MENU, "MenuSfx")
		(_rows[key] as Button).grab_focus()
		_step(key, by))
	return arrow

func open() -> void:
	_refresh()
	visible = true
	(_rows["preset"] as Button).grab_focus()

func close() -> void:
	visible = false
	closed.emit()

func _step(key: String, by: int) -> void:
	match key:
		"fullscreen":
			_settings.call("set_fullscreen", not bool(_settings.get("fullscreen")))
			_refresh()
			return
		"preset":
			var ids: Array = Graphics.PRESETS.keys()
			var at := ids.find(_gfx.preset())
			if at < 0:
				at = 0 if by < 0 else -1
			_gfx.use_preset(ids[posmod(at + by, ids.size())])
		_:
			_gfx.step(key, by)
	_settings.call("graphics_changed")
	_refresh()

func _reset() -> void:
	_gfx.values = _gfx.defaults()
	_gfx.pbr_live = true
	_settings.call("graphics_changed")
	_refresh()

func _refresh() -> void:
	if _pbr_slider != null:
		_pbr_slider.set_value_no_signal(float(_gfx.values.pbr))
		_pbr_value.text = _gfx.shown("pbr")
	for key: String in _rows:
		var text: String
		match key:
			"preset":
				text = _gfx.preset()
			"fullscreen":
				text = "ON" if bool(_settings.get("fullscreen")) else "OFF"
			_:
				text = _gfx.shown(key)
		(_rows[key] as Button).text = text
