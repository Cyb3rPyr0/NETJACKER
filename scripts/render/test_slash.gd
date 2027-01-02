extends MeshInstance3D
## Blade sweep effect. Thick cutting shards, not a flat crescent.

const Combat := preload("res://scripts/render/combat_mesh.gd")
const SWEEP_TIME: float = 0.13
const FADE_TIME: float = 0.15
const HALF_ANGLE: float = deg_to_rad(88.0)
const INNER: float = 0.55
const HEIGHT: float = 1.0
const TILT: float = deg_to_rad(14.0)
## Combat.arc outer radius, so the drawn tip matches the old reach.
const ARC_OUTER: float = 0.93

var _time: float = 0.0
var _material: ShaderMaterial
var _reach: float = 1.6
var _side: float = 1.0

## `side` is 1 for a right to left cut and -1 for left to right.
static func spawn(host: Node3D, aim: Vector2, side: float, reach: float, tint := Color(0, 0, 0, 0), half := HALF_ANGLE, inner := INNER) -> MeshInstance3D:
	var slash = new()
	slash.name = "Slash"
	slash._build(side, reach, half, inner, tint)
	host.add_child(slash)
	slash.global_position = host.global_position + Vector3(0.0, HEIGHT, 0.0)
	var yaw := atan2(aim.x, aim.y)
	slash.global_transform = Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, -TILT * side), slash.global_position)
	return slash

## Keep the crescent readable over a death blast.
func draw_in_front() -> void:
	if _material == null:
		return
	_material.render_priority = 16

func _build(side: float, reach: float, half: float, _inner: float, tint: Color) -> void:
	_side = -1.0 if side < 0.0 else 1.0
	_reach = maxf(reach, 0.4)
	# No crescent card. The readable slash is overlapping upright shards along the cut.
	mesh = null
	var body := Color(0.04, 0.28, 0.42)
	var core := Color(0.42, 0.86, 0.98)
	if tint.a > 0.0:
		body = tint.darkened(0.35)
		core = tint.lerp(Color.WHITE, 0.35)
	_material = Combat.solid(body, core)
	material_override = _material
	layers = 2
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 2.0
	# A cluster along the cut. Local +Z is the aim. A shared radius reads as a crescent.
	var spots: Array[Vector3] = [
		Vector3(-0.22, 0.04, 0.72),
		Vector3(0.18, 0.30, 1.08),
		Vector3(-0.34, -0.10, 1.38),
		Vector3(0.26, 0.42, 1.64),
		Vector3(-0.10, 0.16, 1.96),
		Vector3(0.08, -0.18, 1.22),
	]
	for i in spots.size():
		var at := spots[i] * Vector3(_reach * 0.42, 1.0, _reach * 0.72)
		var cut := Vector3(0.22 * float((i % 2) * 2 - 1), 0.28 + 0.16 * float(i % 3), 1.0)
		if i % 3 == 1:
			cut = Vector3(0.18 * _side, 0.92, 0.35)
		var plate := Combat.drawn(Combat.plate(), Combat.solid(body.darkened(0.08).lerp(core, 0.16 + 0.08 * float(i % 3)), core))
		plate.name = "SlashPlate%d" % i
		plate.position = at
		plate.basis = Combat.along(cut) * Basis.from_scale(Vector3(1.15, 1.25 + 0.16 * float(i % 3), 1.20))
		plate.rotate_object_local(Vector3.FORWARD, 0.28 * _side * float((i % 2) * 2 - 1))
		add_child(plate)
		var chip := Combat.drawn(Combat.chunk(), Combat.solid(body.lerp(core, 0.22), core.lerp(Color.WHITE, 0.28)))
		chip.name = "SlashChip%d" % i
		chip.position = at + Vector3(0.10 * float((i % 2) * 2 - 1), 0.34, -0.12)
		chip.basis = Combat.along(cut + Vector3.UP * 0.45) * Basis.from_scale(Vector3(1.05, 0.95, 1.00))
		add_child(chip)
		if i % 2 == 0:
			var rise := Combat.drawn(Combat.plate(), Combat.solid(body.darkened(0.16), core))
			rise.name = "SlashRise%d" % i
			rise.position = at * Vector3(0.55, 1.0, 0.62) + Vector3(0.0, 0.52, 0.0)
			rise.basis = Combat.along(Vector3.UP + cut * 0.28) * Basis.from_scale(Vector3(0.95, 0.88, 0.92))
			add_child(rise)
	_show()

func _process(delta: float) -> void:
	_time += delta
	if _time >= SWEEP_TIME + FADE_TIME:
		queue_free()
		return
	_show()

func _show() -> void:
	var sweep: float = clampf(_time / SWEEP_TIME, 0.0, 1.0)
	var head: float = lerpf(0.28, 1.0, 1.0 - pow(1.0 - sweep, 2.0))
	var fade: float = 1.0 - clampf((_time - SWEEP_TIME) / FADE_TIME, 0.0, 1.0)
	var span: float = lerpf(0.55, 1.0, head)
	# Reach is already in the shard positions. Scaling the node would flatten them into cards.
	scale = Vector3(_side * span, span, span)
	_paint(self, 1.0 - fade, fade)

func _paint(node: Node, age: float, fade: float) -> void:
	if node is MeshInstance3D and (node as MeshInstance3D).material_override is ShaderMaterial:
		var paint := (node as MeshInstance3D).material_override as ShaderMaterial
		paint.set_shader_parameter("age", age)
		paint.set_shader_parameter("fade", fade)
	for child in node.get_children():
		_paint(child, age, fade)
