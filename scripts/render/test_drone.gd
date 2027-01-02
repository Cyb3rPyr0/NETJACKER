extends CharacterBody3D
## One test-room drone. Hovers, strafes, and fires after a short charge.

signal died

const Scale := preload("res://scripts/render/world_scale.gd")
const Rig := preload("res://scripts/render/test_enemy_model.gd")
const Sfx := preload("res://scripts/render/test_sfx.gd")
const SHOT: PackedScene = preload("res://scenes/render/test_enemy_shot.tscn")
const MAX_HEALTH: float = 2.0
const MOVE_SPEED: float = 110.0
const STRAFE_SPEED: float = 55.0
const MIN_DIST: float = 4.2
const MAX_DIST: float = 5.4
const FIRE_INTERVAL: float = 1.8
const TELEGRAPH: float = 0.4
const BULLET_SPEED: float = 260.0
const BULLET_DAMAGE: float = 1.0
const HOVER: float = 1.15
const KNOCKBACK_DECAY: float = 900.0

var health: float = MAX_HEALTH
var elite: bool = false
var _player: Node3D
var _rig: Rig
var _eye_light: SpotLight3D
var _lamp_lights: Array[OmniLight3D] = []
var _face: Vector2 = Vector2(0.0, 1.0)
var _knockback: Vector3 = Vector3.ZERO
var _fire_timer: float = 0.8
var _charge_left: float = 0.0
var _charging: bool = false
var _strafe_sign: float = 1.0
var _strafe_timer: float = 1.4
var _hover_time: float = 0.0
var _dead: bool = false

func _ready() -> void:
	add_to_group("enemy")
	add_to_group("flyer")
	_rig = Rig.make("drone") as Rig
	_rig.position.y = HOVER
	add_child(_rig)
	_build_lights()
	_eye_light.light_color = _rig.light
	for lamp in _lamp_lights:
		lamp.light_color = _rig.light
	_fire_timer = randf_range(0.7, FIRE_INTERVAL)
	_hover_time = randf() * TAU

func _process(_delta: float) -> void:
	_rig.face = _face
	_rig.drift = velocity
	_rig.charge = 1.0 - clampf(_charge_left / TELEGRAPH, 0.0, 1.0) if _charging else 0.0
	_rig.position.y = HOVER + sin(_hover_time) * 0.06
	_place_rig_lights()


## Share of its pace the player's weapons leave it. Zero holds it still.
var drag := 1.0

func _physics_process(delta: float) -> void:
	if _dead:
		return
	if drag < 1.0 and preload("res://scripts/render/weapons/foe_status.gd").skips(self, "_knockback", delta):
		return
	if _player == null:
		_player = get_parent().get_node_or_null("Player") as Node3D
	_hover_time += delta * 3.2
	var move := Vector3.ZERO
	if _player != null:
		_update_fire(delta)
		move = _steer()
	_knockback = _knockback.move_toward(Vector3.ZERO, Scale.metres(KNOCKBACK_DECAY) * delta)
	velocity = move + _knockback
	velocity.y = 0.0
	move_and_slide()
	global_position.y = 0.0

func _steer() -> Vector3:
	var to_player := Vector3(_player.global_position.x - global_position.x, 0.0, _player.global_position.z - global_position.z)
	var dist: float = to_player.length()
	var dir: Vector3 = to_player / maxf(dist, 0.001)
	_face_dir(dir)
	_strafe_timer -= get_physics_process_delta_time()
	if _strafe_timer <= 0.0:
		_strafe_timer = randf_range(1.2, 2.4)
		_strafe_sign = -_strafe_sign
	var side := Vector3(-dir.z, 0.0, dir.x) * _strafe_sign
	var result: Vector3 = side * Scale.metres(STRAFE_SPEED)
	if dist < MIN_DIST:
		result += -dir * Scale.metres(MOVE_SPEED)
	elif dist > MAX_DIST:
		result += dir * Scale.metres(MOVE_SPEED)
	if _charging:
		result *= 0.3
	return result

