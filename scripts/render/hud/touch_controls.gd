extends CanvasLayer
## On-screen controls for touch screens: a move stick, an aim stick that fires, and buttons for the rest.
## They press the same actions as the keyboard. A touch brings them up, any other input puts them away.

signal touch_changed(on: bool)
signal pause_pressed

const Art := preload("res://scripts/render/hud/hud_art.gd")
const MOVES: Array[String] = ["move_left", "move_right", "move_up", "move_down"]
const PRESSES: Array[String] = ["dodge", "ability", "reload", "interact", "shove"]
const STICK_REACH: float = 96.0
const KNOB: float = 40.0
## A stick counts as pushed past this share of its reach. The aim stick fires a little further out.
const DEAD: float = 0.18
const FIRE_FROM: float = 0.35
const BUTTON: float = 54.0
const SMALL_BUTTON: float = 36.0
## Fingers may land this far outside a button, a prompt or an item.
const SLACK: float = 16.0
const ITEM_REACH: float = 70.0
const FAINT: float = 0.6
## Mouse events this soon after a touch, in milliseconds, are echoes of the touch.
const ECHO: int = 800
## Menu buttons are at least this tall under a finger.
const MENU_BUTTON: float = 68.0

var touch: bool = false
## True while a cutscene has the controls.
var held: bool = false

var _player: Node3D
var _hud: CanvasLayer
var _weapon: Node
## Every finger on the screen: {part, from, at}. The part is empty for fingers that do not steer the game.
var _fingers: Dictionary = {}
## Actions the sticks hold down.
var _held: Dictionary = {}
var _aim: Vector2 = Vector2.RIGHT
## What the interact button would use right now, as {at, verb}.
var _offer: Dictionary = {}
var _touched_at: int = 0
var _dodge_share: float = 1.0
var _ability_share: float = 1.0
var _face: Control

func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 45

func setup(player: Node3D, hud: CanvasLayer) -> void:
	_player = player
	_hud = hud
	_weapon = player.get_node_or_null("Weapon")
	_player.connect("ability_changed", func(progress: float, ready: bool) -> void: _ability_share = 1.0 if ready else progress)
	_player.connect("dodge_charges_changed", func(charges: int) -> void: _dodge_share = 1.0 if charges > 0 else 0.0)
	_player.connect("dodge_refresh_changed", func(progress: float, charges: int, _most: int) -> void: _dodge_share = 1.0 if charges > 0 else progress)
	_face = Control.new()
	_face.set_anchors_preset(Control.PRESET_FULL_RECT)
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_face.draw.connect(_draw_face)
	_face.resized.connect(_face.queue_redraw)
	add_child(_face)
	_set_touch(OS.has_feature("web_android") or OS.has_feature("web_ios") or OS.has_feature("mobile"))

## Says what an interact tap would do, and where the thing is.
func offer(at: Vector3, verb: String) -> void:
	_offer = {"at": at, "verb": verb}

func clear_offer() -> void:
	_offer = {}

## Gives every button of a menu a size a finger can hit, or its own size back.
static func fit_menu(menu: Node, on: bool) -> void:
	for button: Control in menu.find_children("*", "Button", true, false) + menu.find_children("*", "HSlider", true, false):
		if not button.has_meta("height"):
			button.set_meta("height", button.custom_minimum_size.y)
		var height: float = button.get_meta("height")
		button.custom_minimum_size.y = maxf(height, MENU_BUTTON) if on else height

func _input(event: InputEvent) -> void:
	if _player == null:
		return
	if event is InputEventScreenTouch:
		var tap := event as InputEventScreenTouch
		_touched_at = Time.get_ticks_msec()
		_set_touch(true)
		if tap.pressed:
			_fingers[tap.index] = {"part": _part_at(tap.position) if _playing() else "", "from": tap.position, "at": tap.position}
			if str(_fingers[tap.index].part) == "choice":
				_hud.call("press_reroll", tap.position)
			else:
				_press(str(_fingers[tap.index].part))
		else:
			_lift(tap.index)
		_steer()
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if _fingers.has(drag.index):
			_fingers[drag.index].at = drag.position
			_steer()
	elif touch and _is_other_input(event):
		_set_touch(false)

func _process(_delta: float) -> void:
	if _player == null:
		return
	var playing: bool = _playing()
	# Menus need taps to act as clicks. In play a tap must not click, because a click fires.
	if _fingers.is_empty():
		Input.emulate_mouse_from_touch = not playing
	if not playing:
		_let_go()
	_face.visible = playing
	_face.queue_redraw()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_let_go()
		_fingers.clear()

func _playing() -> bool:
	return touch and not held and _player.visible and not get_tree().paused

## Touches in the menus also arrive as mouse events, so the mouse only counts while no finger is in use.
func _is_other_input(event: InputEvent) -> bool:
	if event is InputEventMouse:
		var motion := event as InputEventMouseMotion
		return _fingers.is_empty() and Time.get_ticks_msec() - _touched_at > ECHO and (motion == null or motion.relative.length() > 1.0)
	if event is InputEventJoypadMotion:
		return absf((event as InputEventJoypadMotion).axis_value) > 0.5
	return event is InputEventKey or event is InputEventJoypadButton

