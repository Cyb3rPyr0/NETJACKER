extends Area3D
## Test-room bullet. Uses the pistol speed and range, converted into metres.

const Scale := preload("res://scripts/render/world_scale.gd")
const ShotFx := preload("res://scripts/render/test_shot_fx.gd")
const Combat := preload("res://scripts/render/combat_mesh.gd")
const Sfx := preload("res://scripts/render/test_sfx.gd")
const Kit := preload("res://scripts/render/weapons/arsenal_kit.gd")
const HitFeel := preload("res://scripts/render/hit_feel.gd")
var _mark: Node3D

const WIDTH: float = 0.08
## The drawn bolt never sinks closer to the floor than this.
const LOWEST: float = 0.12
## How far the drawn nose leads the shot's own position.
const BOLT_NOSE: float = 0.12

var direction: Vector3 = Vector3.RIGHT
var speed: float = 700.0
var max_range: float = 700.0
var damage: float = 1.0
var knockback: float = 120.0
var homing: bool = false
var pierce: int = 0
## Height of the drawn bolt above the flight line. Hits stay on the line.
var lift: float = 0.0
## How much `lift` falls per metre. It never changes in flight, so the bolt is drawn along one straight line.
var lift_fall: float = 0.0
var bolt_size: float = 1.0
## Which gun fired it, for its look.
var gun: String = "pistol"
var _look: Array
var _wisp: float = 0.0
var bolt_glow: float = 0.75
var _struck: Array[Node] = []

var _travelled: float = 0.0
var _hit: bool = false
var _material: ShaderMaterial
var _glow_material: ShaderMaterial
var _glow: MeshInstance3D
var _light: OmniLight3D

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	monitoring = true
	collision_mask |= 16
	_look = ShotFx.gun(gun)
	if gun == "confetti_cannon" or gun == "banana" or gun == "kunai":
		$Mesh.visible = false
	if gun == "banana":
		_banana()
	if gun == "kunai":
		_kunai()
	var colours := ShotFx.gun_colours(gun)
	_material = Combat.solid(colours[1].darkened(0.42), colours[1].lerp(Color.WHITE, 0.55))
	_material.set_shader_parameter("half_len", 1.0)
	$Mesh.mesh = Combat.bolt()
	$Mesh.material_override = _material
	$Mesh.extra_cull_margin = 3.0
	_glow = Combat.drawn(Combat.bolt(), Combat.shell(colours[1], colours[0]))
	_glow.name = "BoltGlow"
	_glow_material = _glow.material_override as ShaderMaterial
	_glow_material.set_shader_parameter("glow", bolt_glow * 0.45)
	_glow_material.set_shader_parameter("half_len", 1.0)
	_glow.visible = false
	add_child(_glow)
	_dress_bolt(colours)
	if gun == "confetti_cannon" or gun == "banana" or gun == "kunai":
		_glow.visible = false
	_light = ShotFx.bounce(self, Vector3(0.0, 0.2, 0.0), _look[1], 0.95 * bolt_glow, 2.1)
	# Floor pool stays off the bolt. A flat card reads as a diamond beside the shot.
	_draw_bolt()

func _physics_process(delta: float) -> void:
	if _hit:
		return
	if _travelled == 0.0:
		ShotFx.reach_down(self, $Collision, WIDTH)
	if homing:
		_steer()
	_shoot_down()
	if _hit:
		return
	var step: float = Scale.metres(speed) * delta
	global_position += direction * step
	_travelled += step * Scale.PIXELS_PER_METRE
	lift = maxf(lift - lift_fall * step, LOWEST - global_position.y)
	if gun == "banana":
		_spin_banana()
	elif gun == "kunai":
		_spin_kunai()
	else:
		_draw_bolt()
	if gun == "confetti_cannon" and randf() < 0.6:
		var c: Color = Kit.PARTY[randi() % Kit.PARTY.size()]
		ShotFx.Bits.pool(get_parent()).emit(ShotFx.Bits.CHUNK, global_position + Vector3(0.0, lift, 0.0), direction * 6.0 + Vector3.UP * 2.0, 0.5, 0.2, c, 7.0, 3.0)
	_wisp -= step
	if _wisp <= 0.0 and int(_look[0]) in [2, 3] and ShotFx.Bits.Graphics.full_effects:
		_wisp = 0.8
		var off := Vector3(randf_range(-0.1, 0.1), randf_range(-0.05, 0.1), randf_range(-0.1, 0.1))
		ShotFx.Bits.pool(get_parent()).emit(ShotFx.Bits.MOTE, global_position + Vector3(0.0, lift, 0.0) + off, off * 6.0, 0.25, 0.16, _look[1], 0.0, 2.0)
	if _travelled >= max_range:
		ShotFx.fizzle(get_parent(), global_position + Vector3(0.0, lift, 0.0), direction, _look[1])
		queue_free()

