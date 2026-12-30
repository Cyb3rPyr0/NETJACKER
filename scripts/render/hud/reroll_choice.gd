extends Control
## Shop reroll choice. Two buttons, no E prompt.

const Art := preload("res://scripts/render/hud/hud_art.gd")
const HudKey := preload("res://scripts/render/hud/hud_key.gd")
const SIZE := Vector2(280.0, 108.0)
const LIFT: float = 18.0
const TOUCH_LIFT: float = 112.0

signal purchased
signal dismissed

var _buy: Button
var _dismiss: Button
var _price: int = 3

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_buy = _button()
	_buy.pressed.connect(func() -> void: purchased.emit())
	add_child(_buy)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 6)
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	_buy.add_child(row)
	row.add_child(Art.label("Purchase Reroll", 16, Art.PALE, true))
	row.add_child(Art.label("3", 16, Art.GOLD, true))
	row.add_child(Art.icon(Art.SCRAP, 22.0))
	_dismiss = _button()
	_dismiss.text = "Dismiss"
	_dismiss.pressed.connect(func() -> void: dismissed.emit())
	add_child(_dismiss)

func show_choice(price: int) -> void:
	_price = price
	if not visible:
		preload("res://scripts/render/test_sfx.gd").cue(self, "prompt", -6.0, 1.0, 0.0)
	visible = true
	_lay_out()

func hide_choice() -> void:
	visible = false

func buy_rect() -> Rect2:
	return _buy.get_global_rect() if visible else Rect2()

func dismiss_rect() -> Rect2:
	return _dismiss.get_global_rect() if visible else Rect2()

func press_at(at: Vector2) -> bool:
	if not visible:
		return false
	if buy_rect().grow(8.0).has_point(at):
		purchased.emit()
		return true
	if dismiss_rect().grow(8.0).has_point(at):
		dismissed.emit()
		return true
	return false

func _process(_delta: float) -> void:
	if visible:
		_lay_out()

func _lay_out() -> void:
	var view: Vector2 = get_viewport_rect().size
	size = SIZE
	var lift: float = TOUCH_LIFT if HudKey.touch else LIFT
	position = Vector2((view.x - SIZE.x) * 0.5, view.y - lift - SIZE.y).round()
	_buy.position = Vector2.ZERO
	_buy.size = Vector2(SIZE.x, 52.0)
	_dismiss.position = Vector2(0.0, 56.0)
	_dismiss.size = Vector2(SIZE.x, 52.0)

func _button() -> Button:
	var button := Button.new()
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_filter = Control.MOUSE_FILTER_STOP
	var look := StyleBoxFlat.new()
	look.bg_color = Color(0.02, 0.02, 0.03, 0.94)
	look.border_color = Color("ffd45a")
	look.set_border_width_all(2)
	look.set_corner_radius_all(4)
	for state in ["normal", "hover", "pressed", "focus"]:
		button.add_theme_stylebox_override(state, look)
	button.add_theme_font_override("font", Art.FONT_BOLD)
	button.add_theme_font_size_override("font_size", 16)
	button.add_theme_color_override("font_color", Art.PALE)
	return button
