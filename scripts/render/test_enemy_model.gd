extends Node3D
## The 3D body of an enemy, built for one floor.
## Models face +Z. Moving parts are named in the file and posed here.

const SHADER: Shader = preload("res://scripts/render/test_enemy.gdshader")
const Toon := preload("res://scripts/render/test_toon.gd")
const SPIDER: Shader = preload("res://scripts/render/test_spider.gdshader")
const Gait := preload("res://scripts/render/test_spider_gait.gd")

const MODELS: Dictionary = {
	"forge": {
		"spider": preload("res://assets/models/enemies/forge-spider.glb"),
		"drone": preload("res://assets/models/enemies/forge-drone.glb"),
		"laser": preload("res://assets/models/enemies/forge-laser.glb"),
	},
	"clinic": {
		"drone": preload("res://assets/models/enemies/clinic-drone.glb"),
	},
	"undercity": {
		"spider": preload("res://assets/models/enemies/forge-spider.glb"),
	},
	"station": {
		"drone": preload("res://assets/models/enemies/forge-drone.glb"),
	},
	# Kept for companions, which are not in the game yet. No floor uses this key.
	"companion": {
		"drone": preload("res://assets/models/companions/medic-drone.glb"),
	},
}
## Shell, frame, steel, black, paint, mark, trim, glow, core, hazard, second shell, dim glow.
const LOOKS: Dictionary = {
	"forge": {
		"tones": ["5c5c60", "2c2c30", "8a8a8e", "141416", "38383c", "c09a34", "9a7a3a", "f06a10", "ffb040", "c09a34", "444448", "a02c08"],
		"light": Color(1.0, 0.55, 0.16), "wear": 1.0,
		# The spider has no silver: its light shell and steel take the darker metal.
		"swaps": {"spider": {0: "444448", 2: "38383c"}},
	},
	# Clinical white metal. Its glow is the cyan of the Clinic's wall lamps.
	"clinic": {
		"tones": ["d6dcde", "343a42", "8a949c", "1a1d22", "b4bcc0", "a2abb1", "8a949c", "35d6ff", "a8eeff", "b4bcc0", "c2c9cc", "1a7c9c"],
		"light": Color(0.4, 0.82, 1.0), "wear": 0.3,
	},
	# Rusty scrap spider.
	"undercity": {
		"tones": ["6e4630", "2a2420", "5a3c2a", "141210", "7a4a2a", "8a6a3a", "5a7a68", "f0b030", "ffe090", "8a6a3a", "4a3a2e", "8a5a18"],
		"light": Color(1.0, 0.7, 0.25), "wear": 1.0,
	},
	# Survey drone in station colours.
	"station": {
		"tones": ["aaa69a", "303236", "80848a", "18191b", "c8682a", "b48e30", "9a6a3e", "ff4030", "ffb0a0", "b48e30", "66686a", "2a70a0"],
		"light": Color(1.0, 0.3, 0.25), "wear": 0.7,
	},
	"companion": {
		"tones": ["d4dada", "3a424e", "848e98", "1a1d24", "3e8a88", "c03a32", "aab4be", "f03028", "ff9a88", "c03a32", "b8c0c0", "901818"],
		"light": Color(1.0, 0.35, 0.3), "wear": 0.3,
	},
}
## While floors lack enemies of their own, every variant spawns on every floor.
## Turn this off to keep each variant on its own floor.
const ANYWHERE := false
const TURN_SPEED := 14.0
## Where the laser launcher's middle barrel is, and the gap between barrels.
const LASER_MUZZLE := Vector3(0.0, 1.12, 0.64)
const LASER_GAP := 0.3

var kind := ""
var light := Color.WHITE
var face := Vector2(0.0, 1.0)
## Metres per second the enemy moves.
var speed := 0.0
## Sideways drift in the body's own space, for banking.
var drift := Vector3.ZERO
var charge := 0.0
var leap := 0.0
## How far through a leap the spider is, or below zero on the ground.
var air := -1.0
## Height the body has been lifted off the floor.
var hover := 0.0
var tint := Color(0, 0, 0, 0)
var _gait: Gait
var _parts: Dictionary = {}
var _rest: Dictionary = {}
var _paints: Array[ShaderMaterial] = []
var _time := 0.0
var _stride := 0.0
var _walk := 0.0
var _kick := 0.0
var _flash := 0.0
var _flash_until := -1
var _crouch := 0.0
var _dead := -1.0
var _turned := false

