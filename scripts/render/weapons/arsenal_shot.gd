extends Node3D
## Solid and special shots of the wider arsenal and the vending machine's snacks.
## Moves in metres. The node stays on the flight line and `_look` carries the drawing.

const K := preload("res://scripts/render/weapons/arsenal_kit.gd")
const Fx := K.Fx
const Kit := preload("res://scripts/render/foes/shot_kit.gd")
const Glow := preload("res://scripts/render/test_shot_fx.gd")

## Snack: model, the colour of its effect, trail.
const SNACKS := {
	"soda": ["snack_can", Color(0.15, 0.4, 1.0), Glow.RIBBON], # knockback
	"crisps": ["crisps", Color(1.0, 0.4, 0.05), Glow.RIBBON], # burn
	"bar": ["bar", Color(1.0, 0.1, 0.12), Glow.RIBBON], # heavy hit
	"gum": ["gum", Color(1.0, 0.3, 0.85), Glow.RIBBON], # slow
	"ice": ["ice_pop", Color(0.5, 0.92, 1.0), Glow.HELIX], # freeze
	"donut": ["donut", Color(0.25, 1.0, 0.35), Glow.HELIX], # heal
	"energy": ["snack_can", Color(1.0, 0.88, 0.1), Glow.HELIX], # speed and ammo
}
const SNACK_SIZE := 1.6
const LOOKS := {
	"grenade": ["grenade", 1.5, Color(1.0, 0.6, 0.2)],
	"rocket": ["missile", 1.3, Color(1.0, 0.5, 0.15)],
	"disc": ["saw", 0.38, Color(1.0, 0.3, 0.3)],
	"bolt": ["arrow", 0.7, Color(0.6, 0.95, 0.3)],
	"plasma": ["", 1.0, Color(1.0, 0.3, 0.85)],
	"harpoon": ["harpoon", 1.0, Color(0.2, 0.9, 0.8)],
	"toast": ["toast", 1.4, Color(1.0, 0.5, 0.1)],
	"chakram": ["chakram", 1.1, Color(0.35, 0.95, 0.5)],
	"ion": ["", 1.0, Color(0.35, 0.55, 1.0)],
	"emp": ["grenade", 1.2, Color(0.3, 0.9, 0.85)],
}

var kind := ""
var snack := ""
var dir := Vector3.BACK
var speed := 15.0
var reach := 15.0
var damage := 1.0
var push := 0.0
var radius := 0.2
var blast := 2.5
var pierce := 0
var bounces := 0
var homing := false
var owner_body: Node3D
var target: Node3D
var lift := 0.0
var colour := Color.WHITE
## Seconds an EMP blast stuns. Zero leaves the blast as damage only.
var stun := 0.0
## Lobbed shots land here.
var goal := Vector3.ZERO

var _look: Node3D
var _model: Node3D
var _tail: MeshInstance3D
var _rope: MeshInstance3D
var _flown := 0.0
var _age := 0.0
var _tick := 0.0
var _struck: Array = []
var _start := Vector3.ZERO
var _flight := 0.5
var _state := "fly"
var _held: Node3D
var _carry := 0.0
var _done := false
var _span := 5.0
var _sway := 0.0

static func fire(host: Node, what: String, at: Vector3, way: Vector3, o: Dictionary) -> Node3D:
	var s = load("res://scripts/render/weapons/arsenal_shot.gd").new()
	s.kind = what
	s.dir = Fx.flat(way).normalized()
	for k in o:
		s.set(k, o[k])
	s.add_to_group(Fx.LEFTOVER)
	host.add_child(s)
	s.global_position = K.up(at)
	s._start = s.global_position
	s._build()
	return s

static func warm(stage: Node3D) -> void:
	Kit.make(stage, "grenade", Color.ORANGE, 1.0, Vector3.UP)

