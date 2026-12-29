extends Control
## The shop reroll, on the bottom of the screen. A black terminal you press or tap.

const Art := preload("res://scripts/render/hud/hud_art.gd")
const HudKey := preload("res://scripts/render/hud/hud_key.gd")
const SIZE := Vector2(280.0, 72.0)
const FILL := Color(0.02, 0.02, 0.03, 0.94)
const EDGE := Color("ffd45a")
const DEAD := Color(0.36, 0.33, 0.26)
## Sits clear of the weapon readout.
const LIFT: float = 14.0
const TOUCH_LIFT: float = 108.0

signal used

var _box: Panel
var _title: Label
var _line: Label
var _key: HudKey
var _price: int = 3
var _spent: bool = false
var _clock: float = 0.0

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_box = Panel.new()
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var look := StyleBoxFlat.new()
	look.bg_color = FILL
	look.border_color = EDGE
	look.set_border_width_all(3)
	look.set_corner_radius_all(4)
	_box.add_theme_stylebox_override("panel", look)
	add_child(_box)
	_key = HudKey.new(13)
	add_child(_key)
	_title = Art.label("REROLL", 16, Art.GOLD, true)
	add_child(_title)
	_line = Art.label("", 15, Art.PALE, true)
	add_child(_line)

func show_shop(price: int, spent: bool) -> void:
	_price = price
	_spent = spent
	visible = true
	_paint()
	_lay_out()

func hide_shop() -> void:
	visible = false

func spent() -> bool:
	return _spent

func panel_rect() -> Rect2:
	return Rect2(global_position, size) if visible else Rect2(Vector2.INF, Vector2.ZERO)

func _gui_input(event: InputEvent) -> void:
	if not visible or _spent:
		return
	var tap := event as InputEventMouseButton
	var finger := event as InputEventScreenTouch
	if tap != null and tap.pressed and tap.button_index == MOUSE_BUTTON_LEFT:
		used.emit()
		accept_event()
	elif finger != null and finger.pressed:
		used.emit()
		accept_event()

func _process(delta: float) -> void:
	if not visible:
		return
	_clock += delta
	_paint()
	_lay_out()

func _paint() -> void:
	var lit: Color = DEAD if _spent else Art.GOLD
	_title.add_theme_color_override("font_color", lit)
	_line.add_theme_color_override("font_color", DEAD if _spent else Art.PALE)
	_box.modulate = Color(1, 1, 1, 0.7) if _spent else Color.WHITE
	if _spent:
		_line.text = "USED"
		_key.visible = false
	else:
		var blink: String = "_" if fmod(_clock, 1.0) < 0.5 else " "
		_line.text = "%d SCRAP%s" % [_price, blink]
		_key.visible = true
		_key.show_action("interact")

func _lay_out() -> void:
	var view: Vector2 = get_viewport_rect().size
	size = SIZE
	var lift: float = TOUCH_LIFT if HudKey.touch else LIFT
	position = Vector2((view.x - SIZE.x) * 0.5, view.y - lift - SIZE.y).round()
	_box.position = Vector2.ZERO
	_box.size = SIZE
	_key.position = Vector2(12.0, 26.0)
	_title.position = Vector2(48.0, 10.0)
	_title.size = Vector2(SIZE.x - 60.0, 26.0)
	_line.position = Vector2(48.0, 36.0)
	_line.size = Vector2(SIZE.x - 60.0, 26.0)
