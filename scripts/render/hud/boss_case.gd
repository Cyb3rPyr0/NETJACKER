extends CanvasLayer
## Boss-kill case opening. Random gear races past a centre mark and stops on the drop.

signal finished

const Art := preload("res://scripts/render/hud/hud_art.gd")
const ItemView := preload("res://scripts/render/hud/item_view.gd")
const Sfx := preload("res://scripts/render/test_sfx.gd")
const Graphics := preload("res://scripts/autoload/graphics.gd")
const STAGE := Vector2(1280, 720)
const CARD := Vector2(168, 196)
const GAP := 14.0
const STRIDE := CARD.x + GAP
const COUNT := 42
const LAND_AT := 34
const SPIN := 4.6
const HOLD := 0.85
const GUARD := 0.45
const HELD: Array[String] = ["shoot", "reload", "dodge", "interact", "ability", "shove"]

var touch := false
var prize: Dictionary = {}
var _root := Control.new()
var _stage := Control.new()
var _back := Control.new()
var _front := Control.new()
var _reel := Control.new()
var _cards: Array[Control] = []
var _views: Array[ItemView] = []
var _names: Array[Label] = []
var _kinds: Array[Label] = []
var _tag: Label
var _title: Label
var _hint: Label
var _time := 0.0
var _holding := -1.0
var _landed := false
var _pool: Array[Dictionary] = []
var _glow: GradientTexture2D
var _accent := Art.GOLD
var _tick_at := -1


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 29
	visible = false
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 1))
	ramp.set_color(1, Color(1, 1, 1, 0))
	_glow = GradientTexture2D.new()
	_glow.gradient = ramp
	_glow.fill = GradientTexture2D.FILL_RADIAL
	_glow.fill_from = Vector2(0.5, 0.5)
	_glow.fill_to = Vector2(1.0, 0.5)
	_glow.width = 128
	_glow.height = 128
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.draw.connect(_draw_shade)
	add_child(_root)
	_stage.size = STAGE
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_stage)
	_back.draw.connect(_draw_back)
	_stage.add_child(_back)
	_reel.position = Vector2(0, 214)
	_reel.size = Vector2(STAGE.x, CARD.y + 28)
	_reel.clip_contents = true
	_reel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(_reel)
	for i in 9:
		_make_card()
	_front.draw.connect(_draw_front)
	_stage.add_child(_front)
	_tag = _line(20, 78, Art.CYAN, true)
	_tag.add_theme_font_override("font", Art.FONT_SLANT)
	_title = _line(46, 128, Art.PALE, true)
	_title.add_theme_font_override("font", Art.FONT_SLANT)
	_hint = _line(15, 668, Art.DIM, true)


func _line(size: int, y: float, colour: Color, bold: bool) -> Label:
	var label := Art.label("", size, colour, bold)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.size = Vector2(STAGE.x, size * 1.4)
	label.position = Vector2(0, y)
	_stage.add_child(label)
	return label


func _make_card() -> void:
	var card := Control.new()
	card.size = CARD
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.draw.connect(_draw_card.bind(card))
	_reel.add_child(card)
	_cards.append(card)
	var view := ItemView.new(Vector2i(148, 118), true)
	view.size = Vector2(148, 118)
	view.position = Vector2(10, 28)
	card.add_child(view)
	_views.append(view)
	var kind := Art.label("", 12, Art.CYAN, true)
	kind.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	kind.size = Vector2(CARD.x, 18)
	kind.position = Vector2(0, 8)
	card.add_child(kind)
	_kinds.append(kind)
	var name := Art.label("", 13, Art.PALE, true)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name.size = Vector2(CARD.x - 12, 32)
	name.position = Vector2(6, 156)
	name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card.add_child(name)
	_names.append(name)


func is_open() -> bool:
	return visible


func open(item: Dictionary, pool: Array) -> void:
	prize = item
	_pool.clear()
	for entry in pool:
		if entry is Dictionary and entry.get("data") != null:
			_pool.append(entry)
	if _pool.is_empty():
		_pool.append(item)
	_accent = Art.GOLD if str(item.get("kind", "")) == "weapon" else Art.CYAN
	_fill_reel()
	_time = 0.0
	_holding = -1.0
	_landed = false
	_tick_at = -1
	_tag.text = "BOSS CACHE"
	_title.text = "DECRYPTING DROP"
	_hint.text = "TAP TO SKIP" if touch else "PRESS ANY BUTTON TO SKIP"
	visible = true
	get_tree().paused = true
	Sfx.cue(self, "ui-open", -5.0, 1.0, 0.0)
	Sfx.cue(self, "spin-up", -6.0, 0.85, 0.0)
	_place_cards()


