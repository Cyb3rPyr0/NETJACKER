extends Control
## Shop reroll choice. Two buttons, no E prompt.

const Art := preload("res://scripts/render/hud/hud_art.gd")
const HudKey := preload("res://scripts/render/hud/hud_key.gd")
const SIZE := Vector2(280.0, 108.0)
const LIFT: float = 24.0
const TOUCH_LIFT: float = 124.0

signal purchased
signal dismissed

var _buy: Button
var _dismiss: Button
var _price: int = 3

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_buy = _button(Art.GOLD)
	_buy.pressed.connect(func() -> void: purchased.emit())
	add_child(_buy)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 6)
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	_buy.add_child(row)
	row.add_child(Art.slant("PURCHASE REROLL", 20))
	row.add_child(Art.slant("3", 22, Art.GOLD))
	row.add_child(Art.icon(Art.SCRAP, 26.0))
	_dismiss = _button(Art.DIM)
	_dismiss.text = "DISMISS"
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

func _button(edge: Color) -> Button:
	var button := Button.new()
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_filter = Control.MOUSE_FILTER_STOP
	Art.bare_button(button, Art.FONT_SLANT, 18, Art.PALE, Art.PINK, "")
	var back := Control.new()
	back.show_behind_parent = true
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	button.add_child(back)
	button.draw.connect(back.queue_redraw)
	back.draw.connect(func() -> void:
		var shape := Art.leaning(Rect2(Vector2.ZERO, back.size).grow(-2), 14.0)
		var lit := button.is_hovered()
		back.draw_colored_polygon(shape, Color(Art.SHADE, 0.92))
		if lit:
			back.draw_colored_polygon(shape, Color(edge, 0.18))
		Art.ring(back, shape, Art.PALE if lit else edge, 2.5)
		Art.slab(back, Rect2(10, 10, 12, back.size.y - 20), edge, 0.0, 8.0))
	return button