func _build() -> void:
	_look = Node3D.new()
	add_child(_look)
	_look.position.y = lift
	rotation.y = Fx.yaw(dir)
	var look: Array = LOOKS.get(kind, ["", 1.0, Color.WHITE])
	if kind == "snack":
		look = [SNACKS[snack][0], SNACK_SIZE, SNACKS[snack][1]]
	colour = look[2] if kind == "snack" else Glow.Paint.shot(look[2])
	if look[0] != "":
		_model = Kit.make(_look, look[0], colour, look[1])
	match kind:
		"rocket":
			_tail = Glow.trail(_look, Glow.FLAME, colour, 0.8, 2.2, -0.5)
		"plasma", "ion":
			_model = Node3D.new()
			_look.add_child(_model)
			Glow.glow(_model, Glow.PLASMA, colour, 2.6)
			Fx.glow(_model, Fx.HALO, colour, 3.2)
			Fx.bit(_model, "ball", Vector3.ONE * 0.6, colour.lightened(0.8) if Glow.Paint.dyed() else Color(1.0, 0.85, 1.0))
			_tail = Glow.trail(_look, Glow.HELIX, colour, 1.4, 3.0)
		"snack":
			if K.alive(target):
				_span = maxf(K.off(_start, target.global_position).length(), 1.5)
			_sway = (1.0 if randf() < 0.5 else -1.0) * clampf(_span * 0.12, 0.2, 0.8)
			_model.scale = Vector3.ONE * 0.6
			Fx.glow(_look, Fx.HALO, colour, 1.7)
			_tail = Glow.trail(_look, SNACKS[snack][2], colour, 0.7 if SNACKS[snack][2] == Glow.HELIX else 1.0, 3.0)
		"toast":
			_tail = Glow.trail(_look, Glow.FLAME, colour, 0.7, 1.8)
		"grenade", "emp":
			_flight = clampf(K.off(_start, goal).length() / speed, 0.3, 0.9)
			Glow.glow(_look, Glow.PLASMA, colour, 0.9)
		"harpoon":
			_rope = Fx.beam(self, Fx.TETHER, Glow.Paint.shot(Color(0.85, 0.7, 0.4)), 0.4, 1.0, Vector3.ZERO, true)
			_rope.top_level = true
			_rope.visible = false
		_:
			_tail = Glow.trail(_look, Glow.RIBBON, colour, 0.6 if kind in ["disc", "chakram"] else 0.4, 2.0)
	if _tail != null:
		Glow.grow(_tail, 0.0)

func _end() -> void:
	_done = true
	queue_free()

func _physics_process(delta: float) -> void:
	if _done:
		return
	_age += delta
	_tick -= delta
	match _state:
		"fly":
			if kind == "grenade" or kind == "emp":
				_lob()
			else:
				_fly(delta)
		"back":
			_return(delta)
		"carry":
			_drag(delta)
		"stuck":
			_carry -= delta
			if _carry <= 0.0:
				_end()
	if _rope != null and not _done:
		if is_instance_valid(owner_body):
			Fx.lay(_rope, K.up(owner_body.global_position, 1.1), _look.global_position, 0.45)

func _lob() -> void:
	var t := minf(_age / _flight, 1.0)
	global_position = _start.lerp(K.up(goal), t)
	_look.position.y = lerpf(lift, -0.5, t) + sin(t * PI) * (1.5 + _flight * 2.0)
	_model.rotation.x += 0.25
	if _tick <= 0.0:
		_tick = 0.05
		Fx.puff(get_parent(), _look.global_position, Vector3.ZERO, Color(0.6, 0.6, 0.62), 0.35, 0.35, 0.5)
	if t >= 1.0:
		_explode()

func _explode() -> void:
	K.blast(get_parent(), self, global_position, blast, damage, push, colour)
	if stun > 0.0:
		for n in K.near(K.foes(self), global_position, blast):
			var s = K.status(n)
			if s != null:
				s.stun(stun, colour)
	_end()