func close() -> void:
	if not visible:
		return
	visible = false
	for view in _views:
		view.clear()
	for action in HELD:
		Input.action_release(action)
	finished.emit()


var _strip: Array[Dictionary] = []


func _fill_reel() -> void:
	# The strip is rebuilt each open so the marked card is always the real drop.
	_strip.clear()
	for i in COUNT:
		_strip.append(prize if i == LAND_AT else _pool[randi() % _pool.size()])


func _item_at(index: int) -> Dictionary:
	if index < 0 or index >= _strip.size():
		return _pool[absi(index) % _pool.size()]
	return _strip[index]


func _ease(t: float) -> float:
	var x := clampf(t / SPIN, 0.0, 1.0)
	# Fast start, long crawl into the mark.
	return 1.0 - pow(1.0 - x, 4.2)


func _scroll() -> float:
	return _ease(_time) * float(LAND_AT)


func _place_cards() -> void:
	var at := _scroll()
	var first := int(floor(at)) - 4
	for i in _cards.size():
		var slot := first + i
		var card := _cards[i]
		card.position = Vector2(STAGE.x * 0.5 - CARD.x * 0.5 + (float(slot) - at) * STRIDE, 10)
		var item := _item_at(slot)
		var data := item.get("data") as Resource
		if data != null and card.get_meta("path", "") != data.resource_path:
			card.set_meta("path", data.resource_path)
			_views[i].show_item(data)
			_views[i].turn.rotation = Vector3(0.12, 0.55, 0.08)
		var kind := str(item.get("kind", "chip"))
		_kinds[i].text = "WEAPON" if kind == "weapon" else ("BODY MOD" if _is_mod(item) else "CIRCUIT")
		_kinds[i].add_theme_color_override("font_color", Art.GOLD if kind == "weapon" else Art.CYAN)
		_names[i].text = str(item.get("display_name", "ITEM")).to_upper()
		var centre := absf(card.position.x + CARD.x * 0.5 - STAGE.x * 0.5)
		var lit := 1.0 - clampf(centre / (STRIDE * 1.6), 0.0, 1.0)
		card.modulate = Color(1, 1, 1, 0.35 + 0.65 * lit)
		card.scale = Vector2.ONE * (0.86 + 0.18 * lit)
		card.pivot_offset = CARD * 0.5
		card.queue_redraw()


func _is_mod(item: Dictionary) -> bool:
	var data := item.get("data") as Resource
	return data is ChipData and str(data.get("part_slot")) != ""


func _input(event: InputEvent) -> void:
	if not visible:
		return
	var pressed := false
	if event is InputEventKey:
		pressed = event.pressed and not event.echo
	elif event is InputEventMouseButton:
		var button := (event as InputEventMouseButton).button_index
		pressed = event.pressed and button in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE]
	elif event is InputEventJoypadButton or event is InputEventScreenTouch:
		pressed = event.pressed
	if event is InputEventKey or event is InputEventJoypadButton:
		get_viewport().set_input_as_handled()
	if pressed and _time >= GUARD and not _landed:
		_time = SPIN
		_land()


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	_place_cards()
	var step := int(floor(_scroll()))
	if step != _tick_at and not _landed:
		_tick_at = step
		Sfx.cue(self, "tick", -10.0, 0.92 + float(step) * 0.01, 0.04, 0.03)
	if not _landed and _time >= SPIN:
		_land()
	if _landed:
		_holding += delta
		if _holding >= HOLD:
			close()
			return
	_animate()


func _land() -> void:
	if _landed:
		return
	_landed = true
	_holding = 0.0
	_time = SPIN
	_title.text = str(prize.get("display_name", "ITEM")).to_upper()
	_tag.text = "DROP LOCKED"
	_hint.text = ""
	Sfx.cue(self, "jackpot", -4.0, 1.0, 0.0)
	Sfx.cue(self, "spin-down", -6.0, 1.0, 0.0)
	_place_cards()


