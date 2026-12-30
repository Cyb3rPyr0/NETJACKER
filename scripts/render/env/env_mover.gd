extends Node
## Keeps a part of a prop turning: "spin" about the upright, "roll" about the front axis.

var _part: Node3D
var _axis := Vector3.UP
var _rate := 0.8

static func attach(model: Node3D) -> void:
	for part in ["spin", "roll"]:
		var node := model.find_child(part, true, false) as Node3D
		if node == null:
			continue
		node.set_meta("keep", true)
		var mover: Node = load("res://scripts/render/env/env_mover.gd").new()
		mover._part = node
		mover._axis = Vector3.UP if part == "spin" else Vector3.BACK
		mover._rate = randf_range(0.6, 1.0)
		model.add_child(mover)

func _process(delta: float) -> void:
	_part.rotate_object_local(_axis, _rate * delta)
