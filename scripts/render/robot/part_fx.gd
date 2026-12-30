extends Node3D
## Lasting effects of installed robot parts: the burn aura and the mark on the last enemy.

const Fx := preload("res://scripts/render/foes/foe_fx.gd")
const Pulse := preload("res://scripts/render/test_pulse.gd")
const FIRE := Color(1.0, 0.45, 0.1)
const HUNT := Color(1.0, 0.15, 0.6)
const QUAKE := Color(1.0, 0.75, 0.25)
const BURN_REACH := 2.6
const BURN_EVERY := 1.0
const QUAKE_REACH := 2.8

var burn := 0.0
var hunt := false
var _wait := 0.0
var _time := 0.0
var _aura: MeshInstance3D
var _mark: Node3D

func set_effects(effects: Dictionary) -> void:
	burn = float(effects.get("burn", 0.0))
	hunt = bool(effects.get("hunt", false))
	if burn > 0.0 and _aura == null:
		_aura = _ring(self, BURN_REACH, FIRE, 0.97, 0.3)
		(_aura.material_override as ShaderMaterial).set_shader_parameter("gaps", 16.0)
	if _aura != null:
		_aura.visible = burn > 0.0
	if hunt and _mark == null:
		_mark = Node3D.new()
		_mark.top_level = true
		add_child(_mark)
		var arrow := Fx.bit(_mark, "cone", Vector3(0.7, 0.9, 0.7), HUNT, Vector3(0, 2.8, 0))
		arrow.rotation.x = PI
		var paint := (arrow.material_override as StandardMaterial3D).duplicate() as StandardMaterial3D
		paint.no_depth_test = true
		paint.render_priority = 10
		arrow.material_override = paint
		_ring(_mark, 1.0, HUNT, 0.82, 1.0)
	if _mark != null:
		_mark.visible = false
	set_physics_process(burn > 0.0 or hunt)

func quake(host: Node, damage: float) -> void:
	Fx.Sfx.cue(host, "quake", -5.0)
	var wave := Pulse.new()
	host.add_child(wave)
	wave.global_position = global_position
	wave.execute({"damage": damage, "radius": QUAKE_REACH, "knockback": 260.0, "colour": QUAKE})

func _ring(parent: Node, reach: float, c: Color, inner: float, fade: float) -> MeshInstance3D:
	var ring := Fx.mark(parent, 2, Vector2(reach, reach), c)
	var paint := ring.material_override as ShaderMaterial
	paint.set_shader_parameter("inner", inner)
	paint.set_shader_parameter("fill", 1.0)
	paint.set_shader_parameter("live", 1.0)
	paint.set_shader_parameter("fade", fade)
	return ring

func _physics_process(delta: float) -> void:
	_time += delta
	var host := get_parent() as Node3D
	var alive: Array[Node3D] = []
	var foes: Variant = host.get_parent().get("_enemies")
	for node in (foes if foes is Array else get_tree().get_nodes_in_group("enemy")):
		if is_instance_valid(node) and float(node.get("health")) > 0.0:
			alive.append(node)
	var off: bool = host.get("dead") == true
	if _aura != null and burn > 0.0:
		_aura.visible = not off and not alive.is_empty()
		_wait -= delta
		if _aura.visible and _wait <= 0.0:
			_wait = BURN_EVERY
			for foe in alive:
				var gap := Fx.flat(foe.global_position - host.global_position).length()
				if gap <= BURN_REACH + float(foe.get_meta("reach", 0.0)) and foe.has_method("take_damage"):
					Fx.sparks(host.get_parent(), foe.global_position + Vector3.UP * 0.8, FIRE, Vector3.UP)
					foe.call("take_damage", burn, Vector2.ZERO, 0.0)
					Fx.Sfx.cue(host, "burn", -8.0, 1.0, 0.1, 0.5)
	if _mark != null and hunt:
		if not _mark.visible and not off and alive.size() == 1:
			Fx.Sfx.cue(host, "mark", -8.0, 1.0, 0.0, 1.0)
		_mark.visible = not off and alive.size() == 1
		if _mark.visible:
			_mark.global_position = Fx.flat(alive[0].global_position) + Vector3.UP * 0.03
			_mark.get_child(0).position.y = 2.8 + sin(_time * 6.0) * 0.2
