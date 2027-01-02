extends Node
## Combat hit-feel. Camera, particles and other shots keep going.

const Slash := preload("res://scripts/render/test_slash.gd")
const Graphics := preload("res://scripts/autoload/graphics.gd")
const FRAME := 1.0 / 60.0
## Two frames of unlit white on the body that was hit.
const FLASH := 2.0 * FRAME
## Matches test_camera.gd hurt pull duration (slide + zoom ease).
const IMPACT := 0.20
## Drawn under the gameplay HUD and touch controls.
const OVERLAY_LAYER := 8

static var quiet := false

const SHADER_LANDSCAPE := preload("res://scripts/render/hit_feel.gdshader")
const SHADER_PORTRAIT := preload("res://scripts/render/hit_feel_vertical.gdshader")

var _held: Array[Dictionary] = []
var _overlay: ColorRect
var _impact := 0.0
var _kill := 0
var _boss_mark: Node3D
var _boss_aim := Vector2.RIGHT
## Two drawn frames of white, counted on the engine clock so hit-stop cannot stretch it.
const FLASH_FRAMES := 2

static func of(host: Node) -> Node:
	if host == null or not host.is_inside_tree():
		return null
	var tree := host.get_tree()
	var node := tree.get_first_node_in_group("hit_feel")
	if node != null:
		return node
	var room := host
	while room.get_parent() != null and room.get_parent() != tree.root:
		room = room.get_parent()
	var made = load("res://scripts/render/hit_feel.gd").new()
	made.name = "HitFeel"
	room.add_child(made)
	return made

func _ready() -> void:
	add_to_group("hit_feel")
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_overlay()

func _process(delta: float) -> void:
	var keep: Array[Dictionary] = []
	for item in _held:
		var node: Node = item.node
		item.left = int(item.left) - 1
		if is_instance_valid(node) and Engine.get_process_frames() > int(item.flash_until):
			_end_flash(node)
		if int(item.left) > 0 and is_instance_valid(node) and not node.is_queued_for_deletion():
			keep.append(item)
		elif is_instance_valid(node):
			node.process_mode = item.was
	_held = keep
	if _impact > 0.0:
		_impact = maxf(_impact - delta, 0.0)
	_paint()

## A landed hit: kick the camera along the hit.
static func struck(host: Node, target: Node, shooter: Node, dir: Vector3, damage: float, melee := false) -> void:
	if quiet or host == null:
		return
	var feel = of(host)
	if feel == null:
		return
	feel._struck(target, shooter, dir, damage, melee)

## Player took a hit: white flash is already on the body. Punch the view and show the edge HUD.
static func player_hurt(player: Node, dir: Vector2, amount: int, shooter: Node = null) -> void:
	if player == null:
		return
	var feel = of(player)
	if feel == null:
		return
	feel._player_hurt(player, dir, amount, shooter)

static func boss_kill(host: Node, at: Vector3, dir: Vector3, enemy: Node3D = null) -> void:
	if enemy != null and not enemy.is_in_group("boss"):
		return
	var feel = of(host)
	if feel == null:
		return
	feel._boss_kill(at, dir)

func _struck(_target: Node, _shooter: Node, dir: Vector3, damage: float, _melee: bool) -> void:
	_kick(dir, 0.16 + minf(damage, 4.0) * 0.04)

func _player_hurt(player: Node, dir: Vector2, amount: int, shooter: Node) -> void:
	var frames := _frames(float(amount) * 1.5, false)
	# Pause the player without disabling physics, so hurt knockback can still slide.
	if player.has_method("hurt_pause"):
		player.call("hurt_pause", float(frames) / 60.0)
	else:
		_hold(player, frames)
	_hold(shooter, frames)
	var way := Vector3(dir.x, 0.0, dir.y)
	if way.length() < 0.05:
		way = Vector3.BACK
	_kick(way, 0.22 + float(amount) * 0.04)
	var cam := player.get_viewport().get_camera_3d()
	if cam != null and cam.has_method("hurt_zoom_pull"):
		cam.call("hurt_zoom_pull", 1.0 + float(amount) * 0.1)
	_impact = IMPACT
	_paint()

