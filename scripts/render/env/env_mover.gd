extends Node
## Keeps a part of a prop turning: "spin" about the upright, "roll" about the front axis.

## The green zero sits at the top when the wheel is at rest. Half a pocket either side counts.
const GREEN_HALF := 180.0 / 37.0
## Fast spin, in radians a second. Other props stay slow.
const WHEEL_RATE := 14.0
const BRAKE := 7.0

var _part: Node3D
var _axis := Vector3.UP
var _rate := 0.8
var _wheel := false
var _braking := false
var _stopped := false
var _paid := false

static func attach(model: Node3D) -> void:
	for part in ["spin", "roll"]:
		var node := model.find_child(part, true, false) as Node3D
		if node == null:
			continue
		node.set_meta("keep", true)
		var mover: Node = load("res://scripts/render/env/env_mover.gd").new()
		mover._part = node
		mover._axis = Vector3.UP if part == "spin" else Vector3.BACK
		mover._wheel = part == "roll" and model.find_child("roll", true, false) != null and str(model.name).begins_with("casino-wheel")
		mover._rate = WHEEL_RATE if mover._wheel else randf_range(0.6, 1.0)
		mover.name = "WheelSpin" if mover._wheel else "Spin"
		model.add_child(mover)

## A shot starts the wheel slowing down. It pays once, if it stops on green.
func brake() -> void:
	if not _wheel or _braking or _stopped:
		return
	_braking = true

func _process(delta: float) -> void:
	if _stopped:
		return
	if _braking:
		_rate = maxf(_rate - BRAKE * delta, 0.0)
		if _rate <= 0.0:
			_stopped = true
			_settle()
			return
	_part.rotate_object_local(_axis, _rate * delta)

func _settle() -> void:
	if _paid or not _on_green():
		return
	_paid = true
	var room := _room()
	if room == null or not room.has_method("_spawn_pickup"):
		return
	var key := _key()
	var saved: Dictionary = room.call("_room_state")
	var done: Array = saved.get("wheels", [])
	if done.has(key):
		return
	done.append(key)
	saved["wheels"] = done
	_payout(room, heart_or_scrap())


func heart_or_scrap() -> bool:
	return randf() < 0.5


## Crouch, jump, slam, then spit the prize out of the front of the stand.
func _payout(room: Node, heart: bool) -> void:
	var model := _part.get_parent() as Node3D
	var home := model.position
	var size := model.scale
	var Sfx := preload("res://scripts/render/test_sfx.gd")
	Sfx.cue(room, "jackpot", -3.0, 0.92, 0.01)
	_burst(room, model.global_position + Vector3(0.0, 1.3, 0.15), Color(1.0, 0.82, 0.35), 22, 7.0, 1.1)
	var hop := model.create_tween()
	hop.tween_property(model, "scale", Vector3(size.x * 1.08, size.y * 0.82, size.z * 1.08), 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	hop.parallel().tween_property(model, "position:y", home.y - 0.06, 0.1)
	hop.tween_property(model, "position:y", home.y + 1.25, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	hop.parallel().tween_property(model, "scale", size * 1.06, 0.2)
	hop.tween_interval(0.08)
	hop.tween_property(model, "position:y", home.y, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	hop.parallel().tween_property(model, "scale", Vector3(size.x * 1.12, size.y * 0.78, size.z * 1.12), 0.16)
	hop.tween_callback(func() -> void:
		Sfx.cue(room, "slam", -3.0, 0.85, 0.01)
		_slam_bits(room, model.global_position + Vector3(0.0, 0.05, 0.2))
		_spit(room, model, heart))
	hop.tween_property(model, "position:y", home.y + 0.28, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	hop.parallel().tween_property(model, "scale", size, 0.12)
	hop.tween_property(model, "position:y", home.y, 0.14).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


func _spit(room: Node, model: Node3D, heart: bool) -> void:
	var Sfx := preload("res://scripts/render/test_sfx.gd")
	Sfx.cue(room, "spill", -3.5, 0.95, 0.01)
	# Out of the front of the stand, clear of the wheel face.
	var mouth: Vector3 = model.global_position + model.global_transform.basis.z * 0.55 + Vector3(0.0, 0.62, 0.0)
	var land: Vector3 = mouth + model.global_transform.basis.z * 1.35
	var pickup: Node3D = room.call("_spawn_pickup", land, "health" if heart else "scrap", 1 if heart else 2)
	if pickup == null:
		return
	var rest: Vector3 = pickup.global_position
	var prize := pickup.scale
	pickup.global_position = mouth
	pickup.scale = prize
	_burst(room, mouth, Color(1.0, 0.45, 0.4) if heart else Color(1.0, 0.84, 0.35), 26, 8.0, 0.7)
	var fly := pickup.create_tween()
	fly.tween_property(pickup, "global_position", rest + Vector3(0.0, 1.7, 0.0), 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	fly.tween_property(pickup, "global_position", rest, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fly.tween_callback(func() -> void:
		Sfx.cue(room, "drop", -5.0, 0.8, 0.01)
		_burst(room, rest + Vector3(0.0, 0.25, 0.0), Color(1.0, 0.55, 0.45) if heart else Color(1.0, 0.88, 0.4), 12, 4.5, 0.8))
	fly.tween_property(pickup, "global_position", rest + Vector3(0.0, 0.22, 0.0), 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	fly.tween_property(pickup, "global_position", rest, 0.12).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


func _burst(room: Node, at: Vector3, tint: Color, count: int, speed: float, lift: float) -> void:
	var Bits := preload("res://scripts/render/foes/foe_bits.gd")
	var pool = Bits.pool(room)
	if pool == null:
		return
	for i in Bits.count(count):
		var dir := Vector3(randf_range(-1.0, 1.0), randf_range(0.15, 1.0) * lift, randf_range(-1.0, 1.0)).normalized()
		pool.emit(Bits.SPARK, at, dir * speed * randf_range(0.55, 1.15), randf_range(0.35, 0.7), randf_range(0.16, 0.28), tint, 12.0, 1.6)
		if i % 3 == 0:
			pool.emit(Bits.CHUNK, at, dir * speed * 0.45 + Vector3.UP * 2.0, randf_range(0.45, 0.75), randf_range(0.12, 0.2), tint, 16.0, 0.4)


func _slam_bits(room: Node, at: Vector3) -> void:
	var Fx := preload("res://scripts/render/foes/foe_fx.gd")
	Fx.dust(room, at, 1.6, 12, Color(0.72, 0.58, 0.32), 0.9)
	_burst(room, at + Vector3(0.0, 0.12, 0.0), Color(1.0, 0.78, 0.32), 18, 5.5, 0.45)

func _on_green() -> bool:
	# Pointer sits at the top. Positive spin carries a wedge toward negative angle.
	var spin := rad_to_deg(_part.rotation.z)
	var under := fposmod(spin + 180.0, 360.0) - 180.0
	return absf(under) <= GREEN_HALF

func _room() -> Node:
	var node: Node = _part
	while node != null:
		if node.has_method("_spawn_pickup"):
			return node
		node = node.get_parent()
	return null

func _key() -> String:
	var at: Vector3 = _part.global_position
	return "%d:%d" % [roundi(at.x * 10.0), roundi(at.z * 10.0)]
