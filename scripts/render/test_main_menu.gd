extends CanvasLayer
## 3D test title screen. START RUN opens the lounge. OPTIONS and HIGH SCORES are not built yet.

signal start_requested
signal quit_requested

const TerminalPanel := preload("res://scripts/ui/terminal_panel.gd")
const TerminalDrawScript := preload("res://scripts/ui/terminal_draw.gd")
const FONT: FontFile = preload("res://assets/fonts/menu.ttf")
const FONT_BOLD: FontFile = preload("res://assets/fonts/menu_bold.ttf")
const CYAN: Color = Color(0.15, 0.95, 0.9, 1)
const AMBER: Color = Color(1.0, 0.72, 0.22, 1)
const DIM: Color = Color(0.42, 0.62, 0.60, 1)

var _start: Button
var _note: Label

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 40
	visible = false
	var backdrop := ColorRect.new()
	backdrop.color = Color(0.02, 0.025, 0.03, 1)
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(backdrop)
	var wrap := CenterContainer.new()
	wrap.set_anchors_preset(Control.PRESET_FULL_RECT)
	wrap.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(wrap)
	var panel: PanelContainer = TerminalPanel.new()
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.custom_minimum_size = Vector2(380, 0)
	wrap.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(col)
	var caption := Label.new()
	caption.text = "NETJACKER // TERMINAL"
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.add_theme_font_override("font", FONT)
	caption.add_theme_font_size_override("font_size", 14)
	caption.add_theme_color_override("font_color", DIM)
	col.add_child(caption)
	var title := Label.new()
	title.text = "NETJACKER"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", FONT_BOLD)
	title.add_theme_font_size_override("font_size", 36)
	title.add_theme_color_override("font_color", CYAN)
	col.add_child(title)
	var sub := Label.new()
	sub.text = "FLOOR TEST"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_override("font", FONT)
	sub.add_theme_font_size_override("font_size", 14)
	sub.add_theme_color_override("font_color", AMBER)
	col.add_child(sub)
	_start = _button("START RUN", func() -> void: start_requested.emit())
	col.add_child(_start)
	col.add_child(_button("OPTIONS", _show_soon.bind("OPTIONS")))
	col.add_child(_button("HIGH SCORES", _show_soon.bind("HIGH SCORES")))
	col.add_child(_button("QUIT", func() -> void: quit_requested.emit()))
	_note = Label.new()
	_note.text = ""
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_note.add_theme_font_override("font", FONT)
	_note.add_theme_font_size_override("font_size", 14)
	_note.add_theme_color_override("font_color", DIM)
	col.add_child(_note)

func show_menu() -> void:
	visible = true
	_note.text = ""
	_start.grab_focus()

func hide_menu() -> void:
	visible = false

func _button(text: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(280, 42)
	TerminalDrawScript.apply_button(button, FONT, 18)
	button.pressed.connect(callback)
	return button

func _show_soon(which: String) -> void:
	_note.text = which + "  ·  NOT READY YET"
