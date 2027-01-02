extends Node3D
## A themed enemy's projectile. Moves in metres per second.

const Fx := preload("res://scripts/render/foes/foe_fx.gd")
const Kit := preload("res://scripts/render/foes/shot_kit.gd")
const Glow := preload("res://scripts/render/test_shot_fx.gd")
const LANDS := {"can": "foe-can", "needle": "foe-glass", "syringe": "foe-glass", "goo": "foe-splat", "arrow": "foe-thunk", "rivet": "foe-thunk", "star": "foe-thunk"}
const SOUNDS := {"can": "foe-throw", "needle": "foe-needle", "rivet": "foe-rivet", "arrow": "foe-arrow", "card": "foe-card",
	"chip": "foe-chip", "coin": "foe-coin", "star": "foe-star", "sign": "foe-throw", "dice": "foe-dice",
	"syringe": "foe-needle", "missile": "foe-missile", "wave": "foe-wave", "bit": "foe-bit"}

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
## Regular enemies' shots and the Chief Surgeon's syringes use the richer look.
var _rich := false
var _tails: Array[MeshInstance3D] = []
var _flown := 0.0
var _tint := Color.WHITE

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
	_rich = (not grand and wide == 0.0 and not look in ["sign", "dice", "wave"]) or look == "syringe"
	if _rich:
		_dress(r)
		return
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
			var Combat := preload("res://scripts/render/combat_mesh.gd")
			var w := Combat.drawn(Combat.arc(1.7), Combat.solid(colour, colour.lerp(Color.WHITE, 0.7)))
			w.scale = Vector3(wide * 0.86, 1.15, wide * 0.86)
			w.position = Vector3(0, 0, 0.15)
			add_child(w)
			var edge := Combat.drawn(Combat.arc(1.7), Combat.solid(colour.lerp(Color.WHITE, 0.55), Color.WHITE))
			edge.scale = Vector3(0.92, 0.38, 0.92)
			w.add_child(edge)
			if Fx.Bits.Graphics.full_effects:
				var shell := Combat.drawn(Combat.arc(1.45), Combat.husk(colour, colour.lerp(Color.WHITE, 0.35)))
				shell.scale = Vector3(1.04, 0.62, 1.04)
				w.add_child(shell)
				var trail := Combat.drawn(Combat.arc(1.35), Combat.solid(colour.darkened(0.15), colour.lerp(Color.WHITE, 0.45)))
				trail.scale = Vector3(wide * 0.7, 0.85, wide * 0.7)
				trail.position = Vector3(0, 0.04, -0.85)
				add_child(trail)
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

func _dress(r: float) -> void:
	_tint = colour
	var tail := clampf(speed * 0.2, 1.2, 3.5)
	match look:
		"can":
			Kit.make(_spin, "can", colour, 1.25)
			_spin.rotation.z = 0.5
			_tail(Glow.RIBBON, colour, 0.6, tail * 0.8)
		"needle", "syringe":
			Kit.make(_spin, "needle", colour, 1.35 if look == "syringe" else 1.05)
			_tail(Glow.RIBBON, colour, 0.7 if look == "syringe" else 0.55, tail * 1.2, -0.4)
		"capsule":
			Kit.make(_spin, "capsule", colour, 1.3)
			_tail(Glow.HELIX, colour, 0.6, tail)
		"rivet":
			Kit.make(_spin, "rivet", colour, 1.2)
			_tail(Glow.FLAME, colour, 0.6, tail * 1.2, -0.3)
		"arrow":
			Kit.make(_spin, "arrow", colour, 1.2)
			Glow.glow(self, Glow.PLASMA, colour, 0.9, Vector3(0, 0, 1.1))
			_tail(Glow.HELIX, colour, 0.9, 5.0, 0.6)
			_tail(Glow.RIBBON, colour, 0.6, 4.0, -0.8)
		"card":
			Kit.make(_spin, "card", colour, 1.15)
			_tail(Glow.RIBBON, colour, 0.8, tail)
		"chip", "coin":
			if look == "coin":
				_tint = Color("ffc840")
			var face := Kit.make(_spin, look, _tint, 1.0)
			face.rotation.x = 0.9
			_tail(Glow.RIBBON, _tint, 0.55, tail * 0.7, -0.1)
		"star":
			Kit.make(_spin, "star", colour, 1.1)
			Glow.glow(self, Glow.WHIRL, colour, 1.2, Vector3(0, -0.04, 0))
			_tail(Glow.RIBBON, colour, 0.7, tail)
		"missile":
			Kit.make(_spin, "missile", colour, 1.1)
			Glow.glow(self, Glow.PLASMA, Color("ffb040"), 0.7, Vector3(0, 0, -0.6))
			_tail(Glow.FLAME, Color("ffb040"), 0.6, 2.2, -0.5)
		"bit":
			Kit.make(_spin, "bit", colour, 1.15)
			_tail(Glow.DATA, colour, 0.6, tail * 1.2, -0.15)
		"goo":
			Glow.glow(self, Glow.GOO, colour, r * 2.4)
			_tail(Glow.FLAME, colour, r * 1.3, tail * 0.8)
		"neon":
			Glow.glow(self, Glow.NEON, colour, r * 2.6)
			_tail(Glow.RIBBON, colour, r * 1.5, tail * 1.2)
		"wisp":
			Glow.glow(self, Glow.PLASMA, colour, r * 2.8)
			_tail(Glow.HELIX, colour, r * 2.0, tail * 1.8)
		_:
			Glow.glow(self, Glow.PLASMA, colour, r * 2.8)
			_tail(Glow.FLAME, colour, r * 1.3, tail + r)
	if Fx.Bits.Graphics.full_effects:
		Glow.glow(self, Glow.POOL, _tint, 1.3, Vector3(0, 0.08 - Fx.FLY, 0), 0.7)