## A body for this kind of enemy. Floors without one use the Forge body. `biome` asks for one floor's variant.
static func make(what: String, biome: String = "") -> Node3D:
	if biome == "":
		biome = EnvPanels.biome
		if ANYWHERE:
			var variants: Array = EnvBiome.IDS.filter(func(id: String) -> bool: return MODELS.get(id, {}).has(what))
			if not variants.is_empty():
				biome = variants.pick_random()
	if not MODELS.has(biome) or not MODELS[biome].has(what):
		biome = "forge"
	var body: Node3D = load("res://scripts/render/test_enemy_model.gd").new()
	body._build(what, biome)
	return body

func _build(what: String, biome: String) -> void:
	kind = what
	name = "Rig"
	var look: Dictionary = LOOKS[biome]
	light = look["light"]
	var tones := PackedColorArray()
	for tone in look["tones"]:
		tones.append(Color(tone))
	var swaps: Dictionary = look.get("swaps", {}).get(what, {})
	for slot in swaps:
		tones[slot] = Color(swaps[slot])
	for i in (5 if what == "spider" else 2):
		var paint := ShaderMaterial.new()
		paint.shader = SPIDER if what == "spider" else SHADER
		if i > 1:
			paint.set_shader_parameter("part", i - 1)
		paint.set_shader_parameter("palette", tones)
		paint.set_shader_parameter("wear", look["wear"])
		_paints.append(paint)
	var outline := ShaderMaterial.new()
	outline.shader = Toon.OUTLINE
	outline.set_shader_parameter("width", 0.014)
	_paints[0].next_pass = outline
	for i in range(2, _paints.size()):
		_paints[i].next_pass = outline
	var model: Node3D = (MODELS[biome][what] as PackedScene).instantiate()
	add_child(model)
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		mesh.layers = Toon.DRAW_LAYER
		var lit: bool = preload("res://scripts/render/mesh_join.gd").kit(mesh) == "kitglow"
		var slot := 1 if lit else 0
		if what == "spider" and not lit:
			var part := String(mesh.name)
			slot = 2 if part.begins_with("leg") else 3 if part.begins_with("shin") else 4 if part.begins_with("fang") else 0
		mesh.set_surface_override_material(0, _paints[slot])
		_parts[String(mesh.name)] = mesh
		_rest[String(mesh.name)] = mesh.position
	_time = randf() * 10.0
	if what == "spider":
		_gait = Gait.new(self, _parts, _rest)

func hit() -> void:
	_flash = 2.0 / 60.0
	# Two drawn frames. Process frames, not wall clock, so a slow capture still shows the flash.
	_flash_until = Engine.get_process_frames() + 1
	# Paint now. Hit-stop disables this body before its next _process.
	_shade("flash", Color(1, 1, 1, 1))
	if _gait != null:
		_gait._drop_v -= 1.6

func kick() -> void:
	_kick = 1.0

func die() -> void:
	_dead = 0.0
	if _gait != null:
		_gait.die()
	_shade("glow_power", 0.0)
	_shade("heat", 0.0)

func snap() -> void:
	rotation.y = atan2(face.x, face.y)
	_turned = true

func flashing() -> bool:
	return _flash_until >= 0 and Engine.get_process_frames() <= _flash_until

## Hit-stop freezes this body, so the flash has to be cleared from outside.
func end_flash() -> void:
	_flash_until = -1
	_flash = 0.0
	if _dead >= 0.0:
		return
	if tint.a > 0.0:
		_shade("flash", tint)
	else:
		_shade("flash", Color(light, 0.1 * _crouch))

func _shade(key: String, value: Variant) -> void:
	if key == "flash" and flashing():
		value = Color(1, 1, 1, 1)
	for paint in _paints:
		paint.set_shader_parameter(key, value)

func _pose(part: String, offset: Vector3, turn: Vector3) -> void:
	var node: Node3D = _parts[part]
	node.position = _rest[part] + offset
	node.rotation = turn