func _animate() -> void:
	var shake := 0.0
	if Graphics.shake and not _landed:
		shake = (1.0 - _ease(_time)) * 5.0
	elif Graphics.shake and _landed:
		shake = maxf(0.0, 1.0 - _holding / 0.28) * 8.0
	_stage.position = (_root.size - STAGE) * 0.5 + Vector2(sin(_time * 70.0), cos(_time * 58.0)) * shake
	_title.modulate = Color.WHITE if not _landed else Art.PALE.lerp(Color(2.2, 2.2, 2.2), maxf(0.0, 1.0 - _holding / 0.25))
	_root.queue_redraw()
	_back.queue_redraw()
	_front.queue_redraw()


func _draw_shade() -> void:
	_root.draw_rect(Rect2(Vector2.ZERO, _root.size), Color(0.015, 0.012, 0.03, 0.82))


func _draw_back() -> void:
	var t := _time
	var open_up := clampf(t / 0.35, 0.0, 1.0)
	var mid := Vector2(640, 312)
	for i in 16:
		var a := i * TAU / 16.0 + t * (0.55 if not _landed else 0.18)
		var reach := (560.0 if i % 2 == 0 else 400.0) * open_up
		var w := 0.08 if i % 2 == 0 else 0.04
		_back.draw_polygon(PackedVector2Array([mid, mid + Vector2.from_angle(a - w) * reach, mid + Vector2.from_angle(a + w) * reach]),
			PackedColorArray([Color(_accent, 0.22), Color(_accent, 0.0), Color(_accent, 0.0)]))
	var r := 280.0 * open_up
	_back.draw_texture_rect(_glow, Rect2(mid - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(_accent, 0.28))
	# Case window.
	var box := Rect2(70, 198, 1140, 236)
	_back.draw_rect(box, Color(0.03, 0.025, 0.06, 0.92))
	_back.draw_rect(box, Color(_accent, 0.85), false, 3.0)
	Art.slab(_back, Rect2(70, 194, 1140, 8), Color(Art.PINK, 0.9))
	Art.slab(_back, Rect2(70, 430, 1140, 8), Color(Art.CYAN, 0.85))
	# Side fades so the reel runs off into the dark.
	for s in [0.0, 1.0]:
		var x := 70.0 if s < 0.5 else 980.0
		_back.draw_rect(Rect2(x, 200, 230, 232), Color(0.02, 0.015, 0.04, 0.55))


func _draw_card(card: Control) -> void:
	var path := str(card.get_meta("path", ""))
	var hot := prize.get("data") is Resource and path == (prize.get("data") as Resource).resource_path and _landed
	var edge := Art.GOLD if hot else Color(Art.CYAN, 0.55)
	card.draw_rect(Rect2(Vector2.ZERO, CARD), Color(0.05, 0.04, 0.09, 0.95))
	card.draw_rect(Rect2(Vector2.ZERO, CARD), edge, false, 2.0 if not hot else 3.5)
	card.draw_rect(Rect2(0, CARD.y - 8, CARD.x, 8), Color(Art.PINK if hot else Art.CYAN, 0.8))


func _draw_front() -> void:
	var mid := STAGE.x * 0.5
	# Centre lock.
	_front.draw_line(Vector2(mid, 188), Vector2(mid, 444), Color(Art.PINK, 0.95), 3.0)
	_front.draw_colored_polygon(PackedVector2Array([Vector2(mid - 12, 188), Vector2(mid + 12, 188), Vector2(mid, 206)]), Art.PINK)
	_front.draw_colored_polygon(PackedVector2Array([Vector2(mid - 12, 444), Vector2(mid + 12, 444), Vector2(mid, 426)]), Art.PINK)
	if _landed:
		var flash := maxf(0.0, 1.0 - _holding / 0.22)
		if flash > 0.0:
			_front.draw_rect(Rect2(-_stage.position, _root.size), Color(1, 1, 1, 0.28 * flash))
		var ring := 40.0 + _holding * 220.0
		_front.draw_arc(Vector2(640, 312), ring, 0, TAU, 48, Color(_accent, maxf(0.0, 0.8 - _holding)), 4.0, true)