func _tail(kind: int, c: Color, w: float, l: float, z := 0.0) -> void:
	var q := Glow.trail(self, kind, c, w, l, z)
	Glow.grow(q, 0.0)
	_tails.append(q)

## Motion and loose bits of a rich shot in flight.
func _fly(delta: float, step: float) -> void:
	_flown += step
	for q in _tails:
		Glow.grow(q, _flown)
	match look:
		"can", "capsule":
			_spin.rotate_object_local(Vector3.RIGHT, delta * 11.0)
		"needle", "syringe", "rivet", "arrow", "missile":
			_spin.rotation.z += delta * (14.0 if look in ["rivet", "arrow"] else 6.0)
		"card", "star":
			_spin.rotation.y += delta * 18.0
		"coin", "chip":
			_spin.rotation.y += delta * 10.0
		"bit":
			_spin.rotate_object_local(Vector3(0.6, 0.8, 0), delta * 8.0)
	_tick -= delta
	if _tick > 0.0:
		return
	_tick = 0.08 if Fx.Bits.Graphics.full_effects else 0.2
	var host := get_parent()
	var at := global_position - dir * 0.3
	var off := Vector3(randf_range(-1, 1), randf_range(-0.5, 1), randf_range(-1, 1))
	var pool = Fx.Bits.pool(host)
	match look:
		"missile":
			_tick *= 0.6
			Fx.puff(host, global_position - dir * 0.7, Vector3.UP * 0.5, Color(0.55, 0.55, 0.58), 0.45, 0.5, 0.6)
		"rivet":
			pool.emit(Fx.Bits.SPARK, at, -dir * 3.0 + off * 3.0, 0.25, 0.07, _tint, 10.0, 2.0)
		"needle", "syringe", "goo":
			pool.emit(Fx.Bits.CHUNK, at, off * 0.8, 0.4, 0.12, _tint, 12.0, 1.0)
		"bit":
			pool.emit(Fx.Bits.CHUNK, at + off * 0.15, Vector3.ZERO, 0.25, 0.13, _tint, 0.0, 0.0)
		"can":
			pool.emit(Fx.Bits.MOTE, at, off, 0.3, 0.16, Color(1, 1, 1), -2.0, 1.0)
		"capsule":
			pool.emit(Fx.Bits.PLUS, at, off * 0.6, 0.35, 0.18, _tint, 0.0, 1.0)
		_:
			pool.emit(Fx.Bits.MOTE, at, off * 0.8, 0.35, 0.2, _tint, 0.0, 2.0)

## What a rich shot leaves where it ends.
func _shatter() -> void:
	var host := get_parent()
	var at := global_position
	if _age > life:
		Glow.fizzle(host, at, dir, _tint)
		return
	var cols: Array[Color] = [_tint.lerp(Color.WHITE, 0.8), _tint]
	Glow.sparks(host, at, dir, cols, 1.5 if look == "arrow" else 1.1)
	match look:
		"can":
			Fx.chunks(host, at, _tint, 4, 4.0, 0.18)
			Fx.chunks(host, at, Color(0.8, 0.82, 0.85), 2, 4.0, 0.14)
		"needle", "syringe", "goo":
			Fx.chunks(host, at, _tint, 5, 4.0, 0.16)
			if look != "goo":
				Fx.chunks(host, at, Color(0.85, 0.95, 1.0), 3, 4.0, 0.12)
		"card":
			Fx.chunks(host, at, Color(0.95, 0.93, 0.9), 4, 4.0, 0.18)
		"coin", "chip", "bit":
			Fx.chunks(host, at, _tint, 4, 4.0, 0.16)
		"arrow", "rivet", "star":
			Fx.spray(host, at, _tint, 8 if look == "arrow" else 4, 9.0, -dir)
		"capsule":
			Fx.rise(host, at, _tint, 0.4, 3, 3.0, Fx.Bits.PLUS)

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
	if _rich:
		_fly(delta, step.length())
	elif look == "missile":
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
		if touch and Fx.hurt(_player, damage, dir, thrower if thrower != null else (self if grand else null)):
			_hit = true
			if slow > 0.0:
				_player.slow(slow, 1.5)
			if not pierce and back_after == 0.0:
				_end()
				return
	if _age > life:
		_end()

func _end() -> void:
	if _rich:
		_shatter()
	else:
		Fx.sparks(get_parent(), global_position, colour, -dir)
	if radius >= 0.5 or (look == "missile" and grand):
		Fx.sound(get_parent(), "blast-small", false, -10.0, 0.15)
	elif _age <= life:
		Fx.sound(get_parent(), LANDS.get(look, "foe-fizz"), false, -14.0, 0.15)
	if radius >= 0.5 or (look == "missile" and grand):
		var k := maxf(radius * 2.0, 1.0)
		Fx.blast(get_parent(), global_position, colour, k * 2.4, 0.3)
		Fx.shock(get_parent(), global_position, colour, k * 1.3, 0.3)
		Fx.spray(get_parent(), global_position, colour, 8, 9.0)
	if on_end.is_valid():
		on_end.call(global_position)
	set_physics_process(false)
	queue_free()
