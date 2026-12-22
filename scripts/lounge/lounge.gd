class_name Lounge
extends Room
## Safe room between runs. Scrap and items are already gone when the player arrives.
## Walk to the pad and press E or A to start floor 1.

signal run_requested

const PAD_RANGE: float = 78.0

var _pad: Node2D
var _prompt: Label


func _ready() -> void:
	super._ready()
	add_to_group("lounge")
	_build_pad()
	_prompt = Label.new()
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.position = Vector2(276, 248)
	_prompt.size = Vector2(600, 28)
	_prompt.add_theme_color_override("font_color", Color(0.85, 1.0, 0.95, 1.0))
	_prompt.add_theme_color_override("font_outline_color", Color.BLACK)
	_prompt.add_theme_constant_override("outline_size", 5)
	_prompt.add_theme_font_size_override("font_size", 18)
	_prompt.text = "LOUNGE  ·  SCRAP AND ITEMS ARE GONE"
	add_child(_prompt)


func _physics_process(_delta: float) -> void:
	var player: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	if player == null or _pad == null:
		return
	var close: bool = player.global_position.distance_to(_pad.global_position) <= PAD_RANGE
	if close:
		_prompt.text = "E / A  START A RUN"
		if Input.is_action_just_pressed("interact"):
			run_requested.emit()
	else:
		_prompt.text = "LOUNGE  ·  SCRAP AND ITEMS ARE GONE"


func _build_pad() -> void:
	_pad = Node2D.new()
	_pad.name = "StartPad"
	_pad.position = Vector2(576, 352)
	add_child(_pad)
	var plate: Polygon2D = Polygon2D.new()
	plate.color = Color(0.08, 0.22, 0.26, 1.0)
	plate.polygon = PackedVector2Array([-46, -22, 46, -22, 46, 22, -46, 22])
	_pad.add_child(plate)
	var label: Label = Label.new()
	label.position = Vector2(-70, -48)
	label.size = Vector2(140, 22)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color", Color(0.3, 1.0, 0.9, 1.0))
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 4)
	label.add_theme_font_size_override("font_size", 16)
	label.text = "START"
	_pad.add_child(label)
