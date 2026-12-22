extends CanvasLayer
## Simple pause screen. Esc or the controller Start button opens and closes it.
## This node keeps running while the tree is paused.

@onready var _resume: Button = %ResumeButton


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_resume.pressed.connect(resume)


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("pause"):
		return
	if get_tree().paused:
		resume()
	else:
		pause()
	get_viewport().set_input_as_handled()


func pause() -> void:
	get_tree().paused = true
	visible = true
	_resume.grab_focus()


func resume() -> void:
	get_tree().paused = false
	visible = false
