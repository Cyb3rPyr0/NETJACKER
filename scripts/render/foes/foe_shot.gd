extends Node3D
## A themed enemy's projectile. Moves in metres per second.

const Fx := preload("res://scripts/render/foes/foe_fx.gd")
const SOUNDS := {"can": "foe-throw", "needle": "foe-needle", "rivet": "foe-rivet", "arrow": "foe-arrow", "card": "foe-card",
	"chip": "foe-chip", "coin": "foe-coin", "star": "foe-star", "sign": "foe-throw", "dice": "foe-dice",
	"missile": "foe-missile", "wave": "foe-wave", "bit": "foe-bit"}

var dir := Vector3.BACK
var speed := 7.0
var life := 3.0
var damage := 1
var radius := 0.2
var colour := Color(1, 0.4, 0.2)
var look := "orb"
var bounce := 0
var home := 0.0
var home_for := 2.5
var curve := 0.0
var accel := 0.0
var back_after := 0.0
var thrower: Node3D
var slow := 0.0
var pierce := false
var through := false
var on_end: Callable
var wide := 0.0
var grand := false
var _tick := 0.0

var _age := 0.0
var _player: Node3D
var _spin: Node3D
var _hit := false

static func fire(host: Node, at: Vector3, way: Vector3, opts: Dictionary) -> Node3D:
	var s = load("res://scripts/render/foes/foe_shot.gd").new()
	for k in opts:
		s.set(k, opts[k])
	s.dir = Fx.flat(way).normalized()
	Fx.add(host, s, Vector3(at.x, Fx.FLY, at.z))
	s.rotation.y = Fx.yaw(s.dir)
	s._build()
	return s

