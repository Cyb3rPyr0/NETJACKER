extends MeshInstance3D
## Blade sweep effect. A curved tube, not a flat card.

const Combat := preload("res://scripts/render/combat_mesh.gd")
const SWEEP_TIME: float = 0.13
const FADE_TIME: float = 0.15
const HALF_ANGLE: float = deg_to_rad(88.0)
const INNER: float = 0.55
const HEIGHT: float = 1.0
const TILT: float = deg_to_rad(9.0)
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
	slash.global_rotation = Vector3(0.0, atan2(aim.x, aim.y), 0.0)
	slash.rotate_object_local(Vector3.BACK, -TILT * side)
	return slash

## Keep the crescent readable over a death blast.
func draw_in_front() -> void:
	if _material == null:
		return
	_material.render_priority = 16

func _build(side: float, reach: float, half: float, _inner: float, tint: Color) -> void:
	_side = -1.0 if side < 0.0 else 1.0
	_reach = maxf(reach, 0.4)
	mesh = Combat.arc(half * 2.0)
	var body := Color(0.07, 0.62, 0.82)
	var core := Color(0.75, 0.97, 1.0)
	if tint.a > 0.0:
		body = tint
		core = tint.lerp(Color.WHITE, 0.75)
	_material = Combat.husk(body, core) if not Combat.cheap() else Combat.solid(body, core)
	material_override = _material
	layers = 2
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 2.0
	var edge := Combat.drawn(Combat.arc(half * 2.0), Combat.solid(core, Color.WHITE))
	edge.name = "SlashCore"
	edge.scale = Vector3(0.86, 0.55, 0.86)
	add_child(edge)
	if not Combat.cheap():
		var shell := Combat.drawn(Combat.arc(half * 1.7), Combat.husk(body, core))
		shell.name = "SlashShell"
		shell.scale = Vector3(1.04, 0.7, 1.04)
		add_child(shell)
		var tip := Combat.drawn(Combat.shard(), Combat.solid(core, Color.WHITE))
		tip.name = "SlashTip"
		tip.scale = Vector3(0.28, 0.62, 0.28)
		tip.position = Vector3(0.0, 0.0, 0.86)
		tip.rotation.x = PI * 0.5
		add_child(tip)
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
	var span: float = _reach / ARC_OUTER * head * 0.86
	scale = Vector3(_side * span, span * 1.05, span)
	_paint(self, 1.0 - fade, fade)

func _paint(node: Node, age: float, fade: float) -> void:
	if node is MeshInstance3D and (node as MeshInstance3D).material_override is ShaderMaterial:
		var paint := (node as MeshInstance3D).material_override as ShaderMaterial
		paint.set_shader_parameter("age", age)
		paint.set_shader_parameter("fade", fade)
	for child in node.get_children():
		_paint(child, age, fade)
