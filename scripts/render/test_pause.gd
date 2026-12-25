extends CanvasLayer
## Terminal pause screen. Esc opens and closes it.

signal lounge_requested
signal main_menu_requested

const TerminalPanel := preload("res://scripts/ui/terminal_panel.gd")
const TerminalDrawScript := preload("res://scripts/ui/terminal_draw.gd")
const Sfx := preload("res://scripts/render/test_sfx.gd")
const FONT: FontFile = preload("res://assets/fonts/menu.ttf")
const FONT_BOLD: FontFile = preload("res://assets/fonts/menu_bold.ttf")
const CYAN: Color = Color(0.15, 0.95, 0.9, 1)

var allow_pause: bool = true
var in_lounge: bool = false

var _lounge_button: Button
var _seed_label: Label
var run_seed: int = 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 20
	visible = false
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.025, 0.03, 0.78)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var wrap := CenterContainer.new()
	wrap.set_anchors_preset(Control.PRESET_FULL_RECT)
	wrap.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(wrap)
	var panel: PanelContainer = TerminalPanel.new()
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.custom_minimum_size = Vector2(320, 0)
	wrap.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	panel.add_child(col)
	var title := Label.new()
	title.text = "NETJACKER // PAUSE"
	title.add_theme_font_override("font", FONT_BOLD)
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", CYAN)
	col.add_child(title)
	_seed_label = Label.new()
	_seed_label.add_theme_font_override("font", FONT)
	_seed_label.add_theme_font_size_override("font_size", 14)
	_seed_label.add_theme_color_override("font_color", CYAN)
	_seed_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_seed_label)
	col.add_child(_button("RESUME", resume))
	_lounge_button = _button("BACK TO LOUNGE", _lounge)
	col.add_child(_lounge_button)
	col.add_child(_button("MAIN MENU", _menu))

func _button(text: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = text
	TerminalDrawScript.apply_button(button, FONT, 16)
	button.pressed.connect(func() -> void: Sfx.play(self, Sfx.MENU, "MenuSfx"))
	button.pressed.connect(callback)
	return button

func _unhandled_input(event: InputEvent) -> void:
	if not allow_pause or not event.is_action_pressed("pause"):
		return
	if get_tree().paused:
		resume()
	else:
		pause()
	get_viewport().set_input_as_handled()

func set_allow_pause(allowed: bool) -> void:
	allow_pause = allowed
	if not allowed and visible:
		resume()

func pause() -> void:
	if not allow_pause:
		return
	get_tree().paused = true
	visible = true
	_lounge_button.visible = not in_lounge
	if _seed_label != null:
		_seed_label.visible = not in_lounge and run_seed != 0
		_seed_label.text = "SEED %d" % run_seed

func resume() -> void:
	get_tree().paused = false
	visible = false

func _lounge() -> void:
	resume()
	lounge_requested.emit()

func _menu() -> void:
	resume()
	main_menu_requested.emit()
