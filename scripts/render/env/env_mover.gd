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


## The wheel hops, then spits the prize onto the floor.
func _payout(room: Node, heart: bool) -> void:
	var model := _part.get_parent() as Node3D
	var home := model.position
	var Sfx := preload("res://scripts/render/test_sfx.gd")
	Sfx.cue(room, "jackpot", -4.0, 1.0, 0.02)
	var hop := model.create_tween()
	hop.tween_property(model, "position:y", home.y + 0.7, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	hop.tween_property(model, "position:y", home.y, 0.2).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	hop.tween_callback(func() -> void:
		Sfx.cue(room, "slam", -6.0, 1.05, 0.02)
		_spit(room, heart))


func _spit(room: Node, heart: bool) -> void:
	var Sfx := preload("res://scripts/render/test_sfx.gd")
	Sfx.cue(room, "spill", -5.0, 1.1, 0.03)
	var mouth: Vector3 = (_part as Node3D).global_position + Vector3(0.0, -0.2, 0.45)
	var land: Vector3 = mouth + Vector3(0.0, 0.0, 1.4)
	var pickup: Node3D = room.call("_spawn_pickup", land, "health" if heart else "scrap", 1 if heart else 2)
	if pickup == null:
		return
	var rest: Vector3 = pickup.global_position
	pickup.global_position = mouth
	var fly := pickup.create_tween()
	fly.tween_property(pickup, "global_position", rest + Vector3(0.0, 1.15, 0.0), 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	fly.tween_property(pickup, "global_position", rest, 0.26).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	fly.tween_callback(func() -> void:
		Sfx.cue(room, "drop", -7.0, 0.9, 0.02))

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
