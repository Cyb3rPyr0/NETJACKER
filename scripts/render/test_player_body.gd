extends Node3D
## 3D player drawing. Turns to face travel and plays idle, walk and dash.
## The walk rate follows real ground speed so planted feet do not slide.

const MODEL: PackedScene = preload("res://assets/models/player.glb")
const TOON: Shader = preload("res://scripts/render/test_player_toon.gdshader")
const OUTLINE: Shader = preload("res://scripts/render/test_player_outline.gdshader")

## Ground speed of the walk clip at normal rate, in metres per second.
const WALK_CLIP_SPEED: float = 5.908
const WALK_MIN_SPEED: float = 0.35
const TURN_RATE: float = 20.0
const BLEND: float = 0.1
const FALL_TIME: float = 0.45
const DRAW_LAYER: int = 2

## Dark, mid, light and highlight per material, from the approved player sheet.
const TONES: Dictionary = {
	"coat": ["11101d", "1a1728", "231e31", "2b273c"],
	"lining": ["160d1e", "211226", "2b182f", "321d36"],
	"trim": ["241429", "321c34", "3c233d", "462a46"],
	"inner": ["030308", "06060c", "0a0a12", "0d0d17"],
	"shirt": ["0e0d18", "161422", "1e1a2b", "262135"],
	"trouser": ["0f0e19", "171524", "1f1b2d", "282337"],
	"leather": ["100f1b", "191727", "231f33", "2e2940"],
	"sole": ["090911", "0e0e19", "151422", "1e1b2d"],
	"glove": ["100f1b", "181625", "211d30", "2b263c"],
	"metal": ["161522", "232031", "302c41", "423d55"],
	"mask": ["756b88", "a69eb6", "d0cbde", "e0dceb"],
	"maskline": ["554d66", "554d66", "554d66", "554d66"],
	"pin": ["756b88", "968ca5", "beb6cc", "d7d2e2"],
	"ink": ["030308", "030308", "030308", "030308"],
	"black": ["030308", "05050b", "08080f", "0b0b13"],
	"cyan": ["1fb8da", "1fb8da", "1fb8da", "1fb8da"],
}

var _anim: AnimationPlayer
var _materials: Array[ShaderMaterial] = []
var _yaw: float = 0.0
var _target_yaw: float = 0.0
var _dead: bool = false
var _fall: float = 0.0

func _ready() -> void:
	var model: Node3D = MODEL.instantiate() as Node3D
	add_child(model)
	_anim = model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	_anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS
	_anim.get_animation("idle").loop_mode = Animation.LOOP_LINEAR
	_anim.get_animation("walk").loop_mode = Animation.LOOP_LINEAR
	_anim.get_animation("dash").loop_mode = Animation.LOOP_NONE
	_apply_materials(model)
	reset()

## `travel` is ground velocity in metres per second, x and z.
func animate(delta: float, travel: Vector2, dashing: bool) -> void:
	if _dead:
		_fall = minf(_fall + delta / FALL_TIME, 1.0)
		rotation = Vector3(-PI * 0.5 * _fall * _fall, _yaw, 0.0)
		position.y = 0.16 * _fall
		return
	var speed: float = travel.length()
	if speed > WALK_MIN_SPEED:
		_target_yaw = _yaw_of(travel)
	if dashing:
		_yaw = _target_yaw
	else:
		_yaw = lerp_angle(_yaw, _target_yaw, 1.0 - exp(-TURN_RATE * delta))
	rotation.y = _yaw
	if dashing:
		return
	if speed > WALK_MIN_SPEED:
		_play("walk", speed / WALK_CLIP_SPEED)
	elif _anim.current_animation != "dash":
		_play("idle", 1.0)

func start_dash(direction: Vector2) -> void:
	_target_yaw = _yaw_of(direction)
	_anim.stop(true)
	_anim.play("dash", 0.03, 1.0)

func face(direction: Vector2) -> void:
	if direction != Vector2.ZERO:
		_target_yaw = _yaw_of(direction)

func set_tint(color: Color) -> void:
	for material in _materials:
		material.set_shader_parameter("tint", Vector3(color.r, color.g, color.b))

func die() -> void:
	_dead = true
	_fall = 0.0
	_anim.pause()

func reset() -> void:
	_dead = false
	_fall = 0.0
	rotation = Vector3(0.0, _yaw, 0.0)
	position.y = 0.0
	_anim.play("idle")

func _play(clip: String, rate: float) -> void:
	if _anim.current_animation != clip:
		_anim.play(clip, BLEND)
	_anim.speed_scale = rate

func _yaw_of(direction: Vector2) -> float:
	return atan2(direction.x, direction.y)

func _apply_materials(model: Node3D) -> void:
	var outline := ShaderMaterial.new()
	outline.shader = OUTLINE
	var made: Dictionary = {}
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		mesh.layers = DRAW_LAYER
		for i in mesh.mesh.get_surface_count():
			var key: String = mesh.mesh.surface_get_material(i).resource_name
			if not made.has(key):
				made[key] = _toon_material(key, outline)
			mesh.set_surface_override_material(i, made[key])

func _toon_material(key: String, outline: ShaderMaterial) -> ShaderMaterial:
	var tones: Array = TONES.get(key, TONES["coat"])
	var material := ShaderMaterial.new()
	material.shader = TOON
	material.set_shader_parameter("step_dark", Color(str(tones[0])))
	material.set_shader_parameter("step_mid", Color(str(tones[1])))
	material.set_shader_parameter("step_light", Color(str(tones[2])))
	material.set_shader_parameter("step_high", Color(str(tones[3])))
	if key == "cyan":
		material.set_shader_parameter("self_light", 1.6)
	else:
		material.next_pass = outline
		_materials.append(material)
	return material
