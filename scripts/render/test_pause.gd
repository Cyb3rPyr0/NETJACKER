extends CanvasLayer
## Terminal pause screen. Esc opens and closes it.

signal lounge_requested

const FONT: FontFile = preload("res://assets/fonts/menu.ttf")
const FONT_BOLD: FontFile = preload("res://assets/fonts/menu_bold.ttf")
const CYAN: Color = Color(0.15, 0.95, 0.9, 1)
const PANEL: Color = Color(0.02, 0.04, 0.05, 0.94)

var allow_pause: bool = true
var in_lounge: bool = false

var _lounge_button: Button

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 20
	visible = false
	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.02, 0.03, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -160
	panel.offset_right = 160
	panel.offset_top = -120
	panel.offset_bottom = 120
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL
	style.border_color = CYAN
	style.set_border_width_all(2)
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 14
	style.content_margin_bottom = 14
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	panel.add_child(col)
	var title := Label.new()
	title.text = "NETJACKER // PAUSE"
	title.add_theme_font_override("font", FONT_BOLD)
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", CYAN)
	col.add_child(title)
	col.add_child(_button("RESUME", resume))
	_lounge_button = _button("BACK TO LOUNGE", _lounge)
	col.add_child(_lounge_button)

func _button(text: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.add_theme_font_override("font", FONT)
	button.add_theme_font_size_override("font_size", 16)
	button.add_theme_color_override("font_color", CYAN)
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

func pause() -> void:
	if not allow_pause:
		return
	get_tree().paused = true
	visible = true
	_lounge_button.visible = not in_lounge

func resume() -> void:
	get_tree().paused = false
	visible = false

func _lounge() -> void:
	resume()
	lounge_requested.emit()
