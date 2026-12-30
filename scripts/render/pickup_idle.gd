extends Node3D
## Gentle idle motion for a pickup. Hearts beat, scrap sways and rocks, keys turn as if in a lock
## and data cubes step round inside a ring of loose bits. All of them float a little.

const BOB := 0.05
const SWAY := 0.28
const ROCK := 0.1
const BEAT_EVERY := 1.3
const BEAT := 0.09
const TURN_EVERY := 2.6
const STEP_EVERY := 2.2
const STEP_TIME := 0.55
const FLIP_EVERY := 3.0
const FLIP_TIME := 0.8

var beats := false
## What beats, when it is only a part of the pickup.
var core: Node3D
var bobs := true
## "key", "data" or "netcoin" for their own motion.
var style := ""
## The part that turns, and the loose part that moves on its own.
var spinner: Node3D
var loose: Node3D
var _time := 0.0
var _paint: ShaderMaterial
var _glow: Array[int] = []
var _shine := PackedFloat32Array()
var _lit := -1.0

func _ready() -> void:
	_time = randf_range(1.2, 2.0) if style != "" else randf() * 10.0
	if style == "netcoin":
		_time = FLIP_TIME + randf() * 0.3

## Lets the lit paints named in `keys` pulse.
func pulse(paint: ShaderMaterial, keys: Array) -> void:
	_paint = paint
	var all: Array = paint.get_meta("keys", [])
	for key: String in keys:
		if key in all:
			_glow.append(all.find(key))
	_shine = paint.get_shader_parameter("shine")

func _process(delta: float) -> void:
	_time += delta
	if bobs:
		position.y = sin(_time * 2.4) * BOB
	match style:
		"key":
			_turn_key()
			return
		"data":
			_step_data()
			return
		"netcoin":
			_flip_coin()
			return
	rotation.y = sin(_time * 1.5) * SWAY
	if beats:
		# Two quick thumps, then a rest.
		var t := fmod(_time, BEAT_EVERY)
		var thump := maxf(exp(-pow((t - 0.15) / 0.07, 2.0)), 0.6 * exp(-pow((t - 0.42) / 0.08, 2.0)))
		(core if core != null else self).scale = Vector3.ONE * (1.0 + BEAT * thump)
	else:
		rotation.z = sin(_time * 2.0) * ROCK

## Sways, then twists about its shaft and springs back.
func _turn_key() -> void:
	var t := fmod(_time, TURN_EVERY)
	var twist := smoothstep(0.0, 0.3, t) * (1.0 - smoothstep(0.75, 1.15, t))
	var settle := sin((t - 0.3) * 22.0) * exp(-(t - 0.3) * 9.0) * 0.12 if t > 0.3 else 0.0
	rotation.y = sin(_time * 1.5) * SWAY * 0.7
	rotation.z = sin(_time * 2.0) * ROCK * 0.6
	spinner.rotation.y = twist * 1.1 + settle
	loose.rotation.z = -_time * 2.5 - (floorf(_time / TURN_EVERY) + twist) * 2.0
	loose.scale = Vector3.ONE * (1.0 + twist * 0.15)
	_shine_at(0.85 + twist * 0.5)

## A quarter turn at a time, with a little overshoot and a flash as it lands.
func _step_data() -> void:
	var n := floorf(_time / STEP_EVERY)
	var t := fmod(_time, STEP_EVERY)
	var k := clampf(t / STEP_TIME, 0.0, 1.0)
	var e := 1.0 + 2.4 * pow(k - 1.0, 3.0) + 1.4 * pow(k - 1.0, 2.0)
	spinner.rotation.y = (fmod(n, 4.0) + e) * PI * 0.5
	spinner.position.y = sin(k * PI) * 0.025
	rotation.z = sin(_time * 1.7) * ROCK * 0.5
	loose.rotation.y = -_time * 1.1
	loose.position.y = sin(_time * 3.0) * 0.015
	var flash := exp(-maxf(t - STEP_TIME * 0.6, 0.0) * 4.0) if t > STEP_TIME * 0.6 else 0.0
	loose.scale = Vector3.ONE * (1.0 + flash * 0.12)
	_shine_at(0.9 + 0.15 * sin(_time * 4.0) + flash * 0.6)

## Sways among circling sparks, then hops and spins right round.
func _flip_coin() -> void:
	var t := fmod(_time, FLIP_EVERY)
	var k := clampf(t / FLIP_TIME, 0.0, 1.0)
	var e := 1.0 - pow(1.0 - k, 3.0)
	spinner.rotation.y = e * TAU + sin(_time * 1.8) * 0.35
	spinner.position.y = sin(k * PI) * 0.06
	rotation.z = sin(_time * 1.6) * ROCK * 0.6
	loose.rotation.z = -_time * 1.3
	var flash := exp(-maxf(t - FLIP_TIME * 0.6, 0.0) * 4.0) if t > FLIP_TIME * 0.6 else 0.0
	loose.scale = Vector3.ONE * (1.0 + flash * 0.1)
	_shine_at(0.9 + 0.12 * sin(_time * 3.0) + flash * 0.5)

func _shine_at(level: float) -> void:
	if _paint == null or absf(level - _lit) < 0.04:
		return
	_lit = level
	for i in _glow:
		_shine[i] = -level
	_paint.set_shader_parameter("shine", _shine)
