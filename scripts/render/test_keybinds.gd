extends CenterContainer
## Options page that lists and changes every bind. Changes are a draft until saved,
## and a draft where two actions share an input cannot be saved.

signal closed

const Art := preload("res://scripts/render/hud/hud_art.gd")
const HudButton := preload("res://scripts/render/hud/hud_button.gd")
const Sfx := preload("res://scripts/render/test_sfx.gd")
const CLASH := Color(1.0, 0.36, 0.3)
const HINT: String = "SELECT A BIND, THEN PRESS THE NEW KEY OR BUTTON."
const LIST_HEIGHT: float = 400.0
const CELL := 220.0
const WIDE := 678.0
## A stick or trigger counts as pressed past this point.
const PUSHED: float = 0.6

## Draft binds: [keyboard and mouse, controller], each action to event.
var _draft: Array[Dictionary] = [{}, {}]
var _buttons: Array[Dictionary] = [{}, {}]
var _names: Dictionary = {}
var _waiting: String = ""
var _waiting_pad: bool = false
var _list: VBoxContainer
var _note: Label
var _save: Button

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var panel: PanelContainer = Art.group()
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	panel.add_child(column)
	column.add_child(Art.title("KEYBINDS", 40))
	var heads := _row(column)
	heads.add_child(_cell("ACTION", CELL, Art.PINK))
	heads.add_child(_cell("KEYBOARD / MOUSE", CELL, Art.PINK, true))
	heads.add_child(_cell("CONTROLLER", CELL, Art.PINK, true))
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(WIDE, LIST_HEIGHT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	column.add_child(scroll)
	var grip := StyleBoxFlat.new()
	grip.bg_color = Color(Art.CYAN, 0.6)
	grip.content_margin_left = 5
	for state in ["grabber", "grabber_highlight", "grabber_pressed"]:
		scroll.get_v_scroll_bar().add_theme_stylebox_override(state, grip)
	scroll.get_v_scroll_bar().add_theme_stylebox_override("scroll", Art.padding(2.5, 0, 0))
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 3)
	scroll.add_child(_list)
	_note = _label(HINT, 16, Art.DIM, Art.FONT_BOLD)
	_note.custom_minimum_size = Vector2(WIDE, 40)
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	column.add_child(_note)
	var foot := _row(column)
	_save = _foot("SAVE", _on_save)
	foot.add_child(_save)
	foot.add_child(_foot("DEFAULTS", _on_defaults))
	foot.add_child(_foot("BACK", close))
	visible = false

func open() -> void:
	visible = true
	_waiting = ""
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	_names.clear()
	for action in KeyBinds.actions():
		var row := _row(_list)
		Art.ruled(row)
		_names[action] = _cell(KeyBinds.title(action), CELL, Art.PALE)
		row.add_child(_names[action])
		for pad in [false, true]:
			_draft[int(pad)][action] = KeyBinds.bound(action, pad)
			var button := _button("", CELL, 17, _wait_for.bind(action, pad))
			button.custom_minimum_size.y = 32.0
			_buttons[int(pad)][action] = button
			row.add_child(button)
	_show_draft()
	(_buttons[0].values()[0] as Button).grab_focus()

## Leaves without saving. Unsaved changes are dropped.
func close() -> void:
	_waiting = ""
	visible = false
	closed.emit()

## Takes the next input as the new bind, before anything else in the menu can react to it.
func _input(event: InputEvent) -> void:
	if not visible or _waiting.is_empty() or event is InputEventMouseMotion:
		return
	if not (event is InputEventKey or event is InputEventMouseButton or KeyBinds.is_pad(event)):
		return
	get_viewport().set_input_as_handled()
	var motion := event as InputEventJoypadMotion
	if (motion != null and absf(motion.axis_value) < PUSHED) or (motion == null and not event.is_pressed()) or event.is_echo():
		return
	var key := event as InputEventKey
	var cancelled: bool = key != null and key.physical_keycode == KEY_ESCAPE and (_waiting_pad or _waiting != "pause")
	if not cancelled and KeyBinds.is_pad(event) == _waiting_pad:
		var bind: InputEvent = KeyBinds.read(event)
		if bind == null:
			return
		_draft[int(_waiting_pad)][_waiting] = bind
	_waiting = ""
	_show_draft()

