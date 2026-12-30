extends Node
## Drives every crusher in a room together: they wait raised, wind up, slam down at once and lift again.

const Sfx := preload("res://scripts/render/test_sfx.gd")
const Fx := preload("res://scripts/render/foes/foe_fx.gd")
## How far the ram falls, in the model's own metres.
const STROKE := 0.79
const WIND := 0.45
const FALL := 0.11
const HOLD := 0.7
const LIFT := 1.1
const REST := Vector2(3.0, 6.0)
const HOT := Color(1.0, 0.55, 0.15)
const STEAM := Color(0.75, 0.75, 0.78)

var _rams: Array[Node3D] = []
## Seconds since the wind-up began. Below zero the rams wait.
var _t := -1.5
var _lifted := false

static func drive(root: Node3D) -> void:
	var rams: Array[Node3D] = []
	for model in root.get_children():
		var ram := model.get_node_or_null("ram") as Node3D
		if ram != null:
			ram.set_meta("keep", true)
			rams.append(ram)
	if rams.is_empty():
		return
	var driver: Node = load("res://scripts/render/env/env_crushers.gd").new()
	driver.name = "Crushers"
	driver._rams = rams
	driver._t = -randf_range(1.0, 2.5)
	root.add_child(driver)

func _process(delta: float) -> void:
	var before := _t
	_t += delta
	var hit := WIND + FALL
	var up := hit + HOLD
	var y := 0.0
	if _t < 0.0:
		return
	elif _t < WIND:
		var k := _t / WIND
		y = 0.04 * k + sin(_t * 90.0) * 0.008 * k
	elif _t < hit:
		var k := (_t - WIND) / FALL
		y = lerpf(0.04, -STROKE, k * k)
	elif _t < up:
		if before < hit:
			_slam()
		var s := _t - hit
		y = -STROKE + absf(sin(s * 22.0)) * 0.05 * maxf(1.0 - s / 0.25, 0.0)
	elif _t < up + LIFT:
		if not _lifted:
			_lifted = true
			_vent()
		y = lerpf(-STROKE, 0.0, smoothstep(0.0, 1.0, (_t - up) / LIFT))
	else:
		_t = -randf_range(REST.x, REST.y)
		_lifted = false
	for ram in _rams:
		ram.position.y = y

func _host() -> Node:
	return get_parent().get_parent()

## Quieter the further the player stands from the crushers.
func _near() -> float:
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player == null:
		return 1.0
	var mid := _rams[_rams.size() / 2].global_position
	return clampf(1.0 - (player.global_position.distance_to(mid) - 6.0) / 24.0, 0.0, 1.0)

func _slam() -> void:
	var host := _host()
	var near := _near()
	Sfx.cue(host, "crusher-clang", lerpf(-20.0, -9.0, near), 1.0, 0.04)
	var cam := get_viewport().get_camera_3d()
	if near > 0.6 and cam != null and cam.has_method("jolt") and float(cam.get("_jolt")) <= 0.0:
		cam.call("jolt", 0.04)
	for ram in _rams:
		var at := (ram.get_parent() as Node3D).global_position + Vector3.UP * 1.0
		Fx.flash(host, at + Vector3(0, 0.1, 0.4), HOT, 2.4, 0.22)
		for side in [-1.0, 1.0]:
			Fx.spray(host, at + Vector3(0, 0, side * 0.3), HOT, 6, 7.0, Vector3(0, 0, side), 0.5)

func _vent() -> void:
	var host := _host()
	Sfx.cue(host, "crusher-lift", lerpf(-24.0, -14.0, _near()))
	for ram in _rams:
		var top := (ram.get_parent() as Node3D).global_position + Vector3(0.8, 3.4, 0)
		Fx.puff(host, top, Vector3(0, 1.6, 0), STEAM, 0.7, 0.9, 0.45)