func _update_fire(delta: float) -> void:
	if _charging:
		_charge_left -= delta
		if _charge_left <= 0.0:
			_charging = false
			_shoot()
			_fire_timer = FIRE_INTERVAL
		return
	_fire_timer -= delta
	if _rig != null and EnvPanels.biome == "station" and _fire_timer <= 0.0 and randf() < 0.5:
		_fire_timer = FIRE_INTERVAL + 1.0
		var way := Vector3(_player.global_position.x - global_position.x, 0, _player.global_position.z - global_position.z).normalized()
		var s := 1.0 if randf() < 0.5 else -1.0
		preload("res://scripts/render/foes/foe_zone.gd").make(get_parent(), global_position, way.rotated(Vector3.UP, -0.7 * s), {"shape": 1, "length": 9.0, "width": 0.5, "warn": 0.7, "live": 1.4, "spin": s, "beam": 1.0, "colour": Color(1, 0.25, 0.2), "follow": self})
		return
	if _fire_timer <= 0.0 and _player != null:
		_charging = true
		_charge_left = TELEGRAPH
		Sfx.cue(get_parent(), "foe-wind", -14.0, 1.25, 0.05, 0.4)

func _shoot() -> void:
	if _player == null:
		return
	var aim := Vector3(_player.global_position.x - global_position.x, 0.0, _player.global_position.z - global_position.z)
	if aim.length() < 0.05:
		return
	aim = aim.normalized()
	var shot: Area3D = SHOT.instantiate() as Area3D
	get_parent().add_child(shot)
	Sfx.cue(get_parent(), "drone-shot", -12.0, 1.0, 0.07, 0.1)
	shot.global_position = global_position + Vector3(0.0, HOVER, 0.0) + aim * 0.7
	shot.set("direction", aim)
	shot.set("speed", BULLET_SPEED)
	shot.set("damage", BULLET_DAMAGE)
	shot.set("shooter", self)
	_rig.kick()

func make_elite() -> void:
	elite = true
	health = 4.0
	_rig.scale = Vector3.ONE * 1.2


func take_damage(amount: float, dir: Vector2 = Vector2.ZERO, knockback: float = 0.0) -> void:
	if _dead or amount <= 0.0:
		return
	health -= amount
	Sfx.cue(get_parent(), "foe-hit", -7.0, 1.0, 0.07, 0.05)
	_rig.hit()
	if dir != Vector2.ZERO and knockback > 0.0:
		_knockback = Vector3(dir.x, 0.0, dir.y).normalized() * Scale.metres(knockback)
	if health <= 0.0:
		_die()

func give() -> float:
	return 1.0

func touch_reach() -> float:
	return 1.0

## Pushes the drone away without hurting it.
func knock(dir: Vector2, push: float) -> void:
	if not _dead:
		_knockback = Vector3(dir.x, 0.0, dir.y).normalized() * Scale.metres(push)

func _die() -> void:
	_dead = true
	health = 0.0
	velocity = Vector3.ZERO
	_set_lights(false)
	_rig.die()
	died.emit()
	await get_tree().create_timer(0.6).timeout
	queue_free()

func _face_dir(dir: Vector3) -> void:
	var flat := Vector2(dir.x, dir.z)
	if flat.length() > 0.05:
		_face = flat.normalized()

const GLOW := Color(1.0, 0.55, 0.16)
func _build_lights() -> void:
	_eye_light = SpotLight3D.new()
	_eye_light.light_color = GLOW
	_eye_light.light_energy = 1.6
	_eye_light.spot_range = 3.4
	_eye_light.spot_angle = 38.0
	_eye_light.shadow_enabled = false
	_eye_light.light_cull_mask = 1
	add_child(_eye_light)
	preload("res://scripts/render/env/env_lamp_map.gd").live(_eye_light)
	for i in range(0):
		var lamp := OmniLight3D.new()
		lamp.light_color = GLOW
		lamp.light_energy = 0.35
		lamp.omni_range = 0.42
		lamp.shadow_enabled = false
		lamp.light_cull_mask = 1
		add_child(lamp)
		_lamp_lights.append(lamp)

func _place_rig_lights() -> void:
	if _dead:
		return
	var at := _rig.global_transform
	_eye_light.global_position = at * Vector3(0, 0.1, 0.55)
	_eye_light.look_at(at * Vector3(0, -0.2, 1.55), Vector3.UP)
	for i in _lamp_lights.size():
		_lamp_lights[i].visible = i < 2
		_lamp_lights[i].global_position = at * Vector3(0.66 if i == 0 else -0.66, -0.3, 0.0)

func _set_lights(on: bool) -> void:
	_eye_light.visible = on
	for lamp in _lamp_lights:
		lamp.visible = on