func _steer(delta: float) -> void:
	if not K.alive(target):
		target = K.aimed(K.foes(self), global_position, dir, 12.0, 0.8) if homing else null
	if target != null:
		var want := K.off(global_position, target.global_position)
		if want.length() > 0.1:
			dir = Fx.way(rotate_toward(Fx.yaw(dir), Fx.yaw(want), (9.0 if kind == "snack" else 4.0) * delta))

func _fly(delta: float) -> void:
	if homing or kind == "snack":
		_steer(delta)
	if kind == "rocket":
		speed = minf(speed + 10.0 * delta, 20.0)
	elif kind == "snack":
		# Bursts out, hangs at the top of its arc, then slams down.
		speed = lerpf(26.0, 11.0, clampf(_age / 0.12, 0.0, 1.0)) + maxf(_flown / _span - 0.55, 0.0) * 30.0
	var step := speed * delta
	var from := global_position
	var w := K.wall(self, from, from + dir * (step + radius))
	if not w.is_empty():
		step = maxf(K.off(from, w.position).length() - radius, 0.0)
	_move(step, delta)
	if kind == "plasma":
		_zap()
	else:
		for n in K.along(K.foes(self), from, dir, step, radius):
			if n in _struck:
				continue
			_struck.append(n)
			if _strike(n):
				return
		if kind in ["disc", "chakram"]:
			K.pop_shots(self, global_position, 0.6, colour)
	if not w.is_empty():
		_meet(w)
	elif _flown >= reach:
		match kind:
			"rocket": _explode()
			"chakram", "harpoon": _turn_back()
			"plasma": _fizzle()
			_:
				Glow.fizzle(get_parent(), _look.global_position, dir, colour)
				_end()

func _move(step: float, delta: float) -> void:
	global_position += dir * step
	_flown += step
	lift = move_toward(lift, 0.15, delta * 1.2)
	_look.position.y = lift
	rotation.y = Fx.yaw(dir)
	if _tail != null:
		Glow.grow(_tail, _flown)
	match kind:
		"disc", "chakram", "toast":
			_model.rotation.y += delta * 25.0
		"snack":
			_tumble(delta)
		"plasma":
			_model.scale = Vector3.ONE * (1.0 + sin(_age * 20.0) * 0.08)
	if _tick <= 0.0 and kind in ["rocket", "toast"]:
		_tick = 0.05 if Fx.Bits.Graphics.full_effects else 0.1
		if kind == "rocket":
			Fx.puff(get_parent(), _look.global_position - dir * 0.7, Vector3.UP * 0.5, Color(0.6, 0.6, 0.62), 0.6, 0.6, 0.6)
		else:
			Fx.mote(get_parent(), _look.global_position, Vector3.UP * 2.0, colour, 0.35, 0.4)

func _tumble(delta: float) -> void:
	var t := clampf(_flown / _span, 0.0, 1.0)
	var arc := sin(t * PI)
	var was := _look.position
	_look.position = Vector3(_sway * arc, lift + arc * clampf(_span * 0.3, 0.6, 1.8), 0.0)
	var pop := clampf(_age / 0.12, 0.0, 1.0)
	_model.scale = Vector3.ONE * lerpf(0.6, SNACK_SIZE, pop) * (1.0 + 0.15 * arc)
	_model.rotation += Vector3(22.0, 9.0, 5.0) * delta
	# Lean the trail along the arc.
	var climb := (_look.position.y - was.y) / maxf(speed * delta, 0.001)
	_tail.rotation.x = -atan(climb)
	if _tick <= 0.0:
		_tick = 0.03 if Fx.Bits.Graphics.full_effects else 0.07
		var at := _look.global_position
		var v := Vector3(randf_range(-1.5, 1.5), randf_range(-0.5, 1.5), randf_range(-1.5, 1.5)) - dir * 2.0
		Fx.mote(get_parent(), at, v, colour, 0.35, 0.45, Fx.Bits.PLUS if snack == "donut" else Fx.Bits.MOTE)
		Fx.mote(get_parent(), at, v * 3.0, colour.lerp(Color.WHITE, 0.5), 0.25, 0.12, Fx.Bits.SPARK)

