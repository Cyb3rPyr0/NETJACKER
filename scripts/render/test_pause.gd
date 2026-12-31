extends CanvasLayer
## Pause screen. Esc opens and closes it.

signal lounge_requested
signal main_menu_requested

const Art := preload("res://scripts/render/hud/hud_art.gd")
const HudKey := preload("res://scripts/render/hud/hud_key.gd")
const HudButton := preload("res://scripts/render/hud/hud_button.gd")
const Sfx := preload("res://scripts/render/test_sfx.gd")
const CharacterSheet := preload("res://scripts/render/hud/character_sheet.gd")
const ObjectivesPanel := preload("res://scripts/render/hud/objectives_panel.gd")
const StatsPanel := preload("res://scripts/render/hud/stats_panel.gd")
const GraphicsPanel := preload("res://scripts/render/hud/graphics_panel.gd")
const Keybinds := preload("res://scripts/render/test_keybinds.gd")
const TouchControls := preload("res://scripts/render/hud/touch_controls.gd")

## One see-through strip behind the menu, from the top of the screen to the bottom.
const STRIP := Color(0.03, 0.025, 0.07, 0.78)
const STRIP_WIDTH := 440.0

var allow_pause: bool = true
var in_lounge: bool = false

var _resume_button: Button
var _no_button: Button
var _lounge_button: Button
var _menu_button: Button
var _to_menu := false
var _seed_label: Label
var _confirm: Control
## The pause bind on the keyboard and on the controller.
var _keys: Array[HudKey] = []
var _key_hint: Control
var _main_panel: Control
var run_seed: int = 0
var player: Node
var _strip: ColorRect
var _sheet: CharacterSheet
var _objectives: ObjectivesPanel
var _stats: StatsPanel
var _stats_button: Button
var _graphics: GraphicsPanel
var _graphics_button: Button
var _binds: Keybinds
var _binds_button: Button

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 20
	visible = false
	var strip := ColorRect.new()
	strip.color = STRIP
	strip.anchor_left = 0.5
	strip.anchor_right = 0.5
	strip.anchor_bottom = 1.0
	strip.offset_left = -STRIP_WIDTH * 0.5
	strip.offset_right = STRIP_WIDTH * 0.5
	add_child(strip)
	_strip = strip
	strip.draw.connect(_draw_strip)
	strip.resized.connect(strip.queue_redraw)
	var wrap := CenterContainer.new()
	wrap.set_anchors_preset(Control.PRESET_FULL_RECT)
	wrap.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(wrap)
	var panel := _panel(wrap)
	_main_panel = panel
	var col := _column(panel)
	col.add_child(Art.title("PAUSED", 52))
	_seed_label = _text("", 15, Art.CYAN, true)
	col.add_child(_seed_label)
	_resume_button = _button("RESUME", resume)
	col.add_child(_resume_button)
	_stats_button = _button("STATS", _show_stats)
	col.add_child(_stats_button)
	_graphics_button = _button("GRAPHICS", _show_graphics)
	col.add_child(_graphics_button)
	_binds_button = _button("KEYBINDS", _show_keybinds)
	col.add_child(_binds_button)
	_lounge_button = _button("BACK TO WORKSHOP", _lounge)
	col.add_child(_lounge_button)
	_menu_button = _button("MAIN MENU", _menu)
	col.add_child(_menu_button)
	var hint := HBoxContainer.new()
	hint.alignment = BoxContainer.ALIGNMENT_CENTER
	hint.add_theme_constant_override("separation", 8)
	col.add_child(hint)
	_key_hint = hint
	for pad in [false, true]:
		var key := HudKey.new(13)
		_keys.append(key)
		hint.add_child(key)
		hint.add_child(_text("TO RESUME" if pad else "OR", 13, Art.DIM))
	_build_confirm(wrap)
	_sheet = CharacterSheet.new()
	add_child(_sheet)
	_sheet.hide_sheet()
	_objectives = ObjectivesPanel.new()
	add_child(_objectives)
	_stats = StatsPanel.new()
	add_child(_stats)
	_stats.closed.connect(_hide_stats)
	_graphics = GraphicsPanel.new()
	add_child(_graphics)
	_graphics.closed.connect(_hide_graphics)
	_binds = Keybinds.new()
	add_child(_binds)
	_binds.closed.connect(_hide_keybinds)

func _panel(wrap: Control) -> PanelContainer:
	var panel := Art.group()
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.custom_minimum_size = Vector2(400, 0)
	wrap.add_child(panel)
	return panel

func _column(panel: Control) -> VBoxContainer:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	panel.add_child(col)
	return col

func _text(text: String, size: int, color: Color, bold: bool = false) -> Label:
	var label := Art.label(text, size, color, bold)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label

func _button(text: String, callback: Callable) -> Button:
	var button := HudButton.new(text)
	button.pressed.connect(func() -> void: Sfx.play(self, Sfx.MENU, "MenuSfx"))
	button.pressed.connect(callback)
	return button

