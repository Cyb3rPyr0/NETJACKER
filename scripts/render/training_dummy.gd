extends CharacterBody3D
## A target in the armoury. It takes hits like an enemy, folds down when beaten and stands back up.
## It never fights back and never counts as a kill.

signal struck(amount: float, downed: bool)

const Props := preload("res://scripts/render/test_prop_models.gd")
const Fx := preload("res://scripts/render/foes/foe_fx.gd")
const Scale := preload("res://scripts/render/world_scale.gd")
const Art := preload("res://scripts/render/hud/hud_art.gd")
const HEALTH := 12.0
const DOWN_TIME := 1.6
const MEND_AFTER := 4.0
const HOT := Color(1.0, 0.6, 0.2)

class Rig extends Node3D:
	var tint := Color(0, 0, 0, 0)

var d: Dictionary = {}
var health := HEALTH
var max_health := HEALTH
var radius := 0.5
var touch := 0
var aim := Vector3.RIGHT
var drag := 1.0
var hidden := false
var shielded := false
var _base_tint := Color(0, 0, 0, 0)
var _rig := Rig.new()
var home := Vector3.ZERO
## Half the length of the rail it rides, along z. Zero stands still.
var rail := 0.0
var _along := 0.0
var _body: Node3D
var _meshes: Array[MeshInstance3D] = []
var _veil := StandardMaterial3D.new()
var _veiled := false
var _knock := Vector3.ZERO
var _lean := Vector2.ZERO
var _swing := Vector2.ZERO
var _flash := 0.0
var _down := 0.0
var _idle := 0.0
var _owed := 0.0
var _owed_for := 0.0
var _bar: Node3D
var _fill: MeshInstance3D

func _init() -> void:
	collision_layer = 1
	collision_mask = 9
	wall_min_slide_angle = 0.0
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	var shape := CollisionShape3D.new()
	var c := CylinderShape3D.new()
	c.radius = radius
	c.height = 1.4
	shape.shape = c
	shape.position.y = 0.7
	add_child(shape)
	set_meta("reach", 0.0)

func _ready() -> void:
	add_to_group("enemy")
	home = global_position
	add_child(_rig)
	var model := Props.later("armoury-dummy")
	model.scale = Vector3.ONE * 0.85
	_rig.add_child(model)
	_rig.rotation.y = Fx.yaw(aim)
	_body = model.find_child("body", true, false) as Node3D
	for m in model.find_children("*", "MeshInstance3D", true, false):
		_meshes.append(m)
	_veil.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_veil.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_bar = Node3D.new()
	_bar.position.y = 2.4
	_bar.rotation.x = -0.8
	_bar.visible = false
	add_child(_bar)
	Fx.bit(_bar, "box", Vector3(1.1, 0.16, 0.02), Color(0.05, 0.05, 0.07))
	_fill = Fx.bit(_bar, "box", Vector3(1.0, 0.09, 0.02), HOT, Vector3(0, 0, 0.02))

func take_damage(amount: float, dir: Vector2 = Vector2.ZERO, knockback: float = 0.0) -> void:
	if health <= 0.0 or amount <= 0.0:
		return
	health -= amount
	_idle = 0.0
	_flash = 1.0
	var way := dir.normalized() if dir != Vector2.ZERO else Vector2.from_angle(randf() * TAU)
	_swing += way * clampf(2.0 + amount * 1.5, 2.0, 9.0)
	if knockback > 0.0 and rail <= 0.0:
		_knock = Vector3(way.x, 0, way.y) * Scale.metres(knockback) * 0.7
	Fx.sound(get_parent(), "foe-hit", false, -8.0, 0.06)
	_owed += amount
	var beaten := health <= 0.0
	struck.emit(amount, beaten)
	if beaten:
		_fall()
	else:
		_show_bar()

func give() -> float:
	return 1.0 if health > 0.0 and rail <= 0.0 else 0.0

func touch_reach() -> float:
	return radius + 0.55

func knock(dir: Vector2, push: float) -> void:
	if give() > 0.0:
		_knock = Vector3(dir.x, 0, dir.y).normalized() * Scale.metres(push)

func _show_bar() -> void:
	var k := clampf(health / max_health, 0.0, 1.0)
	_bar.visible = k > 0.0 and k < 1.0
	_fill.scale.x = maxf(k, 0.01)
	_fill.position.x = (k - 1.0) * 0.5