func _banana() -> void:
	var body := MeshInstance3D.new()
	body.name = "Banana"
	var mesh := SphereMesh.new()
	mesh.radius = 0.09
	mesh.height = 0.28
	body.mesh = mesh
	body.scale = Vector3(0.7, 0.7, 1.6)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://scripts/render/chip_look.gdshader")
	mat.set_shader_parameter("colour", Color(0.96, 0.8, 0.12))
	body.material_override = mat
	add_child(body)

func _kunai() -> void:
	var body := MeshInstance3D.new()
	body.name = "Kunai"
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.04, 0.012, 0.28)
	body.mesh = mesh
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://scripts/render/chip_look.gdshader")
	mat.set_shader_parameter("colour", Color(0.72, 0.74, 0.78))
	body.material_override = mat
	add_child(body)

func _spin_kunai() -> void:
	var body := get_node_or_null("Kunai") as Node3D
	if body == null:
		return
	body.position = Vector3(0.0, lift, 0.0)
	body.look_at(global_position + direction, Vector3.UP)
	body.rotate_object_local(Vector3.FORWARD, _travelled * 0.08)

func _spin_banana() -> void:
	var body := get_node_or_null("Banana") as Node3D
	if body == null:
		return
	body.position = Vector3(0.0, lift, 0.0)
	body.rotation.y += 0.35
	body.look_at(global_position + direction, Vector3.UP)

func _bolt_basis(direction: Vector3) -> Basis:
	var ahead := direction.normalized()
	if ahead.length() < 0.001:
		ahead = Vector3.RIGHT
	var side := ahead.cross(Vector3.UP)
	if side.length() < 0.01:
		side = Vector3.RIGHT
	side = side.normalized()
	var lift := side.cross(ahead).normalized()
	return Basis(side, ahead, lift)

func _draw_bolt() -> void:
	var length: float = _look[3]
	var wide: float = _look[2]
	# Same nose as before: the drawn tip leads the shot by BOLT_NOSE.
	var nose: Vector3 = Vector3(0.0, lift, 0.0) + direction * BOLT_NOSE
	var body_len: float = length * 0.9
	var centre: Vector3 = nose - direction * body_len * 0.5
	# Mesh Y follows the shot. Mesh Z stays world-up so the spine faces the camera.
	var basis := _bolt_basis(direction)
	var girth: float = maxf(wide * 1.55, 1.12)
	# Faceted hull: long enough to read as a shot, thick enough to show a top and a side.
	$Mesh.transform = Transform3D(basis * Basis.from_scale(Vector3(girth, body_len * 0.78, girth * 1.12)), centre)
	var flown: float = Scale.metres(_travelled) + BOLT_NOSE
	var fade: float = clampf((max_range - _travelled) / 90.0, 0.25, 1.0)
	_material.set_shader_parameter("flown", flown / maxf(body_len * 0.5, 0.001))
	_material.set_shader_parameter("fade", fade)
	_place_bolt(basis, centre, direction, wide, body_len, flown, fade)
	if _glow != null:
		# Shell runs past the nose and tail so the glow can finish at both ends.
		var pad: float = maxf(wide * 0.55, 0.42)
		var glow_len: float = body_len + pad * 2.0
		_glow.transform = Transform3D(basis * Basis.from_scale(Vector3(wide * 0.38, glow_len * 0.38, wide * 1.15)), centre)
		_glow_material.set_shader_parameter("flown", (flown + pad) / maxf(glow_len * 0.5, 0.001))
		_glow_material.set_shader_parameter("fade", fade)

func _dress_bolt(colours: Array[Color]) -> void:
	if gun == "confetti_cannon" or gun == "banana" or gun == "kunai":
		return
	var heart := Combat.drawn(Combat.bolt(), Combat.solid(colours[1].lerp(Color.WHITE, 0.18), colours[1].lerp(Color.WHITE, 0.55)))
	heart.name = "BoltCore"
	(heart.material_override as ShaderMaterial).set_shader_parameter("half_len", 1.0)
	add_child(heart)
	var keel := Combat.drawn(Combat.plate(), Combat.solid(colours[1].darkened(0.18), colours[1].lerp(Color.WHITE, 0.4)))
	keel.name = "BoltKeel"
	add_child(keel)
	var wake_a := Combat.drawn(Combat.ember(), Combat.solid(colours[1].darkened(0.28), colours[1]))
	wake_a.name = "BoltWakeA"
	add_child(wake_a)
	var wake_b := Combat.drawn(Combat.ember(), Combat.solid(colours[1].darkened(0.38), colours[1].darkened(0.08)))
	wake_b.name = "BoltWakeB"
	add_child(wake_b)

