extends Node3D
## Gentle idle motion for a pickup. Hearts beat, scrap sways and rocks. All of them float a little.

const BOB := 0.05
const SWAY := 0.28
const ROCK := 0.1
const BEAT_EVERY := 1.3
const BEAT := 0.09

var beats := false
## What beats, when it is only a part of the pickup.
var core: Node3D
var bobs := true
var _time := 0.0

func _ready() -> void:
	_time = randf() * 10.0

func _process(delta: float) -> void:
	_time += delta
	if bobs:
		position.y = sin(_time * 2.4) * BOB
	rotation.y = sin(_time * 1.5) * SWAY
	if beats:
		# Two quick thumps, then a rest.
		var t := fmod(_time, BEAT_EVERY)
		var thump := maxf(exp(-pow((t - 0.15) / 0.07, 2.0)), 0.6 * exp(-pow((t - 0.42) / 0.08, 2.0)))
		(core if core != null else self).scale = Vector3.ONE * (1.0 + BEAT * thump)
	else:
		rotation.z = sin(_time * 2.0) * ROCK
