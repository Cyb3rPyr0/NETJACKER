extends CanvasLayer
## The tutorial's instructions. The step in hand sits at the top right, clear of the HUD readouts.

signal skip_requested

const Art := preload("res://scripts/render/hud/hud_art.gd")
const Sfx := preload("res://scripts/render/test_sfx.gd")
const HudKey := preload("res://scripts/render/hud/hud_key.gd")
const WIDE := 470.0
const TOP := 22.0

## Steps in the whole tutorial, for the counter.
var total := 1
var _box := VBoxContainer.new()
var _head := HBoxContainer.new()
var _title := Art.slant("", 30, Art.GOLD)
var _text := Art.label("", 19, Art.PALE, true)
var _note := Art.slant("", 22, Art.PINK)
var _count := Art.label("", 16, Art.DIM, true)
var _key := HudKey.new(18)
var _bar := Control.new()
var _skip := Art.label("", 15, Art.DIM, true)
var _index := 0
var _tween: Tween

func _ready() -> void:
	layer = 25
	process_mode = Node.PROCESS_MODE_ALWAYS
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_theme_constant_override("separation", 6)
	_box.draw.connect(_draw_shade)
	root.add_child(_box)
	_head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_head.add_theme_constant_override("separation", 14)
	_box.add_child(_head)
	_head.add_child(_key)
	Art.shadow(_title, 2.0)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_head.add_child(_title)
	_count.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_head.add_child(_count)
	_bar.custom_minimum_size = Vector2(WIDE, 8)
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.draw.connect(_draw_bar)
	_box.add_child(_bar)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size.x = WIDE
	_box.add_child(_text)
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.custom_minimum_size.x = WIDE
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	Art.shadow(_note, 2.0, Art.INK)
	_box.add_child(_note)
	_skip.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_box.add_child(_skip)
	get_viewport().size_changed.connect(_place)
	_place()

## Shows step `index`, counted from 0. `action` is the input to press, or empty.
func show_step(index: int, title: String, text: String, action: String, touch: bool, note := "") -> void:
	_note.text = note
	_note.visible = note != ""
	_index = index
	_title.text = title
	_text.text = text
	_count.text = "%d / %d" % [index + 1, total]
	_key.visible = action != "" and not touch
	if _key.visible:
		_key.show_action(action)
	_skip.text = "TAP HERE TO LEAVE THE TUTORIAL" if touch else ""
	_skip.visible = touch
	_box.reset_size()
	_place()
	_bar.queue_redraw()
	_box.queue_redraw()
	if _tween != null:
		_tween.kill()
	_box.modulate.a = 0.0
	_box.position.y = TOP - 12.0
	_tween = create_tween().set_parallel()
	_tween.tween_property(_box, "modulate:a", 1.0, 0.25)
	_tween.tween_property(_box, "position:y", TOP, 0.25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	Sfx.cue(self, "prompt", -7.0, 1.0, 0.0)

## True when a screen point is on the skip line.
func skip_hit(at: Vector2) -> bool:
	return visible and _skip.get_global_rect().grow(14.0).has_point(at)

func _input(event: InputEvent) -> void:
	if not visible or get_tree().paused:
		return
	if event is InputEventScreenTouch and event.pressed and skip_hit(event.position):
		get_viewport().set_input_as_handled()
		skip_requested.emit()

func _process(_delta: float) -> void:
	# An item reveal takes the whole screen.
	_box.visible = not get_tree().paused

func _place() -> void:
	var view := get_viewport().get_visible_rect().size
	_box.size.x = WIDE
	_box.position = Vector2(view.x - WIDE - 32.0, TOP)

func _draw_shade() -> void:
	# A soft shadow so the words read over bright floor.
	var h := _box.size.y + 24.0
	Art.fade(_box, Vector2(WIDE + 40.0, -12.0), Vector2(-WIDE - 160.0, h), Color(Art.INK, 0.75))

func _draw_bar() -> void:
	var w := WIDE / maxf(total, 1)
	for i in total:
		var colour := Color(Art.DIM, 0.35)
		if i < _index:
			colour = Art.CYAN
		elif i == _index:
			colour = Art.GOLD
		Art.slab(_bar, Rect2(i * w, 0, w - 4.0, 7.0), colour, 1.5)