func _unhandled_input(event: InputEvent) -> void:
	if _graphics.visible and (event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel")):
		_graphics.close()
		get_viewport().set_input_as_handled()
		return
	if _binds.visible and (event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel")):
		_binds.close()
		get_viewport().set_input_as_handled()
		return
	if not allow_pause or not event.is_action_pressed("pause"):
		return
	if _stats.visible:
		_stats.close()
	elif get_tree().paused:
		resume()
	else:
		pause()
	get_viewport().set_input_as_handled()

## Bigger buttons and no key hint while the game is played by touch.
func set_touch(on: bool) -> void:
	_key_hint.visible = not on
	TouchControls.fit_menu(self, on)

func set_allow_pause(allowed: bool) -> void:
	allow_pause = allowed
	if not allowed and visible:
		resume()

func pause() -> void:
	if not allow_pause:
		return
	get_tree().paused = true
	Sfx.cue(self, "ui-open", -6.0, 1.0, 0.0)
	visible = true
	for i in _keys.size():
		_keys[i].show_action("pause", i == 1)
	_lounge_button.visible = not in_lounge
	if _confirm != null:
		_confirm.visible = false
	if _main_panel != null:
		_main_panel.visible = true
	if _seed_label != null:
		_seed_label.visible = not in_lounge and run_seed != 0
		_seed_label.text = "SEED %d" % run_seed
	_set_wide(false)
	_stats.visible = false
	_graphics.visible = false
	_binds.visible = false
	if player != null:
		_sheet.show_sheet(player)
	_resume_button.grab_focus()
	_strip.modulate.a = 0.0
	_main_panel.modulate.a = 0.0
	_main_panel.pivot_offset = _main_panel.get_combined_minimum_size() * 0.5
	_main_panel.scale = Vector2.ONE * 1.08
	var intro := create_tween().set_parallel()
	intro.tween_property(_strip, "modulate:a", 1.0, 0.15)
	intro.tween_property(_main_panel, "modulate:a", 1.0, 0.15)
	intro.tween_property(_main_panel, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func resume() -> void:
	if visible:
		Sfx.cue(self, "ui-close", -7.0, 1.0, 0.0)
	get_tree().paused = false
	visible = false
	_stats.visible = false
	_graphics.visible = false
	_binds.visible = false
	_sheet.hide_sheet()

func _show_stats() -> void:
	_main_panel.visible = false
	_sheet.hide_sheet()
	_set_wide(true)
	_stats.open(not in_lounge)

func _hide_stats() -> void:
	_set_wide(false)
	_main_panel.visible = true
	if player != null:
		_sheet.show_sheet(player)
	_stats_button.grab_focus()

func _show_graphics() -> void:
	_main_panel.visible = false
	_sheet.hide_sheet()
	_set_wide(true)
	# Lighter, so changes can be seen on the room behind.
	_strip.color = Color(STRIP, 0.7)
	_graphics.open()

func _hide_graphics() -> void:
	_hide_stats()
	_graphics_button.grab_focus()

func _show_keybinds() -> void:
	_main_panel.visible = false
	_sheet.hide_sheet()
	_set_wide(true)
	_binds.open()

func _hide_keybinds() -> void:
	_hide_stats()
	_binds_button.grab_focus()

## The stats page needs the whole width.
func _set_wide(wide: bool) -> void:
	_objectives.visible = not wide
	_strip.anchor_left = 0.0 if wide else 0.5
	_strip.anchor_right = 1.0 if wide else 0.5
	_strip.offset_left = 0.0 if wide else -STRIP_WIDTH * 0.5
	_strip.offset_right = 0.0 if wide else STRIP_WIDTH * 0.5
	_strip.color = Color(STRIP, 0.9) if wide else STRIP
	_strip.queue_redraw()

func _draw_strip() -> void:
	var s := _strip.size
	if s.x > STRIP_WIDTH + 1.0:
		Art.brackets(_strip, Rect2(Vector2.ZERO, s).grow(-22), 34, Color(Art.CYAN, 0.6), 3.0)
		return
	for x in [0.0, s.x - 2.0]:
		_strip.draw_rect(Rect2(x, 0, 2, s.y), Color(Art.CYAN, 0.35))
	_strip.draw_rect(Rect2(0, 0, 5, 120), Art.PINK)
	_strip.draw_rect(Rect2(s.x - 5, s.y - 120, 5, 120), Art.CYAN)
	Art.slashes(_strip, Vector2(24, 24), 14, 5, Art.PINK)
	Art.slashes(_strip, Vector2(s.x - 90, s.y - 38), 14, 5, Art.CYAN)

func _lounge() -> void:
	_to_menu = false
	if _confirm == null:
		resume()
		lounge_requested.emit()
		return
	_main_panel.visible = false
	_confirm.visible = true
	_no_button.grab_focus()

func _confirm_lounge() -> void:
	resume()
	if _to_menu:
		main_menu_requested.emit()
	else:
		lounge_requested.emit()

func _cancel_lounge() -> void:
	_confirm.visible = false
	_main_panel.visible = true
	(_menu_button if _to_menu else _lounge_button).grab_focus()

func _build_confirm(wrap: Control) -> void:
	_confirm = _panel(wrap)
	_confirm.visible = false
	var col := _column(_confirm)
	var ask := Art.slant("END THIS RUN?", 34)
	ask.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Art.shadow(ask, 3.0)
	col.add_child(ask)
	var warning := _text("All progress and currency from this run will be lost.", 17, Art.DIM)
	warning.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	warning.custom_minimum_size.x = 360
	col.add_child(warning)
	col.add_child(_button("YES", _confirm_lounge))
	_no_button = _button("NO", _cancel_lounge)
	col.add_child(_no_button)

func _menu() -> void:
	if not in_lounge:
		_to_menu = true
		_main_panel.visible = false
		_confirm.visible = true
		_no_button.grab_focus()
		return
	resume()
	main_menu_requested.emit()