func _place_bolt(basis: Basis, centre: Vector3, direction: Vector3, wide: float, body_len: float, flown: float, fade: float) -> void:
	var girth: float = maxf(wide * 1.55, 1.12)
	var heart := get_node_or_null("BoltCore") as MeshInstance3D
	if heart != null:
		heart.transform = Transform3D(basis * Basis.from_scale(Vector3(girth * 0.42, body_len * 0.46, girth * 0.40)), centre)
		_bolt_fade(heart, 1000.0, fade)
	var keel := get_node_or_null("BoltKeel") as MeshInstance3D
	if keel != null:
		# Ridge sits on the hull. A plate stood across the shot reads as a cross.
		keel.transform = Transform3D(basis * Basis.from_scale(Vector3(girth * 0.34, body_len * 0.38, girth * 0.40)), centre + Vector3(0.0, girth * 0.46, 0.0))
		_bolt_fade(keel, 1000.0, fade)
	var wake_a := get_node_or_null("BoltWakeA") as MeshInstance3D
	if wake_a != null:
		wake_a.transform = Transform3D(basis * Basis.from_scale(Vector3(girth * 0.55, girth * 0.42, girth * 0.50)), centre - direction * (body_len * 0.46) + Vector3(0.0, girth * 0.10, 0.0))
		_bolt_fade(wake_a, 1000.0, fade)
	var wake_b := get_node_or_null("BoltWakeB") as MeshInstance3D
	if wake_b != null:
		wake_b.transform = Transform3D(basis * Basis.from_scale(Vector3(girth * 0.38, girth * 0.32, girth * 0.34)), centre - direction * (body_len * 0.70) + Vector3(0.0, girth * 0.02, 0.0))
		_bolt_fade(wake_b, 1000.0, fade)

func _bolt_fade(node: MeshInstance3D, flown: float, fade: float) -> void:
	var paint := node.material_override as ShaderMaterial
	if paint == null:
		return
	paint.set_shader_parameter("flown", flown)
	paint.set_shader_parameter("fade", fade)

func _burst(body: Node) -> void:
	if gun == "confetti_cannon":
		Kit.confetti(get_parent(), global_position + Vector3(0.0, lift, 0.0), 3, -direction, 4.0)
		return
	var size: float = 0.7 if int(_look[0]) == 4 else float(_look[4])
	ShotFx.strike(get_parent(), global_position + Vector3(0.0, lift, 0.0), direction, body, ShotFx.gun_colours(gun), size)
	if not body.has_method("take_damage"):
		Sfx.cue(get_parent(), "block-shield" if body.is_in_group("enemy") else "wall-hit", -10.0, 1.0, 0.15, 0.08)

func _steer() -> void:
	if gun == "smart_smg":
		if not Kit.alive(_mark):
			_mark = Kit.aimed(Kit.foes(self), global_position, direction, 14.0, 0.9)
		if _mark != null:
			var to := Kit.off(global_position, _mark.global_position)
			if to.length() > 0.05:
				direction = Kit.Fx.way(rotate_toward(Kit.Fx.yaw(direction), Kit.Fx.yaw(to), 0.16))
		return
	var best: Node3D = null
	var best_dist: float = 7.0
	for node in get_tree().get_nodes_in_group("enemy"):
		var body := node as Node3D
		if body == null:
			continue
		var dist: float = global_position.distance_to(body.global_position)
		if dist < best_dist:
			best_dist = dist
			best = body
	if best == null:
		return
	var want := Vector3(best.global_position.x - global_position.x, 0.0, best.global_position.z - global_position.z)
	if want.length() < 0.05:
		return
	direction = direction.lerp(want.normalized(), 0.12).normalized()


func _shoot_down() -> void:
	for node in get_tree().get_nodes_in_group("enemy_shot"):
		var shot := node as Node3D
		if shot == null or not is_instance_valid(shot):
			continue
		if global_position.distance_to(shot.global_position) <= 0.28:
			_hit = true
			ShotFx.sparks(get_parent(), shot.global_position, direction, ShotFx.gun_colours(gun))
			Sfx.cue(get_parent(), "shot-pop", -8.0, 1.0, 0.1)
			shot.queue_free()
			queue_free()
			return


func _on_body_entered(body: Node) -> void:
	if _hit or body == get_parent() or _struck.has(body):
		return
	if body.name == "Player" or body.name == "Floor":
		return
	if body.has_method("take_damage"):
		var push := Vector2(direction.x, direction.z)
		if gun == "confetti_cannon" and body.is_in_group("enemy"):
			var at: Vector3 = (body as Node3D).global_position
			if Kit.hit(body, damage, direction, knockback):
				load("res://scripts/render/weapons/streamers.gd").burst(get_parent(), at)
		else:
			var owner_player: Node = get_tree().get_first_node_in_group("player")
			var dealt: float = damage
			if owner_player != null:
				dealt = load("res://scripts/render/robot/part_rules.gd").shot_damage(owner_player, body, damage)
			body.call("take_damage", dealt, push, knockback)
			if owner_player != null:
				load("res://scripts/render/robot/part_rules.gd").after_shot(owner_player, body)
		if body.is_in_group("enemy") or body.is_in_group("player"):
			HitFeel.struck(get_parent(), body, get_tree().get_first_node_in_group("player"), direction, damage, false)
	_burst(body)
	if pierce > 0 and body.is_in_group("enemy"):
		pierce -= 1
		_struck.append(body)
		return
	_hit = true
	queue_free()