func _build() -> void:
	_player = get_tree().get_first_node_in_group("player")
	Fx.sound(get_parent(), SOUNDS.get(look, "foe-shot-heavy" if radius >= 0.4 else "foe-shot"), grand, -12.0, 0.12 if look in ["chip", "missile"] else 0.09)
	if radius < 0.4 and wide == 0.0 and back_after == 0.0:
		add_to_group("enemy_shot")
	var r := radius * 2.0
	var core := colour.lerp(Color.WHITE, 0.7)
	_spin = Node3D.new()
	add_child(_spin)
	var tail := 1.6 if grand else 1.1
	match look:
		"can":
			Fx.bit(_spin, "cyl", Vector3(0.24, 0.38, 0.24), colour)
			Fx.bit(_spin, "cyl", Vector3(0.25, 0.1, 0.25), Color.WHITE)
			Fx.glow(self, Fx.HALO, colour, 1.1)
		"needle", "rivet":
			Fx.bit(self, "box", Vector3(0.1, 0.1, 0.7), core)
			Fx.bit(self, "box", Vector3(0.2, 0.2, 0.35), colour, Vector3(0, 0, -0.2))
			_trail(colour, 0.35, tail)
		"arrow":
			Fx.bit(self, "box", Vector3(0.08, 0.08, 1.6), core)
			var tip := Fx.bit(self, "cone", Vector3(0.4, 0.5, 0.4), colour, Vector3(0, 0, 0.9))
			tip.rotation.x = PI / 2
			Fx.glow(self, Fx.FLARE, colour, 1.2, Vector3(0, 0, 0.9))
			_trail(colour, 0.5, 4.0)
		"card":
			Fx.bit(_spin, "box", Vector3(0.36, 0.04, 0.5), Color("f4f0e8"))
			Fx.bit(_spin, "box", Vector3(0.18, 0.06, 0.24), colour)
			_trail(colour, 0.4, tail * 0.8)
		"chip", "coin":
			var c := Color("ffc840") if look == "coin" else colour
			Fx.bit(_spin, "cyl", Vector3(0.46, 0.1, 0.46), c)
			Fx.bit(_spin, "box", Vector3(0.5, 0.12, 0.1), Color.WHITE)
			Fx.glow(self, Fx.HALO, c, 1.1, Vector3.ZERO, true, 0.7)
		"star":
			for i in 2:
				Fx.bit(_spin, "box", Vector3(0.7, 0.05, 0.14), core).rotation.y = i * PI / 2
			Fx.bit(_spin, "cyl", Vector3(0.3, 0.08, 0.3), colour)
			_trail(colour, 0.4, tail)
		"sign":
			Fx.bit(_spin, "box", Vector3(r * 1.3, 0.25, r * 0.6), Color("2a2838"), Vector3.ZERO, false)
			Fx.bit(_spin, "box", Vector3(r * 1.36, 0.12, r * 0.66), colour)
			Fx.bit(_spin, "box", Vector3(r * 0.9, 0.3, 0.14), core)
			for x in [-0.35, 0.35]:
				Fx.bit(_spin, "box", Vector3(0.14, 0.3, r * 0.4), core, Vector3(x * r, 0, 0))
			Fx.wave(self, Fx.WHIRL, colour, r * 1.1, Vector3(0, -0.1, 0), true)
			Fx.glow(self, Fx.HALO, colour, r * 2.6, Vector3.ZERO, true, 0.6)
			_trail(colour, r, 3.5)
		"dice":
			Fx.bit(_spin, "box", Vector3.ONE * r * 0.85, Color("f0ece4"), Vector3.ZERO, false)
			for a in [Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1)]:
				Fx.bit(_spin, "box", Vector3.ONE * r * 0.3 + a * r * 0.6, colour)
			Fx.glow(self, Fx.HALO, colour, r * 2.6, Vector3.ZERO, true, 0.7)
			_trail(colour, r, 3.5)
		"missile":
			var k := clampf(radius / 0.3, 1.0, 2.6)
			_spin.scale = Vector3.ONE * k
			Fx.bit(_spin, "cyl", Vector3(0.24, 0.7, 0.24), Color("c0c4c8"), Vector3.ZERO, false).rotation.x = PI / 2
			Fx.bit(_spin, "cone", Vector3(0.26, 0.3, 0.26), colour, Vector3(0, 0, 0.5)).rotation.x = PI / 2
			Fx.bit(_spin, "cyl", Vector3(0.26, 0.1, 0.26), colour, Vector3(0, 0, 0.1)).rotation.x = PI / 2
			for i in 2:
				Fx.bit(_spin, "box", Vector3(0.6, 0.04, 0.2), colour, Vector3(0, 0, -0.28)).rotation.z = i * PI / 2
			Fx.glow(_spin, Fx.ORB, Color("ffb040"), 0.6, Vector3(0, 0, -0.5))
			_trail(Color("ffb040"), 0.45 * k, 2.5 * k, -0.4 * k)
		"wave":
			var w := Fx.drawn(self, "plane", Fx.paint(Fx.WAVE, Fx.CRESCENT, colour, true), Vector3(wide * 2.2, 1, 2.8), Vector3(0, 0, -0.6))
			w.extra_cull_margin = 2.0
			Fx.drawn(self, "plane", Fx.paint(Fx.WAVE, Fx.CRESCENT, colour, true), Vector3(wide * 1.8, 1, 2.0), Vector3(0, 0.05, -1.9))
		"bit":
			Fx.bit(_spin, "box", Vector3.ONE * r * 0.8, colour)
			Fx.bit(_spin, "box", Vector3.ONE * r * 0.5 + Vector3(0, r * 0.4, 0), core)
			Fx.glow(self, Fx.HALO, colour, r * 3.0)
			_trail(colour, r, tail)
		_:
			Fx.glow(self, Fx.ORB, colour, r * 2.6)
			_trail(colour, r * 1.1, tail + r * 2.0)
	if grand and radius >= 0.5:
		Fx.wave(self, Fx.POOL, colour, radius * 2.5, Vector3(0, 0.1 - Fx.FLY, 0), true, 0.6)

func _trail(c: Color, w: float, l: float, z := 0.0) -> void:
	Fx.beam(self, Fx.STREAK, c, w, l, Vector3(0, 0, z - l), true)