func _spark(n: Node3D) -> void:
	Fx.sparks(get_parent(), _look.global_position, colour, dir)

## True when the shot is spent or busy.
func _strike(n: Node3D) -> bool:
	var host := get_parent()
	match kind:
		"rocket":
			_explode()
			return true
		"disc", "chakram":
			K.hit(n, damage, dir, push)
			_spark(n)
			Fx.Sfx.cue(host, "hit-disc" if kind == "disc" else "hit-blade", -8.0, 1.0 if kind == "disc" else 1.2, 0.1, 0.06)
			return false
		"bolt":
			_spark(n)
			Fx.Sfx.cue(host, "hit-bolt", -7.0, 1.0, 0.08)
			if not K.hit(n, damage if K.gives(n) else damage * 1.5, dir, 0.0) and K.gives(n):
				_grab(n, 9.0)
				return true
			if pierce > 0:
				pierce -= 1
				return false
			_end()
			return true
		"harpoon":
			_spark(n)
			Fx.Sfx.cue(host, "grab", -6.0)
			if not K.hit(n, damage if K.gives(n) else damage * 1.5, dir, 0.0) and K.gives(n):
				_grab(n, 1.2)
			else:
				_turn_back()
			return true
		"toast":
			_spark(n)
			Fx.Sfx.cue(host, "hit-toast", -8.0, 1.0, 0.1)
			Fx.chunks(host, _look.global_position, Color(0.8, 0.55, 0.25), 5, 4.0, 0.15)
			if not K.hit(n, damage, dir, push):
				var s = K.status(n)
				if s != null:
					s.burn(damage * 0.6, 3.0)
		"snack":
			_snack(n)
			_end()
			return true
	if kind == "ion":
		K.hit(n, damage, dir, push)
		var zapped = K.status(n)
		if zapped != null:
			zapped.stun(1.0, colour)
		_spark(n)
	if pierce > 0:
		pierce -= 1
		return false
	_end()
	return true

func _meet(w: Dictionary) -> void:
	var body: Node = w.collider
	var host := get_parent()
	if body.has_method("take_damage"):
		body.call("take_damage", damage if kind != "plasma" else damage * 4.0, K.v2(dir), push)
		if body.is_in_group("enemy"):
			preload("res://scripts/render/hit_feel.gd").struck(host, body, get_tree().get_first_node_in_group("player"), dir, damage, false)
	match kind:
		"rocket":
			_explode()
		"plasma":
			_fizzle()
		"chakram", "harpoon":
			_spark(null)
			Fx.Sfx.cue(host, "ricochet" if kind == "chakram" else "hit-spear", -10.0, 1.0, 0.1)
			_turn_back()
		"disc" when _sticky() and bounces <= 0:
			_turn_back()
		"disc" when bounces > 0:
			bounces -= 1
			var n := Fx.flat(w.normal).normalized()
			dir = dir.bounce(n).normalized() if n != Vector3.ZERO else -dir
			# A bounce leans toward an enemy ahead.
			var t := K.aimed(K.foes(self), global_position, dir, 14.0, 0.6)
			if t != null:
				dir = K.off(global_position, t.global_position).normalized()
			_struck.clear()
			_spark(null)
			Fx.Sfx.cue(host, "ricochet", -10.0, 1.0, 0.1, 0.08)
		"bolt":
			_spark(null)
			Fx.Sfx.cue(host, "bolt-stick", -9.0, 1.0, 0.1)
			_stick(1.0)
		_:
			_spark(null)
			if kind == "toast":
				Fx.chunks(host, _look.global_position, Color(0.8, 0.55, 0.25), 5, 4.0, 0.15)
			Fx.Sfx.cue(host, "hit-toast" if kind == "toast" else "wall-hit", -10.0, 1.0, 0.15, 0.08)
			_end()

func _stick(t: float) -> void:
	_state = "stuck"
	_carry = t
	if _tail != null:
		_tail.visible = false

