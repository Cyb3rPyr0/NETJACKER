extends Control
## What the merchant says: his face up close beside a dark box. The only panel in the HUD.

const Art := preload("res://scripts/render/hud/hud_art.gd")
const Sfx := preload("res://scripts/render/test_sfx.gd")
const HudKey := preload("res://scripts/render/hud/hud_key.gd")
const FACE: Texture2D = preload("res://assets/ui/hud/merchant_face.png")
const FACE_SIZE: float = 216.0
const BOX := Vector2(720.0, 124.0)
const FILL := Color(0.04, 0.03, 0.08, 0.94)
const EDGE := Color("ffd45a")
## Distance from the bottom of the screen, clear of the weapon panel.
const LIFT: float = 128.0
## The thumbs and their buttons need this much on each side of a touch screen.
const THUMBS: float = 436.0
const LETTERS_PER_SECOND: float = 48.0

var _box: Panel
var _face: TextureRect
var _text: Label
var _close: HBoxContainer
var _key: HudKey
var _letters: float = 0.0

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_box = Panel.new()
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	_box.draw.connect(func() -> void:
		var shape := Art.cut(Rect2(Vector2.ZERO, _box.size), 22.0)
		_box.draw_colored_polygon(shape, FILL)
		Art.ring(_box, shape, EDGE, 3.0)
		_box.draw_rect(Rect2(40, -3, 140, 6), EDGE)
		Art.slashes(_box, Vector2(_box.size.x - 70, -20), 12, 4, EDGE, 2.0))
	_box.resized.connect(_box.queue_redraw)
	add_child(_box)
	_face = Art.icon(FACE, FACE_SIZE)
	add_child(_face)
	_text = Art.label("", 23, Art.PALE, true)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_text)
	_close = HBoxContainer.new()
	_close.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_close.add_theme_constant_override("separation", 6)
	_key = HudKey.new(13)
	_close.add_child(_key)
	_close.add_child(Art.slant("CLOSE", 14, Art.DIM))
	add_child(_close)

func say(words: String) -> void:
	_text.text = words
	_text.visible_characters = 0
	_letters = 0.0
	_key.show_action("interact")
	visible = true
	Sfx.cue(self, "ui-open", -9.0, 1.0, 0.0)
	_lay_out()

func hush() -> void:
	if visible:
		Sfx.cue(self, "ui-close", -10.0, 1.0, 0.0)
	visible = false

## Shows the whole line if it is still being typed. Otherwise closes the box.
func advance() -> void:
	if _typing():
		_text.visible_characters = -1
		Sfx.cue(self, "ui-back", -10.0, 1.3, 0.0)
	else:
		hush()

func box_rect() -> Rect2:
	return Rect2(_box.global_position, _box.size)

func _typing() -> bool:
	return _text.visible_characters >= 0 and _text.visible_characters < _text.text.length()

func _process(delta: float) -> void:
	if not visible:
		return
	if _typing():
		_letters += delta * LETTERS_PER_SECOND
		_text.visible_characters = int(_letters)
		Sfx.cue(self, "talk", -8.0, 1.0, 0.2, 0.08)
	_lay_out()

func _lay_out() -> void:
	var view: Vector2 = get_viewport_rect().size
	var width: float = minf(BOX.x, view.x - THUMBS * 2.0) if HudKey.touch else BOX.x
	_box.size = Vector2(width, BOX.y)
	_box.position = Vector2((view.x - width) * 0.5, view.y - LIFT - BOX.y).round()
	# On a narrow phone the face shrinks with the box.
	var face: float = minf(FACE_SIZE, width * 0.32)
	_face.custom_minimum_size = Vector2.ONE * face
	_face.size = Vector2.ONE * face
	_face.position = _box.position + Vector2(6.0, BOX.y - 3.0 - face)
	_text.position = _box.position + Vector2(face + 22.0, 10.0)
	_text.size = Vector2(width - face - 40.0, BOX.y - 40.0)
	_close.reset_size()
	_close.position = _box.position + _box.size - _close.size - Vector2(22.0, 10.0)
