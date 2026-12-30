extends Node3D
## A patch of floor that warns, then hurts, slows or shoves whoever stands in it.

const Fx := preload("res://scripts/render/foes/foe_fx.gd")
enum { DISC, LANE, RING, CONE, SQUARE }

var shape := DISC
var radius := 1.5
var length := 6.0
var width := 1.0
var arc := 0.6
var warn := 0.8
var live := 0.25
var damage := 1
var colour := Color(1.0, 0.35, 0.2)
var slow := 0.0
var push := 0.0
var churn := 0.0
var rails := false
## Moves with this node, turning with `follow_turn`.
var follow: Node3D
var follow_for := 999.0
var offset := Vector3.ZERO
var drift := Vector3.ZERO
var spin := 0.0
var grow := 0.0
var thick := 0.7
var on_fire: Callable
var drop := ""
var lob_from := Vector3.INF
var beam := 0.0
var puffs := false
var harmless := false
var once := true
var glow := 1.0
var gaps := 0.0
var shove_to := Vector3.ZERO

var _follows := false
var _age := 0.0
var owner_foe: Node
var _owned := false
var turn_with := false
var aim_at := false
var track := 0.0
var until := 999.0
var _mark: MeshInstance3D
var _paint: ShaderMaterial
var _thing: Node3D
var _bar: Node3D
var _player: Node3D
var _fired := false
var _done := false
var _puff := 0.0
var _bits: Array = []

static func make(host: Node, at: Vector3, dir: Vector3, opts: Dictionary) -> Node3D:
	var z = load("res://scripts/render/foes/foe_zone.gd").new()
	for k in opts:
		z.set(k, opts[k])
	Fx.add(host, z, Fx.flat(at))
	z.rotation.y = Fx.yaw(dir)
	z._build()
	return z

func _build() -> void:
	_follows = follow != null
	_owned = owner_foe != null
	_player = get_tree().get_first_node_in_group("player")
	var ext := Vector2(width * 0.5, length * 0.5) if shape == LANE else Vector2(radius, radius)
	_mark = Fx.mark(self, shape, ext, colour)
	if shape == LANE:
		_mark.position.z = length * 0.5
	_paint = _mark.material_override
	_paint.set_shader_parameter("arc", arc)
	_paint.set_shader_parameter("gaps", gaps)
	_paint.set_shader_parameter("churn", churn)
	_paint.set_shader_parameter("rails", 1.0 if rails else 0.0)
	_paint.set_shader_parameter("inner", maxf(0.0, 1.0 - thick / radius))
	if drop != "":
		_thing = _make_thing()
		_thing.visible = false
	if beam > 0.0:
		_bar = Node3D.new()
		add_child(_bar)
		_bar.position = Vector3(0, beam, length * 0.5)
		Fx.bit(_bar, "box", Vector3(width * 0.7, width * 0.5, length), Color(colour, 0.6))
		Fx.bit(_bar, "box", Vector3(width * 0.3, width * 0.56, length), colour.lerp(Color.WHITE, 0.75))
		_bar.visible = false

func _make_thing() -> Node3D:
	var t := Node3D.new()
	add_child(t)
	var s := radius
	match drop:
		"crate":
			Fx.bit(t, "box", Vector3.ONE * s * 1.1, Color("8a6a40"), Vector3.ZERO, false)
			Fx.bit(t, "box", Vector3(s * 1.15, s * 0.2, s * 1.15), colour)
		"saw":
			Fx.bit(t, "cyl", Vector3(s * 1.8, 0.08, s * 1.8), Color("b0b8c0"), Vector3.ZERO, false)
			Fx.bit(t, "cyl", Vector3(s * 0.6, 0.14, s * 0.6), colour)
			for i in 10:
				var b := Fx.bit(t, "box", Vector3(0.2, 0.07, 0.3), colour, Fx.way(i * TAU / 10) * s * 0.9)
				b.rotation.y = i * TAU / 10
		"pillar":
			Fx.bit(t, "cyl", Vector3(s * 1.4, 14.0, s * 1.4), Color(colour, 0.5), Vector3(0, 7, 0))
			Fx.bit(t, "cyl", Vector3(s * 0.6, 14.0, s * 0.6), colour.lerp(Color.WHITE, 0.7), Vector3(0, 7, 0))
		"missile":
			Fx.bit(t, "cyl", Vector3(0.3, 1.0, 0.3), Color("9098a0"), Vector3.ZERO, false)
			Fx.bit(t, "cone", Vector3(0.4, 0.9, 0.4), colour, Vector3(0, 0.9, 0))
		"coin":
			var c := Fx.bit(t, "cyl", Vector3(0.8, 0.12, 0.8), Color("ffc840"))
			c.rotation.x = PI / 2
		"container":
			Fx.bit(t, "box", Vector3(width, 2.2, length), Color("b8602c"), Vector3(0, 1.1, length * 0.5), false)
		"case":
			Fx.bit(t, "box", Vector3(0.8, 0.5, 0.6), Color("c8642a"), Vector3.ZERO, false)
			Fx.bit(t, "box", Vector3(0.84, 0.54, 0.1), Color("202020"), Vector3.ZERO, false)
		_:
			Fx.bit(t, "ball", Vector3.ONE * clampf(s * 0.5, 0.3, 0.9), colour)
			Fx.bit(t, "ball", Vector3.ONE * clampf(s * 0.75, 0.45, 1.3), Color(colour, 0.35))
	return t