func _boss_kill(at: Vector3, dir: Vector3) -> void:
	# Two drawn frames so a 30 fps capture still keeps the short flash.
	_kill = 2
	var host := get_parent()
	var aim := Vector2(dir.x, dir.z)
	if aim.length() < 0.05:
		aim = Vector2.RIGHT
	var mark := Node3D.new()
	host.add_child(mark)
	mark.global_position = Vector3(at.x, 0.0, at.z)
	_boss_mark = mark
	_boss_aim = aim.normalized()
	get_tree().create_timer(0.55).timeout.connect(mark.queue_free)
	# Slash starts with the kill so it stays readable over the blast and the flash.
	var slash := Slash.spawn(mark, _boss_aim, 1.0, 3.2, Color(0, 0, 0, 0), deg_to_rad(78.0), 0.62)
	if slash != null and slash.has_method("draw_in_front"):
		slash.draw_in_front()
	_kick(dir if dir.length() > 0.05 else Vector3.BACK, 0.34)
	_paint()
	if not RenderingServer.frame_post_draw.is_connected(_end_kill_flash):
		RenderingServer.frame_post_draw.connect(_end_kill_flash, CONNECT_ONE_SHOT)

func _end_kill_flash() -> void:
	_kill = maxi(_kill - 1, 0)
	_paint()
	if _kill > 0:
		RenderingServer.frame_post_draw.connect(_end_kill_flash, CONNECT_ONE_SHOT)
		return
	_boss_mark = null

func _frames(damage: float, melee: bool) -> int:
	if melee or damage >= 2.4:
		return 4
	if damage >= 1.4:
		return 3
	return 2

func _hold(node: Node, frames: int) -> void:
	if node == null or not is_instance_valid(node) or frames <= 0:
		return
	if node.is_in_group("hit_feel") or node is Camera3D:
		return
	for item in _held:
		if item.node == node:
			item.left = maxi(int(item.left), frames)
			return
	_held.append({"node": node, "left": frames, "was": node.process_mode, "flash_until": Engine.get_process_frames() + FLASH_FRAMES - 1})
	node.process_mode = Node.PROCESS_MODE_DISABLED

func _end_flash(node: Node) -> void:
	if node.has_method("end_hit_flash"):
		node.call("end_hit_flash")
		return
	var rig: Variant = node.get("_rig")
	if rig is Node and (rig as Node).has_method("end_flash"):
		(rig as Node).call("end_flash")

func _kick(dir: Vector3, size: float) -> void:
	if not Graphics.shake:
		return
	var cam := get_viewport().get_camera_3d()
	if cam != null and cam.has_method("kick"):
		cam.call("kick", dir, size)

func _build_overlay() -> void:
	var layer := CanvasLayer.new()
	layer.layer = OVERLAY_LAYER
	layer.name = "HitFeelLayer"
	add_child(layer)
	_overlay = ColorRect.new()
	_overlay.name = "HitFeelOverlay"
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.color = Color(1, 1, 1, 0)
	var paint := ShaderMaterial.new()
	paint.shader = _shader_for_viewport()
	_overlay.material = paint
	layer.add_child(_overlay)

func _shader_for_viewport() -> Shader:
	var size := get_viewport().get_visible_rect().size
	if size.y > size.x:
		return SHADER_PORTRAIT
	return SHADER_LANDSCAPE

func _paint() -> void:
	if _overlay == null:
		return
	var mat := _overlay.material as ShaderMaterial
	var want := _shader_for_viewport()
	if mat.shader != want:
		mat.shader = want
	var strength := clampf(_impact / IMPACT, 0.0, 1.0)
	var progress := 1.0 - strength
	var slide := 1.0 - absf(2.0 * progress - 1.0)
	mat.set_shader_parameter("impact", strength)
	mat.set_shader_parameter("slide", slide)
	mat.set_shader_parameter("kill", 1.0 if _kill > 0 else 0.0)
	_overlay.visible = _impact > 0.0 or _kill > 0

func _enter_tree() -> void:
	call_deferred("_sync_hud_layer")

func _sync_hud_layer() -> void:
	var hud := get_tree().get_first_node_in_group("game_hud")
	if hud is CanvasLayer and int(hud.layer) < OVERLAY_LAYER + 2:
		hud.layer = OVERLAY_LAYER + 2