func _wait_for(action: String, pad: bool) -> void:
	_waiting = action
	_waiting_pad = pad
	_show_draft()

func _on_defaults() -> void:
	for pad in [false, true]:
		for action in _draft[int(pad)]:
			_draft[int(pad)][action] = KeyBinds.usual(action, pad)
	_show_draft()

func _on_save() -> void:
	if not _clash_text().is_empty():
		_show_draft()
		return
	for pad in [false, true]:
		for action in _draft[int(pad)]:
			KeyBinds.rebind(action, pad, _draft[int(pad)][action])
	var settings: Node = get_node_or_null("/root/GameSettings")
	if settings != null:
		settings.call("save")
	_show_draft()
	_say("BINDS SAVED.", Art.CYAN)

func _show_draft() -> void:
	var bad: Dictionary = {}
	for pad in [false, true]:
		var shared: Array = []
		for clash in KeyBinds.clashes(_draft[int(pad)]):
			shared.append_array(clash.actions)
		for action in _draft[int(pad)]:
			var button: Button = _buttons[int(pad)][action]
			button.text = KeyBinds.text(_draft[int(pad)][action])
			if _waiting == action and _waiting_pad == pad:
				button.text = "PRESS A BUTTON" if pad else "PRESS A KEY"
			for state in ["font_color", "font_hover_color", "font_focus_color"]:
				button.add_theme_color_override(state, CLASH if action in shared else (Art.CYAN if state == "font_color" else Art.PALE))
			if action in shared:
				bad[action] = true
	for action in _names:
		(_names[action] as Label).add_theme_color_override("font_color", CLASH if bad.has(action) else Art.PALE)
	var clash_text: String = _clash_text()
	if not _waiting.is_empty():
		_say("PRESS THE NEW %s FOR %s. ESC CANCELS." % ["BUTTON" if _waiting_pad else "KEY", KeyBinds.title(_waiting)] if _waiting != "pause" or _waiting_pad else "PRESS THE NEW KEY FOR PAUSE.", Art.GOLD)
	elif not clash_text.is_empty():
		_say(clash_text, CLASH)
	elif _changed():
		_say("NOT SAVED YET. PRESS SAVE TO KEEP THE CHANGES.", Art.GOLD)
	else:
		_say(HINT, Art.DIM)

func _clash_text() -> String:
	var lines: PackedStringArray = []
	for binds in _draft:
		for clash in KeyBinds.clashes(binds):
			var names: PackedStringArray = []
			for action in clash.actions:
				names.append(KeyBinds.title(action))
			lines.append("%s: %s" % [KeyBinds.text(clash.event), " AND ".join(names)])
	return "" if lines.is_empty() else "CAN'T SAVE. SAME BIND ON " + ";  ".join(lines) + "."

func _changed() -> bool:
	for pad in [false, true]:
		for action in _draft[int(pad)]:
			if KeyBinds.code(_draft[int(pad)][action]) != KeyBinds.code(KeyBinds.bound(action, pad)):
				return true
	return false

func _say(text: String, color: Color) -> void:
	_note.text = text
	_note.add_theme_color_override("font_color", color)

func _row(parent: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 9)
	parent.add_child(row)
	return row

func _cell(text: String, width: float, color: Color, centred: bool = false) -> Label:
	var cell := _label(text, 16, color, Art.FONT_BOLD)
	cell.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cell.custom_minimum_size.x = width
	if centred:
		cell.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return cell

func _label(text: String, size_of_text: int, color: Color, font: FontFile) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", size_of_text)
	label.add_theme_color_override("font_color", color)
	return label

func _button(text: String, width: float, size_of_text: int, callback: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(width, 36)
	Art.bare_button(button, Art.FONT_BOLD, size_of_text, Art.CYAN, Art.PALE, "under")
	button.mouse_entered.connect(button.grab_focus)
	button.pressed.connect(func() -> void: Sfx.play(self, Sfx.MENU, "MenuSfx"))
	button.pressed.connect(callback)
	return button

func _foot(text: String, callback: Callable) -> Button:
	var button := HudButton.new(text, "sides", 22)
	button.custom_minimum_size.x = CELL
	button.pressed.connect(func() -> void: Sfx.play(self, Sfx.MENU, "MenuSfx"))
	button.pressed.connect(callback)
	return button