func _sticky() -> bool:
	var owner_player: Node = get_tree().get_first_node_in_group("player")
	if owner_player == null:
		return false
	var worn: Variant = owner_player.get("parts")
	return worn is Dictionary and (worn as Dictionary).has("sticky")


func _turn_back() -> void:
	_state = "back"
	Fx.Sfx.cue(get_parent(), "reel" if kind == "harpoon" else "throw-chakram", -11.0, 1.0 if kind == "harpoon" else 1.2, 0.05, 0.2)
	_struck.clear()
	_carry = 0.0

func _return(delta: float) -> void:
	_carry += delta
	if not is_instance_valid(owner_body) or _carry > 2.0:
		_end()
		return
	var to := K.off(global_position, owner_body.global_position)
	var step := speed * 1.15 * delta
	if to.length() <= maxf(step, 0.7):
		Fx.Sfx.cue(get_parent(), "catch", -10.0, 1.0 if kind == "chakram" else 0.8)
		_end()
		return
	dir = to.normalized()
	var from := global_position
	_move(step, delta)
	if kind == "chakram":
		for n in K.along(K.foes(self), from, dir, step, radius):
			if not n in _struck:
				_struck.append(n)
				_strike(n)
		K.pop_shots(self, global_position, 0.6, colour)

func _grab(n: Node3D, most: float) -> void:
	_state = "carry"
	_held = n
	_carry = most
	if _tail != null:
		_tail.visible = false
	var s = K.status(n)
	if s != null:
		s.pin(0.3, colour)
	if kind == "harpoon":
		Fx.Sfx.cue(get_parent(), "pull", -8.0, 1.6)
	else:
		Fx.Sfx.cue(get_parent(), "flung", -10.0, 1.2)

## A bolt carries its target on. A harpoon reels it in.
func _drag(delta: float) -> void:
	if not K.alive(_held) or not is_instance_valid(owner_body):
		_let_go()
		return
	var body := _held as CharacterBody3D
	var s = K.status(body)
	if s != null:
		s.pin(0.25, colour)
	var host := get_parent()
	if kind == "bolt":
		var step := 24.0 * delta
		_carry -= step
		var bump := body.move_and_collide(dir * step)
		global_position = K.up(body.global_position) - dir * K.size(body) * 0.6
		if bump != null:
			var other := bump.get_collider() as Node3D
			if other != null and other.is_in_group("enemy"):
				K.hit(other, damage * 0.4, dir, 200.0)
			elif other != null and other.has_method("take_damage"):
				other.call("take_damage", damage * 0.5, K.v2(dir), 0.0)
			Fx.Sfx.cue(host, "slam-light", -6.0)
			Fx.flash(host, global_position, colour, 2.5, 0.2)
			Fx.spray(host, global_position, colour, 10, 8.0, -dir)
			if not K.hit(body, damage * 0.5, dir, 0.0) and s != null:
				s.pin(1.8, colour)
			_let_go()
		elif _carry <= 0.0:
			K.hit(body, damage * 0.3, dir, 0.0)
			_let_go()
		return
	_carry -= delta
	var to := K.off(body.global_position, owner_body.global_position)
	var stop := K.size(body) + 1.3 + Fx.bulk(owner_body)
	var gap := to.length() - stop
	var bump2 := body.move_and_collide(to.normalized() * minf(26.0 * delta, maxf(gap, 0.0)))
	global_position = K.up(body.global_position) + to.normalized() * K.size(body) * 0.6
	if gap <= 0.05 or bump2 != null or _carry <= 0.0:
		if not K.hit(body, damage * 0.5, -to, 0.0) and s != null:
			s.pin(0.8, colour)
		Fx.flash(host, global_position, colour, 2.0, 0.15)
		Fx.Sfx.cue(host, "slam-light", -7.0)
		_let_go()

func _let_go() -> void:
	_held = null
	if kind == "harpoon":
		_turn_back()
	else:
		_end()