func _physics_process(delta: float) -> void:
	_age += delta
	if _owned and (not is_instance_valid(owner_foe) or owner_foe.health <= 0.0):
		queue_free()
		return
	if _follows:
		if not is_instance_valid(follow) or float(follow.get("health")) <= 0.0:
			queue_free()
			return
		if _age < follow_for:
			global_position = Fx.flat(follow.global_position) + offset
			if turn_with:
				rotation.y = Fx.yaw(follow.aim)
		if aim_at and _age < until and _player != null:
			var want := Fx.yaw(_player.global_position - global_position)
			rotation.y = rotate_toward(rotation.y, want, track * delta)
	if _fired:
		global_position += drift * delta
		rotation.y += spin * delta
	if _age < warn:
		var t := _age / warn
		_paint.set_shader_parameter("fill", t)
		if _thing != null:
			if lob_from != Vector3.INF:
				_thing.visible = true
				_thing.global_position = lob_from.lerp(global_position, t) + Vector3.UP * sin(t * PI) * 3.0
			elif drop != "pillar" and t > 0.5:
				_thing.visible = true
				_thing.position.y = (1.0 - t) * 2.0 * 10.0 + 0.3
			if drop != "container":
				_thing.rotation.y += delta * 12.0
		return
	if not _fired:
		_fired = true
		_paint.set_shader_parameter("fill", 1.0)
		_paint.set_shader_parameter("live", 0.0 if harmless else glow)
		if _bar != null:
			_bar.visible = true
		if _thing != null:
			_thing.visible = drop in ["pillar", "mine"]
			_thing.position = Vector3(0, 0.3 if drop == "mine" else 0.0, 0)
			if not _thing.visible:
				Fx.sparks(get_parent(), global_position + Vector3.UP * 0.4, colour)
		if on_fire.is_valid():
			on_fire.call()
	var left := warn + live - _age
	if left <= 0.0:
		queue_free()
		return
	if shape == RING and grow > 0.0:
		radius += grow * delta
		_mark.scale = Vector3(radius * 2.0, 1, radius * 2.0)
		_paint.set_shader_parameter("extent", Vector2(radius, radius))
		_paint.set_shader_parameter("inner", maxf(0.0, 1.0 - thick / radius))
	_paint.set_shader_parameter("fade", clampf(left / 0.25, 0.0, 1.0))
	if _thing != null and drop == "pillar":
		var k := clampf(left / maxf(live, 0.01), 0.05, 1.0)
		_thing.scale = Vector3(k, 1, k)
	if _bar != null:
		var w := clampf(left / 0.15, 0.1, 1.0) * (0.9 + 0.1 * sin(_age * 60.0))
		_bar.scale = Vector3(w, w, 1)
	if puffs:
		_blow(delta)
	if harmless or _done or _player == null:
		return
	var off := Fx.flat(_player.global_position - global_position)
	if not _holds(off):
		return
	if slow > 0.0:
		_player.slow(slow)
	if push != 0.0:
		var d := off.normalized() if shape != LANE else Fx.way(rotation.y)
		if shove_to != Vector3.ZERO:
			d = shove_to
		_player.shove(Vector2(d.x, d.z) * push)
	if damage > 0 and Fx.hurt(_player, damage, off if off.length() > 0.05 else Fx.way(rotation.y)):
		_done = once

func end() -> void:
	live = minf(live, maxf(_age - warn, 0.0) + 0.2)

func _holds(off: Vector3) -> bool:
	var d := off.length()
	var pad := 0.2
	match shape:
		DISC:
			return d < radius + pad * 0.5
		RING:
			if gaps > 0.0 and fposmod(angle_difference(rotation.y, Fx.yaw(off)) / TAU * gaps, 1.0) < 0.35:
				return false
			return d < radius + pad and d > radius - thick - pad
		CONE:
			return d < radius + pad and (d < 0.6 or absf(angle_difference(rotation.y, Fx.yaw(off))) < arc + 0.1)
	var l := off.rotated(Vector3.UP, -rotation.y)
	if shape == SQUARE:
		return absf(l.x) < radius and absf(l.z) < radius
	return absf(l.x) < width * 0.5 + pad and l.z > -pad and l.z < length + pad

func _blow(delta: float) -> void:
	_puff -= delta
	if _puff <= 0.0:
		_puff = 0.04
		var d := Fx.way(randf_range(-arc, arc) * 0.9)
		var b := Fx.bit(self, "ball", Vector3.ONE * 0.2, Color(colour.lerp(Color.WHITE, randf() * 0.5), 0.7), Vector3(0, 0.9, 0.5))
		_bits.append([b, d, 0.0])
	for i in range(_bits.size() - 1, -1, -1):
		var e: Array = _bits[i]
		e[2] += delta * 2.6
		if e[2] >= 1.0:
			e[0].queue_free()
			_bits.remove_at(i)
			continue
		e[0].position = e[1] * (0.5 + e[2] * (radius - 0.5)) + Vector3.UP * (0.9 - e[2] * 0.4)
		e[0].scale = Vector3.ONE * (0.15 + sin(e[2] * PI) * 0.55)