func _process(delta: float) -> void:
	_time += delta
	if _dead >= 0.0:
		_dead += delta
		_shade("flash", Color(0.02, 0.02, 0.02, 0.7))
		_slump(minf(_dead / 0.3, 1.0))
		return
	if not _turned:
		snap()
	rotation.y = lerp_angle(rotation.y, atan2(face.x, face.y), minf(1.0, TURN_SPEED * delta))
	_walk = move_toward(_walk, 1.0 if speed > 0.1 else 0.0, delta * 6.0)
	_stride += delta * (speed * 7.0 + 1.0) * _walk
	_kick = move_toward(_kick, 0.0, delta * 4.0)
	_crouch = move_toward(_crouch, charge, delta * 8.0)
	_flash = 1.0 if flashing() else 0.0
	if flashing():
		_shade("flash", Color(1, 1, 1, 1))
	elif tint.a > 0.0:
		_shade("flash", tint)
	else:
		_shade("flash", Color(light, 0.1 * _crouch))
	_shade("heat", maxf(_crouch, _kick))
	match kind:
		"spider":
			_spider(delta)
		"drone":
			_drone()
		"laser":
			_laser()

func _spider(delta: float) -> void:
	_gait.step(delta, _crouch, air, global_position.y - hover)
	var gape := 0.15 + sin(_time * 5.0) * 0.08 + 0.5 * maxf(_crouch, leap)
	_pose("fang_l", Vector3.ZERO, Vector3(0, -gape, 0))
	_pose("fang_r", Vector3.ZERO, Vector3(0, gape, 0))

func _drone() -> void:
	var local := global_transform.basis.inverse() * drift
	var lean := Vector3(clampf(local.z * 0.08, -0.2, 0.2), 0.0, clampf(-local.x * 0.12, -0.25, 0.25))
	var hull: Node3D = _parts["hull"]
	var want := lean + Vector3(-0.25 * _kick + 0.1 * _crouch, 0.0, sin(_time * 2.0) * 0.05)
	hull.rotation = hull.rotation.lerp(want, 0.15)
	hull.position = Vector3(sin(_time * 80.0) * 0.012 * _crouch, 0.0, -0.12 * _kick)
	_pose("gun", Vector3(0, 0, -0.16 * _kick + 0.06 * _crouch), Vector3.ZERO)
	for part in ["pod_l", "pod_r"]:
		var side := signf((_rest[part] as Vector3).x)
		_pose(part, Vector3(side * 0.06 * _crouch, sin(_time * 4.0 + side) * 0.02, 0), Vector3(0.08 + lean.x * 2.0 + sin(_time * 3.0) * 0.06, 0, 0))

func _laser() -> void:
	var step := sin(_stride * 1.3)
	for part in ["foot_l", "foot_r"]:
		var s := step * (1.0 if part == "foot_l" else -1.0) * _walk
		_pose(part, Vector3(0, maxf(s, 0.0) * 0.1, s * 0.12), Vector3.ZERO)
	_pose("base", Vector3(0, absf(step) * 0.03 * _walk, 0), Vector3(0, 0, step * 0.03 * _walk))
	var shiver := sin(_time * 75.0) * 0.012 * _crouch
	_pose("hull", Vector3(shiver, sin(_time * 2.5) * 0.01 - 0.06 * _crouch, -0.14 * _kick), Vector3(-0.1 * _kick, 0, 0))
	for part in ["cells_l", "cells_r"]:
		var side := signf((_rest[part] as Vector3).x)
		_pose(part, Vector3(side * 0.08 * maxf(_crouch, _kick), 0, 0), Vector3.ZERO)

func _slump(t: float) -> void:
	match kind:
		"spider":
			_pose("hull", Vector3(0, -0.36 * t, 0), Vector3(0.15 * t, 0, 0.12 * t))
			for i in 4:
				var side := signf((_rest["leg%d" % i] as Vector3).x)
				_pose("leg%d" % i, Vector3(0, 0.15 * t, 0), Vector3(0, 0, 0.45 * t * side))
				_pose("shin%d" % i, Vector3.ZERO, Vector3(0, 0, 0.5 * t * side))
		"drone":
			var fall := minf(_dead / 0.4, 1.0)
			_pose("hull", Vector3(0, -0.7 * fall * fall, 0), Vector3(0.5 * fall, 0, 0.6 * fall))
		"laser":
			_pose("hull", Vector3(0, -0.15 * t, 0), Vector3(0.18 * t, 0, 0.1 * t))

## The nine barrel mouths in the world.
func barrels() -> Array[Vector3]:
	var points: Array[Vector3] = []
	var at := Transform3D(Basis(Vector3.UP, atan2(face.x, face.y)).scaled(scale), global_position)
	for row in [1, 0, -1]:
		for col in [-1, 0, 1]:
			points.append(at * (LASER_MUZZLE + Vector3(col * LASER_GAP, row * LASER_GAP, 0)))
	return points