func _zap() -> void:
	if _tick > 0.0:
		return
	_tick = 0.2
	var host := get_parent()
	var at := _look.global_position
	var list := K.near(K.foes(self), global_position, blast)
	if not list.is_empty():
		Fx.Sfx.cue(host, "plasma-zap", -11.0, 1.0, 0.15, 0.25)
	for n in list.slice(0, 5):
		var to := K.up(n.global_position, 0.9)
		Fx.cut(host, at, to, colour, 1.2, 0.18, Fx.BOLT, false)
		Fx.flash(host, to, colour, 1.4, 0.12)
		K.hit(n, damage, K.off(global_position, n.global_position), 0.0)
	for n in K.near(K.props(self), global_position, 1.2):
		K.hit(n, damage, dir)
	if list.is_empty() and randf() < 0.5:
		Fx.cut(host, at, K.up(at + Fx.way(randf() * TAU) * blast * 0.7, 0.1), colour, 0.8, 0.12, Fx.STREAK)

func _fizzle() -> void:
	var host := get_parent()
	Fx.blast(host, _look.global_position, colour, 4.0, 0.3)
	Fx.shock(host, global_position, colour, blast, 0.3)
	for n in K.near(K.foes(self), global_position, blast * 0.7):
		K.hit(n, damage * 2.0, K.off(global_position, n.global_position), 120.0)
	Fx.Sfx.cue(host, "plasma-burst", -7.0)
	_end()

func _snack(n: Node3D) -> void:
	var host := get_parent()
	var at := K.up(n.global_position, 0.9)
	var me := owner_body if is_instance_valid(owner_body) else null
	Fx.flash(host, at, colour, 3.2, 0.2)
	Fx.blast(host, at, colour, 2.2, 0.28)
	Fx.shock(host, at, colour, 1.9 if snack == "soda" else 1.3, 0.3)
	Fx.chunks(host, at, colour, 9, 6.0, 0.2)
	Fx.sparks(host, at, colour, -dir)
	Fx.jolt(host, 0.08 if snack == "bar" else 0.04)
	match snack:
		"soda":
			# Bursts and throws the enemy back.
			Fx.Sfx.cue(host, "splash", -8.0, 1.2)
			Fx.spray(host, at, colour, 14, 9.0)
			for o in K.near(K.foes(self), at, 1.8):
				if o != n:
					K.hit(o, damage * 0.5, K.off(at, o.global_position), 200.0)
			K.hit(n, damage, dir, 0.0)
			K.shove(n, dir, 450.0)
		"crisps":
			Fx.Sfx.cue(host, "hit-toast", -8.0, 1.3)
			if not K.hit(n, damage * 0.7, dir, 100.0) and K.status(n) != null:
				K.status(n).burn(damage * 0.5, 3.0)
		"bar":
			Fx.Sfx.cue(host, "punch", -6.0, 0.8)
			K.hit(n, damage * 1.8, dir, 250.0)
		"gum":
			Fx.Sfx.cue(host, "squelch", -6.0)
			if not K.hit(n, damage * 0.7, dir, 0.0) and K.status(n) != null:
				K.status(n).slow(0.35, 3.5, colour)
		"ice":
			Fx.Sfx.cue(host, "shatter-ice", -10.0, 1.2)
			if not K.hit(n, damage * 0.7, dir, 0.0) and K.status(n) != null:
				K.status(n).freeze(1.6)
		"donut":
			Fx.Sfx.cue(host, "heal", -9.0, 1.2)
			var killed := K.hit(n, damage, dir, 100.0)
			if me != null and (killed or randf() < 0.35):
				me.call("heal", 1)
				Fx.rise(host, me.global_position, colour, 0.7, 6, 3.0, Fx.Bits.PLUS)
		"energy":
			Fx.Sfx.cue(host, "zap", -8.0)
			Fx.arcs(host, at, colour, 1.8, 3)
			K.hit(n, damage, dir, 100.0)
			if me != null:
				me.call("rush", 1.35, 3.0)
				me.call("fill_magazine")
				Fx.rise(host, me.global_position, colour, 0.7, 6)
