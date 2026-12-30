extends TextureRect
## The robot drawn large on the UI. Drag to turn it.

const Graphics := preload("res://scripts/autoload/graphics.gd")
const Art := preload("res://scripts/render/hud/hud_art.gd")
const Body := preload("res://scripts/render/test_player_body.gd")
const Parts := preload("res://scripts/render/robot/robot_parts.gd")
const Toon := preload("res://scripts/render/test_toon.gd")

var _view := SubViewport.new()
var _stand := Node3D.new()
var _body: Node3D
var _turn := 0.45
var _held := 0.0
var _time := 0.0
var _worn := "-"

func _init(pixels := Vector2i(480, 640)) -> void:
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mouse_filter = Control.MOUSE_FILTER_STOP
	_view.size = pixels
	_view.own_world_3d = true
	_view.transparent_bg = true
	Graphics.follow(_view, Graphics.VIEW_GROUP)
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_view)
	_view.add_child(_stand)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 2.45
	camera.position = Vector3(0, 1.1, 8)
	_view.add_child(camera)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.7, -0.5, 0)
	_view.add_child(sun)
	texture = _view.get_texture()
	var base := Control.new()
	base.show_behind_parent = true
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	base.draw.connect(func() -> void:
		var r := base.size.x * 0.36
		base.draw_set_transform(Vector2(base.size.x * 0.5, base.size.y * 0.95), 0.0, Vector2(1, 0.2))
		base.draw_circle(Vector2.ZERO, r, Color(Art.CYAN, 0.16))
		base.draw_arc(Vector2.ZERO, r, 0, TAU, 64, Color(Art.CYAN, 0.8), 6.0))
	add_child(base)

## `worn` is slot -> part id.
func dress(worn: Dictionary) -> void:
	if _body == null:
		_body = Body.new()
		_stand.add_child(_body)
		_body.set_tint(Color(1.15, 1.15, 1.2))
		_body.face(Vector2(0, 1))
		_body.set("_yaw", _body.get("_target_yaw"))
		_body.equip("pistol")
		# Nothing in the way of the body.
		(_body.get("_hold").model() as Node3D).visible = false
	if str(worn) != _worn:
		_worn = str(worn)
		for slot in Parts.SLOTS:
			_body.fit_part(slot, str(worn.get(slot, "")))
		Toon.unlit(_body)
		for i in 6:
			_body.animate(0.05, Vector2.ZERO, false)
	_body.repaint()
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS

func stop() -> void:
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED

func repaint() -> void:
	if _body != null:
		_body.repaint()

func _process(delta: float) -> void:
	if _body == null or _view.render_target_update_mode == SubViewport.UPDATE_DISABLED:
		return
	_held -= delta
	if _held <= 0.0:
		_time += delta
		_turn = lerp_angle(_turn, 0.35 + sin(_time * 0.5) * 0.6, 1.0 - exp(-2.0 * delta))
	_stand.rotation.y = _turn
	_body.animate(delta, Vector2.ZERO, false)

func _gui_input(event: InputEvent) -> void:
	var drag := event as InputEventMouseMotion
	if drag != null and drag.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_turn += drag.relative.x * 0.012
		_held = 4.0
		accept_event()
