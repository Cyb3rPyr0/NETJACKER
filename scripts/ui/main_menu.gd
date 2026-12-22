extends CanvasLayer
## Title screen. START RUN opens the lounge. OPTIONS and HIGH SCORES are not built yet.

signal start_requested
signal quit_requested

const MenuStyleScript = preload("res://scripts/ui/menu_style.gd")

@onready var _title: Label = %Title
@onready var _start: Button = %StartButton
@onready var _options: Button = %OptionsButton
@onready var _scores: Button = %ScoresButton
@onready var _quit: Button = %QuitButton
@onready var _note: Label = %Note


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	MenuStyleScript.apply_label(_title, 64, Color(1.0, 0.28, 0.62, 1.0), true)
	MenuStyleScript.apply_label(_note, 16, MenuStyleScript.TEXT_DIM)
	MenuStyleScript.apply_button(_start, 22)
	MenuStyleScript.apply_button(_options, 22)
	MenuStyleScript.apply_button(_scores, 22)
	MenuStyleScript.apply_button(_quit, 22)
	_start.pressed.connect(func() -> void: start_requested.emit())
	_options.pressed.connect(_show_soon.bind("OPTIONS"))
	_scores.pressed.connect(_show_soon.bind("HIGH SCORES"))
	_quit.pressed.connect(func() -> void: quit_requested.emit())
	_note.text = ""


func show_menu() -> void:
	visible = true
	_note.text = ""
	_start.grab_focus()


func hide_menu() -> void:
	visible = false


func _show_soon(which: String) -> void:
	_note.text = which + "  ·  NOT READY YET"
