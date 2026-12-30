extends Area3D
## Enemy bullet. Pulses in flight and lights the room. Hits the player, props, items and walls, ignores other enemies.

const Graphics := preload("res://scripts/autoload/graphics.gd")
const Scale := preload("res://scripts/render/world_scale.gd")
const ShotFx := preload("res://scripts/render/test_shot_fx.gd")
const GLOW := Color(1.0, 0.45, 0.12)
const WIDTH: float = 0.09
## How close to an item on the floor a shot has to pass to hit it.
const ITEM_RADIUS: float = 0.32

var direction: Vector3 = Vector3.RIGHT
var speed: float = 260.0
var max_range: float = 520.0
var damage: float = 1.0

var _travelled: float = 0.0
var _hit: bool = false
var _age: float = 0.0
var _mesh: MeshInstance3D
var _mat: StandardMaterial3D
var _light: OmniLight3D
var _trail: GPUParticles3D
var _streak: MeshInstance3D
var _streak_mat: StandardMaterial3D

func _ready() -> void:
	add_to_group("enemy_shot")
	body_entered.connect(_on_body_entered)
	monitoring = true
	_mesh = $Mesh
	_mat = (_mesh.get_active_material(0) as StandardMaterial3D).duplicate() as StandardMaterial3D
	_mesh.material_override = _mat
	_light = OmniLight3D.new()
	_light.name = "ShotLight"
	_light.light_color = GLOW
	_light.light_energy = 0.82
	_light.omni_range = 1.9
	_light.shadow_enabled = false
	_light.visible = Graphics.full_effects
	add_child(_light)
	preload("res://scripts/render/env/env_lamp_map.gd").live(_light)
	_trail = GPUParticles3D.new()
	_trail.name = "ShotTrail"
	_trail.amount = 18
	_trail.lifetime = 0.22
	_trail.preprocess = 0.1
	_trail.local_coords = true
	_trail.visibility_aabb = AABB(Vector3(-1.2, -1.2, -1.2), Vector3(2.4, 2.4, 2.4))
	_trail.process_material = _trail_process()
	_trail.draw_pass_1 = _trail_mesh()
	add_child(_trail)
	_trail.emitting = true
	_streak = MeshInstance3D.new()
	_streak.name = "ShotStreak"
	var streak_mesh := SphereMesh.new()
	streak_mesh.radius = 0.045
	streak_mesh.height = 0.09
	_streak_mat = StandardMaterial3D.new()
	_streak_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_streak_mat.albedo_color = GLOW
	_streak_mat.emission_enabled = true
	_streak_mat.emission = GLOW
	_streak_mat.emission_energy_multiplier = 3.4
	_streak_mat.disable_receive_shadows = true
	_streak.mesh = streak_mesh
	_streak.material_override = _streak_mat
	add_child(_streak)

func _physics_process(delta: float) -> void:
	if _hit:
		return
	if _age == 0.0:
		ShotFx.reach_down(self, $Collision, WIDTH)
	var step: float = Scale.metres(speed) * delta
	global_position += direction * step
	_travelled += step * Scale.PIXELS_PER_METRE
	_age += delta
	_animate()
	_hit_items()
	_hit_bulk()
	if _hit:
		return
	if _travelled >= max_range:
		queue_free()

## A larger player body is hit before the shot reaches its collider.
func _hit_bulk() -> void:
	if _hit:
		return
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player == null or player.get("bulk") == null or float(player.get("bulk")) <= 0.0:
		return
	var off := player.global_position - global_position
	if Vector2(off.x, off.z).length() < 0.4 + WIDTH + float(player.get("bulk")):
		_on_body_entered(player)

func _hit_items() -> void:
	for node in get_tree().get_nodes_in_group("floor_item"):
		var item := node as Node3D
		if Vector2(item.global_position.x - global_position.x, item.global_position.z - global_position.z).length() < ITEM_RADIUS:
			_burst(item)
			return

func _burst(body: Node) -> void:
	_hit = true
	ShotFx.strike(get_parent(), global_position, direction, body, ShotFx.ENEMY)
	preload("res://scripts/render/test_sfx.gd").cue(get_parent(), "foe-fizz", -14.0, 1.0, 0.1, 0.15)
	queue_free()

func _animate() -> void:
	var aim: Vector3 = direction.normalized()
	if aim == Vector3.ZERO:
		aim = Vector3.RIGHT
	var ahead: Vector3 = global_position + aim
	if global_position.distance_to(ahead) > 0.01:
		_mesh.look_at(ahead, Vector3.UP)
	var pulse: float = 0.5 + 0.5 * sin(_age * 26.0)
	var stretch: float = 1.9 + 0.7 * pulse
	var width: float = 0.7 + 0.45 * pulse
	_mesh.scale = Vector3(width, width, stretch)
	_mat.emission_energy_multiplier = 2.1 + 1.6 * pulse
	_light.light_energy = 0.68 + 0.28 * pulse
	_streak.scale = Vector3(0.85 + 0.3 * pulse, 0.85 + 0.3 * pulse, 4.2 + 1.8 * pulse)
	_streak.global_position = global_position - aim * (0.28 + 0.08 * pulse)
	if _streak.global_position.distance_to(ahead) > 0.01:
		_streak.look_at(ahead, Vector3.UP)
	_streak_mat.emission_energy_multiplier = 3.6 + 2.2 * pulse
	_trail.global_position = global_position - aim * 0.06
	var back: Vector3 = _trail.global_position - aim
	if _trail.global_position.distance_to(back) > 0.01:
		_trail.look_at(back, Vector3.UP)

func _trail_process() -> ParticleProcessMaterial:
	var process := ParticleProcessMaterial.new()
	process.direction = Vector3(0.0, 0.0, -1.0)
	process.spread = 12.0
	process.initial_velocity_min = 0.8
	process.initial_velocity_max = 1.8
	process.gravity = Vector3.ZERO
	process.scale_min = 0.45
	process.scale_max = 0.8
	process.color = GLOW
	var fade := Curve.new()
	fade.add_point(Vector2(0.0, 1.0))
	fade.add_point(Vector2(1.0, 0.0))
	var fade_tex := CurveTexture.new()
	fade_tex.curve = fade
	process.scale_curve = fade_tex
	return process

func _trail_mesh() -> SphereMesh:
	var mesh := SphereMesh.new()
	mesh.radius = 0.07
	mesh.height = 0.14
	mesh.radial_segments = 6
	mesh.rings = 3
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = GLOW
	mat.emission_enabled = true
	mat.emission = GLOW
	mat.emission_energy_multiplier = 3.2
	mat.vertex_color_use_as_albedo = true
	mat.disable_receive_shadows = true
	mesh.material = mat
	return mesh

func _on_body_entered(body: Node) -> void:
	if _hit:
		return
	if body.is_in_group("enemy") or body.name == "Floor":
		return
	if body.name == "Player" and body.has_method("take_damage"):
		body.call("take_damage", int(damage), Vector2(direction.x, direction.z))
	_burst(body)
