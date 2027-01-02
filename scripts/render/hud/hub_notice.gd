extends CanvasLayer
## A short notice for a workshop station that is not open yet. Any button dismisses it.

signal closed

const Art := preload("res://scripts/render/hud/hud_art.gd")
const Sfx := preload("res://scripts/render/test_sfx.gd")
const GUARD := 0.3
## The game stays paused a moment longer, so the dismissing press does not open the notice again.
const LEAVE := 0.12
const HELD: Array[String] = ["shoot", "reload", "dodge", "interact", "ability", "shove"]

var touch := false
var text: String:
	get: return _title.text
var _root := Control.new()
var _title: Label
var _hint: Label
var _time := 0.0
var _leaving := -1.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 30
	visible = false
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.draw.connect(_draw_back)
	add_child(_root)
	_title = Art.slant("", 48)
	_title.add_theme_constant_override("outline_size", 12)
	Art.shadow(_title, 4.0)
	_title.draw.connect(func() -> void:
		var half := Art.FONT_SLANT.get_string_size(_title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 48).x * 0.5
		var mid := _title.size.x * 0.5
		Art.slashes(_title, Vector2(mid - half - 76, 25), 20, 3, Art.PINK, 2.0)
		Art.slashes(_title, Vector2(mid + half + 28, 25), 20, 3, Art.CYAN, 2.0))
	_hint = Art.label("", 16, Art.DIM, true)
	for line: Label in [_title, _hint]:
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		line.set_anchors_preset(Control.PRESET_CENTER)
		_root.add_child(line)
	_place(_title, -16.0, 70.0)
	_place(_hint, 44.0, 30.0)

func _place(line: Label, y: float, h: float) -> void:
	line.offset_left = -600.0
	line.offset_right = 600.0
	line.offset_top = y - h * 0.5
	line.offset_bottom = y + h * 0.5

func is_open() -> bool:
	return visible

func open(station: String) -> void:
	_title.text = "%s coming soon" % station
	_title.queue_redraw()
	_hint.text = "TAP TO CLOSE" if touch else "PRESS ANY BUTTON TO CLOSE"
	_time = 0.0
	_leaving = -1.0
	_root.modulate.a = 0.0
	visible = true
	get_tree().paused = true
	Sfx.cue(self, "ui-open", -6.0, 1.0, 0.0)

func close() -> void:
	if not visible:
		return
	visible = false
	for action in HELD:
		Input.action_release(action)
	get_tree().paused = false
	closed.emit()

func _input(event: InputEvent) -> void:
	if not visible:
		return
	var pressed := false
	if event is InputEventKey:
		pressed = event.pressed and not event.echo
	elif event is InputEventMouseButton:
		pressed = event.pressed and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE]
	elif event is InputEventJoypadButton or event is InputEventScreenTouch:
		pressed = event.pressed
	if event is InputEventKey or event is InputEventJoypadButton:
		get_viewport().set_input_as_handled()
	if pressed and _time >= GUARD and _leaving < 0.0:
		Sfx.cue(self, "ui-close", -6.0, 1.0, 0.0)
		_leaving = 0.0

func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	_root.modulate.a = minf(_time / 0.15, 1.0)
	if _leaving >= 0.0:
		_leaving += delta
		_root.modulate.a = maxf(1.0 - _leaving / LEAVE, 0.0)
		if _leaving >= LEAVE:
			close()
	_hint.modulate.a = 0.75 + 0.25 * sin(_time * 4.0)

func _draw_back() -> void:
	var s := _root.size
	_root.draw_rect(Rect2(Vector2.ZERO, s), Color(Art.SHADE, 0.72))
	var mid := s * 0.5
	for side: float in [-1.0, 1.0]:
		Art.fade(_root, mid + Vector2(0, -62), Vector2(side * 460.0, 3.0), Art.PINK)
		Art.fade(_root, mid + Vector2(0, 70), Vector2(side * 460.0, 3.0), Art.CYAN)