func _fall() -> void:
	health = 0.0
	_down = DOWN_TIME
	_knock = Vector3.ZERO
	collision_layer = 0
	collision_mask = 0
	remove_from_group("enemy")
	_show_bar()
	_number()
	var host := get_parent()
	var at := global_position + Vector3.UP * 1.1
	Fx.blast(host, at, HOT, 1.8, 0.3)
	Fx.spray(host, at, HOT, 12, 9.0)
	Fx.chunks(host, at, Color(0.8, 0.4, 0.15), 6, 6.0, 0.22)
	Fx.sound(host, "blast-small", false, -8.0, 0.1)
	_body.visible = false
	var player := get_tree().get_first_node_in_group("player")
	if player != null:
		player.call("note_kill")

func _rise() -> void:
	global_position = _post()
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player != null and Fx.flat(player.global_position - global_position).length() < 1.3 + Fx.bulk(player):
		_down = 0.3
		return
	health = max_health
	drag = 1.0
	_rig.tint = _base_tint
	_lean = Vector2.ZERO
	_swing = Vector2.ZERO
	collision_layer = 1
	collision_mask = 9
	add_to_group("enemy")
	_body.visible = true
	_body.scale = Vector3(1, 0.05, 1)
	create_tween().tween_property(_body, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Fx.shock(get_parent(), global_position, HOT, 1.2, 0.3)
	Fx.sound(get_parent(), "dummy-up", false, -10.0, 0.2)

func _post() -> Vector3:
	return home + Vector3(0, 0, sin(_along) * rail)

func _number() -> void:
	if _owed <= 0.0:
		return
	var l := Label3D.new()
	l.text = String.num(snappedf(_owed, 0.1), 1).trim_suffix(".0")
	l.font = Art.FONT_SLANT
	l.font_size = 64
	l.outline_size = 14
	l.pixel_size = 0.008 + minf(_owed, 8.0) * 0.0006
	l.modulate = Color(1.0, 0.85, 0.4) if _owed >= 3.0 else Color.WHITE
	l.outline_modulate = Art.INK
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.add_to_group(Fx.LEFTOVER)
	get_parent().add_child(l)
	l.global_position = global_position + Vector3(randf_range(-0.5, 0.5), 2.5, 0)
	var tw := l.create_tween()
	tw.tween_property(l, "position:y", 3.3, 0.7).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.3).set_delay(0.4)
	tw.parallel().tween_property(l, "outline_modulate:a", 0.0, 0.3).set_delay(0.4)
	tw.tween_callback(l.queue_free)
	_owed = 0.0
	_owed_for = 0.0

func _physics_process(delta: float) -> void:
	if _owed > 0.0:
		_owed_for += delta
		if _owed >= 1.0 or _owed_for > 0.25:
			_number()
	_paint(delta)
	if health <= 0.0:
		_down -= delta
		if _down <= 0.0:
			_rise()
		return
	_idle += delta
	if _idle > MEND_AFTER and health < max_health:
		health = max_health
		_show_bar()
	_knock = _knock.move_toward(Vector3.ZERO, 20.0 * delta)
	if rail > 0.0:
		_along += delta * 0.55 * drag
		global_position = _post()
	else:
		var back := Fx.flat(home - global_position)
		var walk := Vector3.ZERO
		if back.length() > 0.05 and _idle > 0.8:
			walk = back.limit_length(1.0) * 3.0 * drag
		velocity = walk + _knock
		if velocity != Vector3.ZERO:
			move_and_slide()
		global_position.y = 0.0
	_swing += (-_lean * 90.0 - _swing * 7.0) * delta
	_lean = (_lean + _swing * delta).limit_length(0.6)
	var local := _rig.global_basis.inverse() * Vector3(_lean.x, 0, _lean.y)
	_body.rotation = Vector3(local.z, 0, -local.x)

func _paint(delta: float) -> void:
	_flash = maxf(_flash - delta * 8.0, 0.0)
	var c: Color = _rig.tint
	if _flash > 0.0:
		c = Color(1, 1, 1, 0.7 * _flash)
	if c.a > 0.0:
		_veil.albedo_color = c
	if (c.a > 0.0) != _veiled:
		_veiled = c.a > 0.0
		for m in _meshes:
			m.material_overlay = _veil if _veiled else null
