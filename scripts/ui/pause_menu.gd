extends CanvasLayer
## Pause screen. Esc or the controller Start button opens and closes it.
## Back to Lounge and Main Menu are clickable buttons, not keybinds.
## This node keeps running while the tree is paused.

signal lounge_requested
signal main_menu_requested

const MenuStyleScript = preload("res://scripts/ui/menu_style.gd")

var _allow_pause: bool = true
var _in_lounge: bool = false

@onready var _title: Label = %Title
@onready var _resume: Button = %ResumeButton
@onready var _lounge_button: Button = %LoungeButton
@onready var _menu_button: Button = %MainMenuButton
@onready var _hint: Label = %Hint


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	MenuStyleScript.apply_label(_title, 42, Color(0.94, 0.94, 0.96, 1.0), true)
	MenuStyleScript.apply_label(_hint, 16, MenuStyleScript.TEXT_DIM)
	MenuStyleScript.apply_button(_resume, 22)
	MenuStyleScript.apply_button(_lounge_button, 22)
	MenuStyleScript.apply_button(_menu_button, 22)
	_resume.pressed.connect(resume)
	_lounge_button.pressed.connect(_on_lounge_pressed)
	_menu_button.pressed.connect(_on_menu_pressed)


func set_allow_pause(allowed: bool) -> void:
	_allow_pause = allowed
	if not allowed and visible:
		resume()


func set_in_lounge(in_lounge: bool) -> void:
	_in_lounge = in_lounge
	if _lounge_button != null:
		_lounge_button.visible = not in_lounge


func _unhandled_input(event: InputEvent) -> void:
	if not _allow_pause or not event.is_action_pressed("pause"):
		return
	if get_tree().paused:
		resume()
	else:
		pause()
	get_viewport().set_input_as_handled()


func pause() -> void:
	if not _allow_pause:
		return
	get_tree().paused = true
	visible = true
	_lounge_button.visible = not _in_lounge
	_resume.grab_focus()


func resume() -> void:
	get_tree().paused = false
	visible = false


func _on_lounge_pressed() -> void:
	resume()
	lounge_requested.emit()


func _on_menu_pressed() -> void:
	resume()
	main_menu_requested.emit()