func _physics_process(delta: float) -> void:
	_age += delta
	speed = maxf(speed + accel * delta, 1.0)
	var returning := back_after > 0.0 and _age > back_after
	if returning:
		if not is_instance_valid(thrower):
			queue_free()
			return
		var to := Fx.flat(thrower.global_position - global_position)
		if to.length() < 1.2:
			queue_free()
			return
		dir = Fx.way(rotate_toward(Fx.yaw(dir), Fx.yaw(to), 5.0 * delta))
		_hit = _hit and _age < back_after + 0.5
	elif home > 0.0 and _age < home_for and _player != null:
		dir = Fx.way(rotate_toward(Fx.yaw(dir), Fx.yaw(_player.global_position - global_position), home * delta))
	if curve != 0.0:
		dir = dir.rotated(Vector3.UP, curve * delta)
	var step := dir * speed * delta
	if not through and not returning:
		var hit := Fx.wall(self, global_position, global_position + step + dir * radius * 0.5)
		if not hit.is_empty():
			if back_after > 0.0:
				back_after = maxf(_age - 0.01, 0.01)
			elif bounce > 0:
				bounce -= 1
				var n := Fx.flat(hit.normal).normalized()
				dir = dir.bounce(n).normalized()
				step = Vector3.ZERO
				Fx.sparks(get_parent(), global_position, colour, dir)
				Fx.sound(get_parent(), "foe-dice" if look == "dice" else "bounce", grand, -12.0, 0.15)
				if radius >= 0.5:
					Fx.flash(get_parent(), global_position, colour, 3.5, 0.2)
					Fx.spray(get_parent(), global_position, colour, 12, 10.0, dir)
					Fx.jolt(self, 0.06)
			else:
				_end()
				return
	global_position += step
	rotation.y = Fx.yaw(dir)
	if look == "missile":
		_tick -= delta
		if _tick <= 0.0:
			_tick = 0.05 if Fx.Bits.Graphics.full_effects else 0.1
			var k := _spin.scale.x
			Fx.puff(get_parent(), global_position - dir * 0.6 * k, Vector3.UP * 0.5, Color(0.55, 0.55, 0.58), 0.45 * k, 0.5, 0.6)
	elif look == "wave":
		Fx.mote(get_parent(), global_position + dir.cross(Vector3.UP) * randf_range(-wide, wide), -dir * 6.0, colour, 0.25, 0.1, Fx.Bits.SPARK)
	elif look == "dice" or look == "can":
		_spin.rotation.x += delta * 9.0
	else:
		_spin.rotation.y += delta * 14.0
	if _player != null and not _hit:
		var off := Fx.flat(_player.global_position - global_position)
		var bulk := Fx.bulk(_player)
		var touch := off.length() < radius + 0.3 + bulk
		if wide > 0.0:
			var l := off.rotated(Vector3.UP, -rotation.y)
			touch = absf(l.x) < wide + bulk and absf(l.z + (l.x / wide) * (l.x / wide) * 0.9) < 0.5 + bulk
		if touch and Fx.hurt(_player, damage, dir):
			_hit = true
			if slow > 0.0:
				_player.slow(slow, 1.5)
			if not pierce and back_after == 0.0:
				_end()
				return
	if _age > life:
		_end()

func _end() -> void:
	Fx.sparks(get_parent(), global_position, colour, -dir)
	if radius >= 0.5 or (look == "missile" and grand):
		Fx.sound(get_parent(), "blast-small", false, -10.0, 0.15)
	elif _age <= life:
		Fx.sound(get_parent(), "foe-fizz", false, -14.0, 0.15)
	if radius >= 0.5 or (look == "missile" and grand):
		var k := maxf(radius * 2.0, 1.0)
		Fx.blast(get_parent(), global_position, colour, k * 2.4, 0.3)
		Fx.shock(get_parent(), global_position, colour, k * 1.3, 0.3)
		Fx.spray(get_parent(), global_position, colour, 8, 9.0)
	if on_end.is_valid():
		on_end.call(global_position)
	set_physics_process(false)
	queue_free()