func _set_touch(on: bool) -> void:
	if on == touch:
		return
	touch = on
	if not on:
		_let_go()
		_fingers.clear()
	# A phone is wider than 16:9. The view fills it, so the thumbs rest on the picture.
	get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND if on else Window.CONTENT_SCALE_ASPECT_KEEP
	_aim = _player.get("aim_direction")
	_player.set("touch_aim", _aim if on else Vector2.ZERO)
	touch_changed.emit(on)

func _part_at(at: Vector2) -> String:
	var places: Dictionary = _places()
	for part in ["pause", "dodge", "ability", "reload", "interact", "shove"]:
		if part == "reload" and not _can_show_reload():
			continue
		if (part != "interact" or not _offer.is_empty()) and at.distance_to(places[part]) < _button_size(part) + SLACK:
			return part
	if not _offer.is_empty() and (_hud.call("prompt_rect") as Rect2).grow(SLACK).has_point(at):
		return "interact"
	if _hud.has_method("choice_hit") and bool(_hud.call("choice_hit", at)):
		return "choice"
	if not _offer.is_empty() and at.distance_to(_on_screen(_offer.at)) < ITEM_REACH:
		return "interact"
	var part: String = "move" if at.x < _face.size.x * 0.5 else "aim"
	return "" if _finger(part).size() > 0 else part

func _places() -> Dictionary:
	var size: Vector2 = _face.size
	# Portrait is narrow, so the sticks sit closer to the edges and the buttons stack above them.
	var tall := size.y > size.x
	var edge := 130.0 if tall else 190.0
	var low := size.y - (160.0 if tall else 180.0)
	var right := size.x - edge
	return {
		"move": Vector2(edge, low),
		"aim": Vector2(right, low),
		"dodge": Vector2(right - (150.0 if tall else 210.0), low + (70.0 if tall else 90.0)),
		"shove": Vector2(right - (90.0 if tall else 145.0), low + (8.0 if tall else 18.0)),
		"ability": Vector2(right - (40.0 if tall else 180.0), low - (120.0 if tall else 65.0)),
		"interact": Vector2(right - (40.0 if tall else 45.0), low - (250.0 if tall else 195.0)),
		"reload": Vector2(right + (0.0 if tall else 100.0), low - (380.0 if tall else 190.0)),
		"pause": Vector2(edge + 40.0, 52.0),
	}

## Blades have nothing to reload.
func _can_show_reload() -> bool:
	return _weapon != null and bool(_weapon.call("uses_ammo"))

func _button_size(part: String) -> float:
	return SMALL_BUTTON if part == "pause" else BUTTON

func _on_screen(at: Vector3) -> Vector2:
	var camera: Camera3D = get_viewport().get_camera_3d()
	return camera.unproject_position(at + Vector3.UP * 0.6) if camera != null else Vector2.INF

func _finger(part: String) -> Dictionary:
	for index in _fingers:
		if _fingers[index].part == part:
			return _fingers[index]
	return {}

## How far a stick is pushed, up to length 1. A stick starts wherever the thumb lands.
func _push(part: String) -> Vector2:
	var finger: Dictionary = _finger(part)
	if finger.is_empty():
		return Vector2.ZERO
	return ((finger.at - finger.from) / STICK_REACH).limit_length(1.0)

func _press(part: String) -> void:
	if part == "pause":
		pause_pressed.emit()
	elif part in PRESSES:
		Input.action_press(part)

func _lift(index: int) -> void:
	var part: String = str((_fingers.get(index, {}) as Dictionary).get("part", ""))
	_fingers.erase(index)
	if part in PRESSES and _finger(part).is_empty():
		Input.action_release(part)

func _steer() -> void:
	var move: Vector2 = _push("move")
	var aim: Vector2 = _push("aim")
	var ways: Array[float] = [-move.x, move.x, -move.y, move.y]
	for i in MOVES.size():
		_hold(MOVES[i], ways[i] if move.length() > DEAD else 0.0)
	_hold("shoot", 1.0 if aim.length() > FIRE_FROM else 0.0)
	# Without a thumb on the aim stick the player looks where they walk.
	if aim.length() > DEAD:
		_aim = aim.normalized()
	elif move.length() > DEAD:
		_aim = move.normalized()
	if touch:
		_player.set("touch_aim", _aim)

func _hold(action: String, strength: float) -> void:
	if strength > 0.0:
		_held[action] = true
		Input.action_press(action, strength)
	elif _held.erase(action):
		Input.action_release(action)

## Drops every stick and button. Fingers still on the screen do nothing until they are lifted.
func _let_go() -> void:
	var steering: bool = false
	for index in _fingers:
		var part: String = _fingers[index].part
		steering = steering or part != ""
		if part in PRESSES:
			Input.action_release(part)
		_fingers[index].part = ""
	if steering:
		_steer()

