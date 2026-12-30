extends Node3D
## A themed enemy's projectile. Moves in metres per second.

const Fx := preload("res://scripts/render/foes/foe_fx.gd")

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
	if radius < 0.4 and wide == 0.0 and back_after == 0.0:
		add_to_group("enemy_shot")
	var r := radius * 2.0
	var core := colour.lerp(Color.WHITE, 0.7)
	_spin = Node3D.new()
	add_child(_spin)
	match look:
		"can":
			Fx.bit(_spin, "cyl", Vector3(0.24, 0.38, 0.24), colour)
			Fx.bit(_spin, "cyl", Vector3(0.25, 0.1, 0.25), Color.WHITE)
		"needle", "rivet":
			Fx.bit(self, "box", Vector3(0.1, 0.1, 0.7), core)
			Fx.bit(self, "box", Vector3(0.2, 0.2, 0.35), colour, Vector3(0, 0, -0.2))
		"arrow":
			Fx.bit(self, "box", Vector3(0.08, 0.08, 1.6), core)
			Fx.bit(self, "box", Vector3(0.24, 0.16, 1.3), Color(colour, 0.6), Vector3(0, 0, -0.2))
			var tip := Fx.bit(self, "cone", Vector3(0.4, 0.5, 0.4), colour, Vector3(0, 0, 0.9))
			tip.rotation.x = PI / 2
		"card":
			Fx.bit(_spin, "box", Vector3(0.36, 0.04, 0.5), Color("f4f0e8"))
			Fx.bit(_spin, "box", Vector3(0.18, 0.06, 0.24), colour)
		"chip", "coin":
			var c := Color("ffc840") if look == "coin" else colour
			Fx.bit(_spin, "cyl", Vector3(0.46, 0.1, 0.46), c)
			Fx.bit(_spin, "box", Vector3(0.5, 0.12, 0.1), Color.WHITE)
		"star":
			for i in 2:
				Fx.bit(_spin, "box", Vector3(0.7, 0.05, 0.14), core).rotation.y = i * PI / 2
			Fx.bit(_spin, "cyl", Vector3(0.3, 0.08, 0.3), colour)
		"sign":
			Fx.bit(_spin, "box", Vector3(r * 1.3, 0.25, r * 0.6), Color("2a2838"), Vector3.ZERO, false)
			Fx.bit(_spin, "box", Vector3(r * 1.36, 0.12, r * 0.66), colour)
			Fx.bit(_spin, "box", Vector3(r * 0.9, 0.3, 0.14), core)
		"dice":
			Fx.bit(_spin, "box", Vector3.ONE * r * 0.85, Color("f0ece4"), Vector3.ZERO, false)
			for a in [Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1)]:
				Fx.bit(_spin, "box", Vector3.ONE * r * 0.3 + a * r * 0.6, colour)
		"missile":
			Fx.bit(self, "cyl", Vector3(0.24, 0.7, 0.24), Color("c0c4c8"), Vector3.ZERO, false).rotation.x = PI / 2
			Fx.bit(self, "cone", Vector3(0.26, 0.3, 0.26), colour, Vector3(0, 0, 0.5)).rotation.x = PI / 2
			Fx.bit(self, "ball", Vector3(0.3, 0.3, 0.6), Color("ffb040"), Vector3(0, 0, -0.6))
		"wave":
			for i in 9:
				var a := (i - 4) / 4.0
				var b := Fx.bit(self, "box", Vector3(wide * 0.3, 0.12, 0.5 - absf(a) * 0.3), colour, Vector3(a * wide, 0, -a * a * 0.9))
				b.rotation.y = a * 0.8
				Fx.bit(self, "box", Vector3(wide * 0.28, 0.16, 0.14), core, Vector3(a * wide, 0, 0.1 - a * a * 0.9)).rotation.y = a * 0.8
		"bit":
			Fx.bit(_spin, "box", Vector3.ONE * r * 0.8, colour)
			Fx.bit(_spin, "box", Vector3.ONE * r * 0.5 + Vector3(0, r * 0.4, 0), core)
		_:
			Fx.bit(self, "ball", Vector3.ONE * r * 0.7, core)
			Fx.bit(self, "ball", Vector3.ONE * r * 1.2, Color(colour, 0.6))
			Fx.bit(self, "ball", Vector3(r * 0.6, r * 0.6, r * 2.2), Color(colour, 0.35), Vector3(0, 0, -r))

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
			else:
				_end()
				return
	global_position += step
	rotation.y = Fx.yaw(dir)
	if look == "dice" or look == "can":
		_spin.rotation.x += delta * 9.0
	else:
		_spin.rotation.y += delta * 14.0
	if _player != null and not _hit:
		var off := Fx.flat(_player.global_position - global_position)
		var touch := off.length() < radius + 0.3
		if wide > 0.0:
			var l := off.rotated(Vector3.UP, -rotation.y)
			touch = absf(l.x) < wide and absf(l.z + (l.x / wide) * (l.x / wide) * 0.9) < 0.5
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
	if on_end.is_valid():
		on_end.call(global_position)
	set_physics_process(false)
	queue_free()
