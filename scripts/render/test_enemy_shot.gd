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
var shooter: Node

var _travelled: float = 0.0
var _hit: bool = false
var _age: float = 0.0
var _light: OmniLight3D
var _body: Node3D
var _trail: MeshInstance3D
var _ember: float = 0.0

func _ready() -> void:
	add_to_group("enemy_shot")
	body_entered.connect(_on_body_entered)
	monitoring = true
	$Mesh.visible = false
	_body = Node3D.new()
	add_child(_body)
	var Combat := preload("res://scripts/render/combat_mesh.gd")
	var core_paint := Combat.solid(GLOW, Color(1.0, 0.95, 0.78))
	core_paint.set_shader_parameter("half_len", 1.0)
	var core := Combat.drawn(Combat.capsule(), core_paint)
	core.scale = Vector3(0.16, 0.4, 0.16)
	core.rotation.x = PI * 0.5
	_body.add_child(core)
	var hull_paint := Combat.husk(GLOW, Color(1.0, 0.95, 0.78)) if Graphics.full_effects else Combat.solid(GLOW, Color(1.0, 0.95, 0.78))
	hull_paint.set_shader_parameter("half_len", 1.0)
	var hull := Combat.drawn(Combat.capsule(), hull_paint)
	hull.name = "ShotHull"
	hull.scale = Vector3(0.24, 0.38, 0.24)
	hull.rotation.x = PI * 0.5
	_body.add_child(hull)
	var collar := Combat.drawn(Combat.hoop(), Combat.solid(GLOW, Color(1.0, 0.95, 0.78)))
	collar.scale = Vector3(0.3, 0.16, 0.3)
	collar.rotation.x = PI * 0.5
	collar.position = Vector3(0, 0, -0.12)
	_body.add_child(collar)
	if Graphics.full_effects:
		var shell_paint := Combat.husk(GLOW, Color(1.0, 0.95, 0.78))
		shell_paint.set_shader_parameter("half_len", 1.0)
		var shell := Combat.drawn(Combat.capsule(), shell_paint)
		shell.scale = Vector3(0.3, 0.36, 0.3)
		shell.rotation.x = PI * 0.5
		_body.add_child(shell)
		for i in 2:
			var fin := Combat.drawn(Combat.shard(), Combat.solid(GLOW, Color(1.0, 0.95, 0.78)))
			fin.scale = Vector3(0.12, 0.28, 0.22)
			fin.rotation = Vector3(PI * 0.5, 0.0, float(i) * PI)
			fin.position = Vector3(0.12 if i == 0 else -0.12, 0.0, -0.08)
			_body.add_child(fin)
	var halo_paint := Combat.shell(GLOW, Color(1.0, 0.95, 0.78))
	halo_paint.set_shader_parameter("half_len", 1.0)
	var halo := Combat.drawn(Combat.capsule(), halo_paint)
	halo.scale = Vector3(0.32, 0.52, 0.32)
	halo.rotation.x = PI * 0.5
	_body.add_child(halo)
	_trail = ShotFx.trail(_body, ShotFx.FLAME, GLOW, 0.42, 1.5, 0.05)
	ShotFx.grow(_trail, 0.0)
	_light = OmniLight3D.new()
	_light.name = "ShotLight"
	_light.light_color = GLOW
	_light.light_energy = 0.82
	_light.omni_range = 1.9
	_light.shadow_enabled = false
	_light.visible = Graphics.full_effects
	add_child(_light)
	preload("res://scripts/render/env/env_lamp_map.gd").live(_light)

func _physics_process(delta: float) -> void:
	if _hit:
		return
	if _age == 0.0:
		ShotFx.reach_down(self, $Collision, WIDTH)
		ShotFx.sparks(get_parent(), global_position, direction, ShotFx.ENEMY, 0.8)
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
		ShotFx.fizzle(get_parent(), global_position, direction, GLOW)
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
	ShotFx.strike(get_parent(), global_position, direction, body, ShotFx.ENEMY, 1.2)
	preload("res://scripts/render/test_sfx.gd").cue(get_parent(), "foe-fizz", -14.0, 1.0, 0.1, 0.15)
	queue_free()

func _animate() -> void:
	_body.rotation.y = atan2(direction.x, direction.z)
	_body.scale = Vector3.ONE * minf(0.4 + _age * 8.0, 1.0)
	ShotFx.grow(_trail, Scale.metres(_travelled))
	_light.light_energy = 0.82 + 0.14 * sin(_age * 26.0)
	if Graphics.full_effects and _age > _ember:
		_ember = _age + 0.07
		var off := Vector3(randf_range(-1, 1), randf_range(-0.5, 1), randf_range(-1, 1))
		ShotFx.Bits.pool(get_parent()).emit(ShotFx.Bits.MOTE, global_position - direction * 0.3, off * 0.8, 0.35, 0.18, GLOW, -1.0, 2.0)

func _on_body_entered(body: Node) -> void:
	if _hit:
		return
	if body.is_in_group("enemy") or body.name == "Floor":
		return
	if body.name == "Player" and body.has_method("take_damage"):
		body.call("take_damage", body.call("foe_hit", int(damage)), Vector2(direction.x, direction.z), 0.0, shooter)
	_burst(body)