func _draw_face() -> void:
	var places: Dictionary = _places()
	_draw_stick("move", "MOVE", places.move)
	_draw_stick("aim", "AIM + FIRE", places.aim)
	_draw_button("dodge", "DODGE", places.dodge, _dodge_share)
	_draw_button("shove", "SHOVE", places.shove, 1.0)
	_draw_button("ability", "BURST", places.ability, _ability_share)
	_draw_burst_mark(places.ability)
	if _can_show_reload():
		var done: float = _weapon.call("reload_progress")
		if done < 0.0:
			done = 1.0 if bool(_weapon.call("can_reload")) else 0.0
		_draw_button("reload", "RELOAD", places.reload, done)
	if not _offer.is_empty():
		_draw_button("interact", _offer.verb, places.interact, 1.0, Art.GOLD)
	_ring(places.pause, SMALL_BUTTON, Art.CYAN, FAINT)
	for side in [-1.0, 1.0]:
		Art.slab(_face, Rect2(places.pause + Vector2(side * 8.0 - 7.0, -13.0), Vector2(14.0, 26.0)), Art.CYAN, 2.0, 6.0)

func _draw_stick(part: String, text: String, rest: Vector2) -> void:
	var finger: Dictionary = _finger(part)
	var held: bool = not finger.is_empty()
	var base: Vector2 = finger.from if held else rest
	var tone := Art.PINK if part == "aim" else Art.CYAN
	for i in 4:
		var a := i * TAU / 4.0 + 0.2
		_face.draw_arc(base, STICK_REACH, a, a + TAU / 4.0 - 0.4, 14, Color(Art.INK, 0.6 if held else 0.3), 9.0, true)
		_face.draw_arc(base, STICK_REACH, a, a + TAU / 4.0 - 0.4, 14, Color(tone, 0.8 if held else 0.45), 4.0, true)
	_ring(base + _push(part) * STICK_REACH, KNOB, tone, 1.0 if held else FAINT)
	if not held:
		_words(text, base + Vector2(0.0, STICK_REACH + 26.0), Art.DIM)

func _draw_burst_mark(at: Vector2) -> void:
	var form: String = str(_player.get("_burst_form")) if _player != null else ""
	var tone := Art.CYAN
	var c := at + Vector2(0, -16)
	match form:
		"laser":
			tone = Color(1.0, 0.35, 0.3)
			_face.draw_line(c + Vector2(-10, 7), c + Vector2(10, -7), tone, 3.0)
		"ghost":
			tone = Color(0.45, 0.7, 1.0)
			_face.draw_arc(c, 8.0, 0.0, TAU, 16, tone, 2.5)
		"freeze":
			tone = Color(0.55, 0.85, 1.0)
			_face.draw_line(c + Vector2(0, -9), c + Vector2(0, 9), tone, 2.0)
			_face.draw_line(c + Vector2(-8, -4), c + Vector2(8, 4), tone, 2.0)
			_face.draw_line(c + Vector2(-8, 4), c + Vector2(8, -4), tone, 2.0)
		"pull":
			tone = Color(0.75, 0.5, 1.0)
			_face.draw_line(c + Vector2(-10, 0), c + Vector2(-3, 0), tone, 2.5)
			_face.draw_line(c + Vector2(10, 0), c + Vector2(3, 0), tone, 2.5)
			_face.draw_circle(c, 3.0, tone)
		"mine":
			tone = Color(1.0, 0.72, 0.28)
			_face.draw_arc(c, 8.0, 0.0, TAU, 16, tone, 2.5)
			_face.draw_circle(c, 2.5, tone)
		_:
			_face.draw_arc(c, 8.0, 0.0, TAU, 18, tone, 2.5)

func _draw_button(part: String, text: String, at: Vector2, share: float, color: Color = Art.CYAN) -> void:
	var held: bool = not _finger(part).is_empty()
	_ring(at, BUTTON, Art.DIM, 0.35)
	if share > 0.0:
		_ring(at, BUTTON, Art.PALE if held else color, 1.0 if held or share >= 1.0 else FAINT, share)
	_words(text, at + Vector2(0.0, 6.0), color if share >= 1.0 else Art.DIM)

func _ring(at: Vector2, radius: float, color: Color, alpha: float, share: float = 1.0) -> void:
	var from: float = -PI * 0.5
	_face.draw_arc(at, radius, from, from + TAU * share, 48, Color(Art.INK, alpha * 0.8), 9.0, true)
	_face.draw_arc(at, radius, from, from + TAU * share, 48, Color(color, alpha), 4.0, true)

func _words(text: String, at: Vector2, color: Color) -> void:
	var from: Vector2 = at - Vector2(120.0, 0.0)
	_face.draw_string_outline(Art.FONT_SLANT, from, text, HORIZONTAL_ALIGNMENT_CENTER, 240.0, 20, 7, Art.INK)
	_face.draw_string(Art.FONT_SLANT, from, text, HORIZONTAL_ALIGNMENT_CENTER, 240.0, 20, color)
