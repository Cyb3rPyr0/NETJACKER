extends CharacterBody3D
## A themed enemy. Stats come from foe_data.gd; each attack is a coroutine named a_<attack>.

signal died
signal health_changed(health: float, max_health: float)
signal tick(delta: float)

const Fx := preload("res://scripts/render/foes/foe_fx.gd")
const Zone := preload("res://scripts/render/foes/foe_zone.gd")
const Shot := preload("res://scripts/render/foes/foe_shot.gd")
const Rig := preload("res://scripts/render/foes/foe_rig.gd")
const Data := preload("res://scripts/render/foes/foe_data.gd")
const Scale := preload("res://scripts/render/world_scale.gd")
const Graphics := preload("res://scripts/autoload/graphics.gd")

var id := ""
var d: Dictionary = {}
var health := 1.0
var max_health := 1.0
var elite := false
var minion := false
var radius := 0.5
var speed := 2.0
var touch := 1
var colour := Color.WHITE
var aim := Vector3.BACK
var host: Node
var player: Node3D
var _rig
var _shape: CollisionShape3D

var busy := false
var cool := 1.0
var pace := 1.0
## Set by how deep into the run this foe fights.
var tough := 1.0
var haste := 1.0
## Share of its pace the player's weapons leave it. Zero holds it still.
var drag := 1.0
var boost := 0.0
var hidden := false
var shielded := false
var move := Vector3.ZERO
var walking := true
var facing := true
var free_move := false
var _knock := Vector3.ZERO
## True while a shove holds the foe off its feet.
var _shoved := false
var _side := 1.0
var _flip := 2.0
var _detour := 0.0
var _goal := Vector3.INF
var _last := ""
var _guard := 0.0
var _parries := 0
var _stolen := 0
var _flee := 0.0
var _prop: Node3D
var _links: Array = []
var _link_bars: Array = []
var _segs: Array = []
var _trail: Array[Vector3] = []
var _gap := 0.6
var _size := 1.0
var _base_tint := Color(0, 0, 0, 0)
var _age := 0.0
var _barrier: StaticBody3D
## The firewall's barrier holds for a while, then drops so shots get through.
const BARRIER_UP := 3.5
const BARRIER_DOWN := 2.5
var _barrier_left := BARRIER_UP
## Bosses get the full set of effects.
var grand := false
const GOLD := Color("ffc840")
var _puffed := 0.0
## Seconds left of a heavy-hit freeze. Only this body stops; sparks and the camera keep going.
var hitch := 0.0
## A few frames at 60 Hz.
const HITCH := 0.07

static func make(what: String) -> CharacterBody3D:
	var path := "res://scripts/render/foes/foe.gd" if Data.FOES.has(what) else "res://scripts/render/foes/foe_boss.gd"
	var f = load(path).new()
	f.setup(what)
	return f

func setup(what: String) -> void:
	id = what
	d = Data.FOES[what]
	_apply()

func _apply() -> void:
	name = id
	max_health = d.hp
	health = max_health
	radius = d.r
	speed = d.speed
	touch = d.get("touch", 1)
	minion = d.get("minion", false)
	collision_layer = 1
	collision_mask = 1 if d.get("fly", false) else 9
	wall_min_slide_angle = 0.0
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	_shape = CollisionShape3D.new()
	var c := CylinderShape3D.new()
	c.radius = radius
	c.height = 1.4
	_shape.shape = c
	_shape.position.y = 0.7
	add_child(_shape)
	set_meta("reach", maxf(radius - 0.5, 0.0))

func _ready() -> void:
	add_to_group("enemy")
	if d.get("fly", false):
		add_to_group("flyer")
	host = get_parent()
	player = get_tree().get_first_node_in_group("player")
	_rig = Rig.build(d.get("model", id))
	colour = _rig.light
	_rig.turn_rate = d.get("turn", 10.0)
	_rig.floats = d.get("fly", false)
	add_child(_rig)
	var i := 0
	while _rig.part("seg%d" % i) != null:
		var s: Node3D = _rig.part("seg%d" % i)
		_gap = absf(_rig._rest["seg0"].z) if i == 0 else absf(_rig._rest["seg1"].z - _rig._rest["seg0"].z)
		s.top_level = true
		_segs.append(s)
		i += 1
	if Graphics.full_effects and radius > 0.35:
		var l := OmniLight3D.new()
		l.light_color = colour
		l.light_energy = 0.8
		l.omni_range = 2.5 + radius * 2.0
		l.light_cull_mask = 1
		l.position.y = 1.2 + radius
		add_child(l)
		preload("res://scripts/render/env/env_lamp_map.gd").live(l)
	cool = randf_range(0.8, 1.8)
	if player != null:
		var worn: Variant = player.get("parts")
		if worn is Dictionary and (worn as Dictionary).has("slip"):
			cool += 1.1
	_side = 1.0 if randf() < 0.5 else -1.0
	if id == "vault-turret":
		_rig.open = 0.0
		_rig._open = 0.0
	if id == "vault-firewall":
		_build_barrier()

# --- helpers ---

func to_player() -> Vector3:
	return Fx.flat(player.global_position - global_position)

func dist() -> float:
	return to_player().length()

func toward() -> Vector3:
	var t := to_player()
	return t.normalized() if t.length() > 0.01 else aim

func face(v: Vector3) -> void:
	if v.length() > 0.01:
		aim = Fx.flat(v).normalized()

func look() -> Vector3:
	face(toward())
	return aim

func wait(t: float) -> void:
	while t > 0.0:
		t -= await tick

## Holds the charged pose for a short beat, then plays the strike cue.
func hold_tell(orb: MeshInstance3D = null) -> void:
	if not grand:
		return
	_rig.recover = 0.0
	_rig.charge = 1.0
	Fx.sound(host, "boss-hold", false, -7.0, 0.18)
	var left := 0.2
	while left > 0.0:
		_rig.charge = 1.0
		if orb != null:
			orb.position = muzzle() - global_position
			orb.scale = Vector3.ONE * 2.6
		left -= await tick

## `lock` holds the aim still for the last part.
func wind(t: float, track := true, lock := 0.0) -> void:
	var left := t
	var orb: MeshInstance3D
	if t >= 0.35:
		Fx.sound(host, "boss-wind" if grand else "foe-wind", false, -11.0 if grand else -13.0, 0.4, clampf((0.8 if grand else 0.5) / t, 0.6, 1.6))
	if grand:
		orb = Fx.glow(self, Fx.ORB, colour, 0.1)
		_rig.recover = 0.0
	while left > 0.0:
		if track and left > lock:
			look()
		_rig.charge = 1.0 - left / t
		if orb != null:
			orb.position = muzzle() - global_position
			orb.scale = Vector3.ONE * (0.6 + 2.0 * _rig.charge)
			if Graphics.full_effects or randf() < 0.5:
				Fx.gather(host, muzzle(), colour, 3.5, 1)
		left -= await tick
	if grand:
		await hold_tell(orb)
	_rig.charge = 0.0
	_rig.kick()
	if orb != null:
		orb.queue_free()
		Fx.flash(host, muzzle(), colour, 4.0, 0.2)

## Where a boss gathers its power.
func muzzle() -> Vector3:
	return _rig.global_position + aim * (radius + 0.3) + Vector3.UP * 2.2

## Dust and streaks behind something moving fast.
func wake(way: Vector3) -> void:
	if _age - _puffed < (0.04 if Graphics.full_effects else 0.08):
		return
	_puffed = _age
	var side := way.cross(Vector3.UP) * randf_range(-radius, radius)
	if not grand:
		Fx.puff(host, global_position + Vector3.UP * 0.3, -way * 2.0, Fx.DUST, 0.7, 0.4, 0.6)
		return
	if hidden:
		Fx.chunks(host, global_position + side + Vector3.UP * 0.2, Color(0.4, 0.32, 0.25), 1, 3.0, 0.4)
		Fx.puff(host, global_position + side + Vector3.UP * 0.4, Vector3.UP * 1.5, Fx.DUST, 1.4, 0.5, 0.7)
		return
	Fx.puff(host, global_position + side + Vector3.UP * 0.4, -way * 3.0 + Vector3.UP, Fx.DUST, 1.5, 0.6, 0.7)
	Fx.mote(host, global_position + side * 1.3 + Vector3.UP * randf_range(0.6, 3.2), way * 20.0, colour, 0.2, 0.14, Fx.Bits.SPARK)
	if randf() < 0.5:
		Fx.spray(host, global_position + side + Vector3.UP * 0.2, colour, 1, 8.0, -way)

func zone(at: Vector3, way: Vector3, o: Dictionary):
	if not o.has("colour"):
		o["colour"] = colour
	o["grand"] = grand
	return Zone.make(host, at, way, o)

func tell(way: Vector3, length: float, width: float, t: float, o: Dictionary = {}):
	var z := {"shape": Zone.LANE, "length": length, "width": width, "warn": t, "live": 0.05, "harmless": true, "owner_foe": self}
	z.merge(o, true)
	return zone(global_position, way, z)

func shoot(way: Vector3, o: Dictionary = {}, from := Vector3.INF):
	var s := {"colour": colour, "grand": grand}
	s.merge(o, true)
	if not s.has("thrower"):
		s["thrower"] = self
	if haste != 1.0:
		s["speed"] = float(s.get("speed", 7.0)) * haste
	if from == Vector3.INF:
		from = global_position + way * radius * 0.8
	if not grand and _age - _puffed > 0.1:
		_puffed = _age
		Fx.flash(host, Fx.flat(from) + Vector3.UP * Fx.FLY, s.colour, 1.3, 0.12)
	if grand and _age - _puffed > 0.1:
		_puffed = _age
		Fx.flash(host, Fx.flat(from) + Vector3.UP * Fx.FLY, s.colour, 2.6, 0.15)
	return Shot.fire(host, from, way, s)

func fan(way: Vector3, n: int, spread: float, o: Dictionary = {}) -> void:
	for i in n:
		var a := 0.0 if n == 1 else (float(i) / (n - 1) - 0.5) * spread
		shoot(way.rotated(Vector3.UP, a), o)

func ring(n: int, o: Dictionary = {}, turn := 0.0) -> void:
	sfx("foe-ring", -11.0, 0.2)
	for i in n:
		shoot(Fx.way(turn + i * TAU / n), o)
	if grand:
		Fx.shock(host, global_position, o.get("colour", colour), radius + 2.0, 0.3)

func wave(at: Vector3, reach: float, grow := 7.0, o: Dictionary = {}) -> void:
	var z := {"shape": Zone.RING, "radius": 0.8, "grow": grow, "warn": 0.0, "live": (reach - 0.8) / grow, "thick": 0.6}
	z.merge(o, true)
	# One gap always sits close to the player.
	var turn := Fx.yaw(player.global_position - at) - (0.175 / maxf(z.get("gaps", 1.0), 1.0)) * TAU + randf_range(-0.3, 0.3)
	zone(at, Fx.way(turn), z)

func sfx(what: String, db := -10.0, gap := 0.15) -> void:
	Fx.sound(host, what, grand, db, gap)

func thump(size := 0.1) -> void:
	Fx.jolt(self, size)
	Fx.sound(host, "slam" if grand or size >= 0.12 else "slam-light", false, -5.0 if grand else -8.0, 0.12)

func hit_near(reach: float, dmg := 1, arc := 4.0) -> bool:
	var t := to_player()
	if t.length() > reach + Fx.bulk(player) or (t.length() > 0.3 and aim.angle_to(t) > arc):
		return false
	return Fx.hurt(player, dmg, t, self)

func throw(way: Vector3, power: float) -> void:
	player.fling(Vector2(way.x, way.z).normalized() * power)

func say(text: String) -> void:
	if host.has_method("_flash"):
		host._flash(text)

func allies() -> Array:
	return get_tree().get_nodes_in_group("enemy").filter(func(n): return n != self and n.get("health") != null and n.health > 0.0)

func summon(what: String, at: Vector3):
	var f = make(what)
	f.minion = true
	sfx("summon", -10.0, 0.3)
	host.add_child(f)
	f.global_position = Fx.keep(host, global_position, at, 1.0)
	if host.has_method("adopt_enemy"):
		host.adopt_enemy(f)
	if grand:
		Fx.column(host, f.global_position, colour, 3.0, 7.0, 0.5)
		Fx.shock(host, f.global_position, colour, 2.5, 0.4)
		Fx.rise(host, f.global_position, colour, 1.2, 8)
	return f

func hide_body(on: bool) -> void:
	hidden = on
	_rig.visible = not on
	collision_layer = 0 if on else 1

# --- loop ---

func hitch_for(time := HITCH) -> void:
	hitch = maxf(hitch, time)

func _physics_process(delta: float) -> void:
	if health <= 0.0 or player == null:
		return
	if hitch > 0.0:
		hitch = maxf(hitch - delta, 0.0)
		velocity = Vector3.ZERO
		_rig.speed = 0.0
		return
	if drag <= 0.0:
		_knock = _knock.move_toward(Vector3.ZERO, 20.0 * delta)
		velocity = _knock
		if _knock != Vector3.ZERO:
			move_and_slide()
		else:
			_shoved = false
		_rig.speed = 0.0
		return
	_age += delta
	boost = maxf(boost - delta, 0.0)
	_guard -= delta
	pace = 1.35 if boost > 0.0 else 1.0
	# Attacks keep time with their warnings. Slowing only holds back walking and the next attack.
	tick.emit(delta * pace)
	if health <= 0.0:
		return
	_think(delta * drag)
	if walking and not player.dead:
		move = _steer(delta) * pace * drag
		if facing and d.move != "roam":
			face(toward())
	_knock = _knock.move_toward(Vector3.ZERO, 20.0 * delta)
	velocity = move + _knock
	if _shoved:
		velocity = _knock
		_shoved = _knock != Vector3.ZERO
	if free_move:
		global_position += velocity * delta
	elif velocity != Vector3.ZERO:
		move_and_slide()
	global_position.y = 0.0
	_rig.face = Vector2(aim.x, aim.z)
	_rig.speed = move.length()
	if not hidden and touch > 0 and dist() < radius + 0.55 + Fx.bulk(player):
		Fx.hurt(player, touch, to_player(), self)
	_follow_trail()

func _think(delta: float) -> void:
	if d.get("link", false):
		_link(delta)
	if _barrier != null:
		_barrier.rotation.y = _rig.rotation.y
		_barrier_left -= delta
		if _barrier_left <= 0.0:
			var up := not _barrier.visible
			_barrier.visible = up
			_barrier.collision_layer = 16 if up else 0
			_barrier_left = BARRIER_UP if up else BARRIER_DOWN
	if boost > 0.0:
		_rig.tint = Color(0.3, 1.0, 0.6, 0.25)
	elif _rig.tint == Color(0.3, 1.0, 0.6, 0.25):
		_rig.tint = _base_tint
	if _flee > 0.0:
		var before := ceili(_flee)
		_flee -= delta
		if _age - _puffed > 0.15:
			_puffed = _age
			Fx.mote(host, global_position + Vector3.UP * 1.1, Vector3.UP * 0.8, GOLD, 0.4, 0.3)
		if ceili(_flee) < before and ceili(_flee) > 0 and ceili(_flee) <= 3:
			sfx("tick", -8.0)
		if _flee <= 0.0:
			_flee = 0.0
			_tunnel()
		return
	if busy or player.dead:
		return
	cool -= delta * pace
	if cool > 0.0 or d.moves.is_empty():
		return
	var can: Array = d.moves.filter(func(m): return dist() < m[1] + radius * 0.5)
	if can.is_empty():
		return
	var m: Array = can.pick_random()
	_run(m[0], m[2])

func _run(what: String, o: Dictionary) -> void:
	busy = true
	walking = false
	move = Vector3.ZERO
	_last = what
	await call("a_" + what, o)
	walking = true
	facing = true
	move = Vector3.ZERO
	busy = false
	cool = d.cool * randf_range(0.8, 1.25)

func _steer(delta: float) -> Vector3:
	_flip -= delta
	if _flip <= 0.0:
		_flip = randf_range(1.5, 3.0)
		_side = -_side
	var t := toward()
	var far := dist()
	var near: float = d.get("near", 0.0)
	var side := Vector3(-t.z, 0, t.x) * _side
	var v := Vector3.ZERO
	if _flee > 0.0:
		if _goal == Vector3.INF or global_position.distance_to(_goal) < 1.0 or _age > _detour:
			_goal = Fx.spot(host, global_position, 4.0, 9.0)
			if _goal.distance_to(player.global_position) < 5.0:
				_goal = Fx.spot(host, global_position, 4.0, 9.0)
			_detour = _age + 1.5
		face(Fx.flat(_goal - global_position))
		return _around(aim) * speed
	match d.move:
		"chase":
			if far > near:
				v = t
		"keep":
			v = side * 0.5
			if far > near + 1.0:
				v += t
			elif far < near - 1.5:
				v -= t
		"circle":
			v = side + t * clampf((far - near) * 0.8, -1.0, 1.5)
		"roam":
			if _goal == Vector3.INF or global_position.distance_to(_goal) < 1.0 or _age > _detour:
				_goal = Fx.spot(host, player.global_position, 1.0, 4.0)
				_detour = _age + 4.0
			v = Fx.flat(_goal - global_position).normalized()
			face(v)
		"guard":
			var best: Node3D = null
			for a in allies():
				if best == null or a.global_position.distance_to(global_position) < best.global_position.distance_to(global_position):
					best = a
			if best == null:
				v = t if far > 5.0 else side * 0.4
			else:
				var g: Vector3 = best.global_position + Fx.flat(player.global_position - best.global_position).normalized() * 2.2
				var off := Fx.flat(g - global_position)
				v = off.normalized() * minf(off.length(), 1.0) if off.length() > 0.4 else Vector3.ZERO
		"clamp":
			if not is_instance_valid(_prop) or _prop.health <= 0.0:
				_prop = null
				var bd := 12.0
				for p in get_tree().get_nodes_in_group("breakable"):
					var pd: float = p.global_position.distance_to(global_position)
					if pd < bd and not str(p.kind).ends_with("-wall"):
						bd = pd
						_prop = p
			if _prop == null:
				v = (t if far > near else side * 0.5)
			else:
				var off := Fx.flat(_prop.global_position - global_position)
				if off.length() > 1.5:
					v = off.normalized()
	if v == Vector3.ZERO:
		return v
	return _around(v) * speed

## Sidesteps whatever blocks the way.
func _around(v: Vector3) -> Vector3:
	var n := v.normalized()
	var reach := radius + 0.7
	var k := v.length()
	if Fx.wall(self, global_position, global_position + n * reach).is_empty():
		return v
	for a in [0.8, 1.4, 2.0]:
		for s in [_side, -_side]:
			var w := n.rotated(Vector3.UP, a * s)
			if Fx.wall(self, global_position, global_position + w * reach).is_empty():
				_side = s
				_flip = 1.5
				return w * k
	return v

func _follow_trail() -> void:
	if _segs.is_empty():
		return
	var head := global_position
	if _trail.is_empty() or _trail[0].distance_to(head) > 6.0:
		_trail.clear()
		for i in int(_segs.size() * _gap * 4.0) + 8:
			_trail.append(head - aim * i * 0.25)
	if _trail[0].distance_to(head) > 0.25:
		_trail.push_front(head)
		_trail.resize(mini(_trail.size(), int(_segs.size() * _gap * 4.0) + 12))
	var prev := head
	var gone := 0.0
	var j := 0
	var lead := head
	for i in _segs.size():
		var want := (i + 1) * _gap * _size
		while j < _trail.size() - 1 and gone + prev.distance_to(_trail[j]) < want:
			gone += prev.distance_to(_trail[j])
			prev = _trail[j]
			j += 1
		var p := prev.move_toward(_trail[j], want - gone)
		var s: Node3D = _segs[i]
		var dirv := Fx.flat(lead - p)
		var yawv := Fx.yaw(dirv) if dirv.length() > 0.01 else Fx.yaw(aim)
		var wig := Vector3(cos(yawv), 0, -sin(yawv)) * sin(_age * 6.0 - i * 0.8) * 0.08 * _gap
		s.global_transform = Transform3D(Basis(Vector3.UP, yawv).scaled(Vector3.ONE * _size), p + wig + Vector3.UP * (_rig._rest["seg%d" % i].y * _size + _rig.position.y))
		lead = p

# --- damage ---

func _grow(k: float, hp: float, tint: Color) -> void:
	elite = true
	max_health = hp
	health = hp
	_size = k
	_rig.scale = Vector3.ONE * k
	radius *= k
	(_shape.shape as CylinderShape3D).radius = radius
	set_meta("reach", maxf(radius - 0.5, 0.0))
	# Assembly robots keep the player's paint. Elite and chief marks must not add a colour.
	if Rig._plant_enemy(id) or id == "plant-heap":
		tint = Color(0, 0, 0, 0)
	_base_tint = tint
	_rig.tint = tint

func make_elite() -> void:
	_grow(1.2, float(d.hp) * 2.0, Color(1.0, 0.6, 0.25, 0.14))

func make_miniboss() -> void:
	_grow(1.6, Data.CHIEF_HEALTH, Color(1.0, 0.25, 0.15, 0.16))
	d = d.duplicate()
	d.cool = d.cool * 0.7
	d["heavy"] = true
	d["chief"] = true

func harden(depth: int) -> void:
	if depth <= 0:
		return
	tough = Data.health_scale(depth, grand)
	haste = Data.shot_scale(depth)
	max_health *= tough
	health = max_health
	d = d.duplicate()
	d.cool = d.cool * Data.cool_scale(depth)

func _blocks(dir: Vector2) -> bool:
	var g: String = d.get("guard", "")
	if g == "" or dir == Vector2.ZERO:
		return false
	var front := Vector3(dir.x, 0, dir.y).normalized().dot(Fx.way(_rig.rotation.y)) < -0.5
	if not front:
		return false
	if g == "front":
		# The shield drops for a moment after a shove.
		return _guard <= 0.0
	# Ronin parries a couple of shots, then needs a moment.
	if busy or _guard > 0.0:
		return false
	_parries += 1
	_rig.kick()
	cool = minf(cool, 0.3)
	if _parries >= 3:
		_parries = 0
		_guard = 3.0
	return true

func take_damage(amount: float, dir: Vector2 = Vector2.ZERO, knockback: float = 0.0) -> void:
	if health <= 0.0 or amount <= 0.0 or hidden:
		return
	if shielded or _blocks(dir):
		Fx.sparks(host, global_position + Vector3(0, 1, 0) + aim * radius, Color(0.8, 0.9, 1.0), aim)
		Fx.sound(host, "block-shield" if shielded else "block", false, -9.0, 0.1)
		_on_block(dir)
		return
	if boost > 0.0:
		amount *= 0.75
	health -= amount
	_hit_sound()
	_rig.hit()
	if not d.get("heavy", false) and not busy and knockback > 0.0:
		_knock = Vector3(dir.x, 0, dir.y).normalized() * Scale.metres(knockback)
	_on_hurt(amount)
	health_changed.emit(maxf(health, 0.0), max_health)
	if health <= 0.0:
		die()

## How far a shove carries this foe, as a share. Zero means it cannot be moved.
func give() -> float:
	if grand or hidden or shielded or speed <= 0.0 or d.get("chief", false):
		return 0.0
	return 0.5 if d.get("heavy", false) else 1.0

## Distance from its middle at which touching it hurts.
func touch_reach() -> float:
	return radius + 0.55

## Pushes the foe away without hurting it. Stops a rush.
func knock(dir: Vector2, push: float) -> void:
	var k := give()
	if k <= 0.0 or health <= 0.0:
		return
	_knock = Vector3(dir.x, 0, dir.y).normalized() * Scale.metres(push) * sqrt(k)
	_shoved = true

func _hit_sound() -> void:
	Fx.sound(host, "boss-hit" if grand else "foe-hit", false, -7.0, 0.05)

func _on_block(_dir: Vector2) -> void:
	pass

func _on_hurt(_amount: float) -> void:
	pass

func die() -> void:
	health = 0.0
	velocity = Vector3.ZERO
	collision_layer = 0
	collision_mask = 0
	remove_from_group("enemy")
	_rig.visible = true
	if _rig.position.y < 0.0:
		_rig.position.y = 0.0
	for c in get_children():
		if c != _rig and c != _shape:
			c.queue_free()
	_rig.die()
	if d.has("split"):
		for i in d.split[1]:
			var f = summon(d.split[0], global_position + Fx.way(i * TAU / d.split[1]) * 0.8)
			f._knock = Fx.way(i * TAU / d.split[1]) * 6.0
	if _stolen > 0 and host.has_method("_spawn_pickup"):
		host._spawn_pickup(global_position, "scrap", _stolen)
		say("SCRAP RECOVERED")
		Fx.Sfx.cue(host, "recovered", -7.0)
	died.emit()
	await get_tree().create_timer(1.0, false).timeout
	queue_free()

func heal(n: float) -> void:
	sfx("foe-heal", -9.0, 0.4)
	health = minf(health + n, max_health)
	health_changed.emit(health, max_health)

# --- support ---

func _build_barrier() -> void:
	_barrier = StaticBody3D.new()
	_barrier.add_to_group("enemy")
	var c := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(3.6, 1.6, 0.2)
	c.shape = b
	c.position = Vector3(0, 0.8, 1.0)
	_barrier.add_child(c)
	# Only player shots meet this layer.
	_barrier.collision_layer = 16
	_barrier.collision_mask = 0
	add_child(_barrier)
	var Combat := preload("res://scripts/render/combat_mesh.gd")
	var wall := Combat.drawn(Combat.slab(), Combat.solid(colour, colour.lerp(Color.WHITE, 0.65)))
	wall.scale = Vector3(1.0, 1.5, 3.6)
	wall.position = Vector3(0.0, 0.9, 1.0)
	wall.rotation.y = PI / 2
	_barrier.add_child(wall)
	for y in [0.15, 0.9, 1.65]:
		Fx.bit(_barrier, "box", Vector3(3.6, 0.05, 0.07), colour, Vector3(0, y, 1.0))
	for x in [-1.8, 1.8]:
		Fx.bit(_barrier, "box", Vector3(0.06, 1.55, 0.07), colour, Vector3(x, 0.9, 1.0))

func bar(c: Color, w := 0.07, kind: int = Fx.TETHER) -> MeshInstance3D:
	var b := Fx.beam(self, kind, c, w, 1.0, Vector3.ZERO, true)
	b.top_level = true
	b.visible = false
	b.set_meta("w", w * 6.0)
	return b

func stretch(b: Node3D, from: Vector3, to: Vector3) -> void:
	Fx.lay(b, from, to, b.get_meta("w"))

func _link(delta: float) -> void:
	if _link_bars.is_empty():
		for i in 2:
			_link_bars.append(bar(colour))
	_links = _links.filter(func(a): return is_instance_valid(a) and a.health > 0.0 and a.global_position.distance_to(global_position) < 12.0)
	if _links.size() < 2:
		for a in allies():
			if a is CharacterBody3D and a.has_method("heal") and not a.d.get("link", false) and not _links.has(a) and _links.size() < 2 and a.global_position.distance_to(global_position) < 10.0:
				_links.append(a)
				sfx("foe-link", -13.0, 1.0)
	for i in 2:
		if i < _links.size():
			_links[i].boost = 0.3
			stretch(_link_bars[i], global_position + Vector3.UP * 0.8, _links[i].global_position + Vector3.UP * 0.9)
		else:
			_link_bars[i].visible = false

# --- attacks ---

func a_slag(_o: Dictionary) -> void:
	walking = true
	_rig.kick()
	zone(global_position - aim * 1.0, aim, {"radius": 0.9, "warn": 0.35, "live": 3.5, "churn": 1.0, "once": false, "glow": 0.8})

func a_slam(o: Dictionary) -> void:
	zone(global_position, aim, {"radius": 1.8, "warn": 0.8, "live": 0.2, "owner_foe": self, "look": "quake"})
	await wind(0.8)
	thump(0.12)
	wave(global_position, o.reach, 6.5)
	await wait(0.6)

func a_spray(o: Dictionary) -> void:
	look()
	zone(global_position, aim, {"shape": Zone.CONE, "radius": o.reach, "arc": 0.45, "warn": 0.6, "live": o.time, "follow": self, "turn_with": true, "puffs": true, "slow": o.get("slow", 0.0), "damage": o.get("dmg", 1), "glow": 0.5})
	await wind(0.6)
	var left: float = o.time
	while left > 0.0:
		var dt: float = await tick
		left -= dt
		face(Fx.way(rotate_toward(Fx.yaw(aim), Fx.yaw(toward()), 1.1 * dt)))
		move = aim * 0.8
	move = Vector3.ZERO
	await wait(0.3)

func _ammo(o: Dictionary) -> Dictionary:
	var s := {"speed": o.get("speed", 7.0), "look": o.get("look", "orb")}
	for k in ["colour", "slow", "curve", "bounce", "home", "radius", "accel"]:
		if o.has(k):
			s[k] = o[k]
	return s

func a_burst(o: Dictionary) -> void:
	await wind(o.get("wind", 0.5))
	for i in o.get("n", 3):
		shoot(look(), _ammo(o))
		_rig.kick()
		await wait(0.16)
	await wait(o.get("gap", 0.3))

func a_fan(o: Dictionary) -> void:
	walking = o.get("walk", false)
	if o.get("flash", false):
		for i in 4:
			_rig.tint = Color(colour, 0.7) if i % 2 == 0 else _base_tint
			await wind(0.18)
		_rig.tint = _base_tint
	else:
		# A locked aim stops tracking before it fires, so a sidestep gets clear.
		await wind(o.get("wind", 0.55), true, o.get("lock", 0.0))
	for w in o.get("waves", 1):
		var s := _ammo(o)
		if s.has("curve"):
			s.curve *= _side
		fan(aim if o.has("lock") else look(), o.n + (w % 2), o.spread, s)
		_rig.kick()
		await wait(0.35)
	await wait(0.2)

func a_turret(o: Dictionary) -> void:
	_rig.open = 1.0
	sfx("servo", -10.0)
	await wait(0.4)
	await a_burst(o)
	_rig.open = 0.0
	Fx.sound(host, "servo", false, -12.0, 0.15, 0.8)

## Rushes along `way`. Returns true if it hit the player.
func rush(way: Vector3, length: float, spd: float, o: Dictionary = {}) -> bool:
	face(way)
	var gone := 0.0
	var mark := 0.0
	var struck := false
	var dmg: int = o.get("dmg", 1)
	Fx.sound(host, "boss-rush" if grand else "rush", false, -7.0 if grand else -10.0, 0.15)
	while gone < length:
		var dt: float = await tick
		if _shoved:
			break
		if o.get("bore", false):
			Fx.smash(host, global_position + way * radius, radius + 0.8)
		var before := global_position
		move = way * spd
		var col := move_and_collide(way * spd * dt)
		move = Vector3.ZERO
		_rig.speed = spd
		var step := before.distance_to(global_position)
		gone += maxf(step, spd * dt * 0.3)
		mark += step
		wake(way)
		if not struck and dist() < radius + 0.6 + Fx.bulk(player):
			if o.get("grab", false):
				if not Fx.guarded(player):
					return true
			elif Fx.hurt(player, dmg, way, self):
				struck = true
		if o.has("drop") and mark > 2.5:
			mark = 0.0
			zone(global_position - way, way, {"radius": 1.1, "warn": 0.9, "live": 0.2, "drop": o.drop, "lob_from": global_position + Vector3.UP})
		if o.has("trail") and mark > 1.6:
			mark = 0.0
			zone(global_position - way * radius, way, {"radius": 1.2, "warn": 0.2, "live": o.trail, "churn": 1.0, "once": false, "glow": 0.8})
		if col != null:
			var who = col.get_collider()
			if who == player:
				if o.get("grab", false) and not Fx.guarded(player):
					return true
				if not struck:
					struck = Fx.hurt(player, dmg, way, self)
				add_collision_exception_with(player)
				continue
			if who.is_in_group("enemy"):
				add_collision_exception_with(who)
				continue
			if o.get("bore", false) and who.is_in_group("breakable") and who.health <= 0.0:
				continue
			if grand:
				Fx.impact(host, global_position + way * radius, colour, 2.5)
				Fx.jolt(self, 0.2)
			break
	remove_collision_exception_with(player)
	if grand:
		Fx.dust(host, global_position, radius * 1.5, 8, Fx.DUST, 1.4)
	return struck

func a_dash(o: Dictionary) -> void:
	var way := look()
	var length := Fx.reach(self, global_position, way, o.len, o.get("bore", false))
	length = maxf(length, 2.0)
	var t: float = o.get("wind", 0.7)
	tell(way, length, radius * 2.0, t, {"rails": o.get("rails", false)})
	await wind(t, false)
	await rush(way, length, o.speed, o)
	await wait(0.5)

func slash(reach := 2.2, arc := 1.0, t := 0.25) -> void:
	zone(global_position, aim, {"shape": Zone.CONE, "radius": reach, "arc": arc, "warn": t, "live": 0.15, "owner_foe": self})
	await wait(t)
	_rig.kick()

func a_lunge(o: Dictionary) -> void:
	var way := look()
	var length := clampf(dist() - 0.8, 1.0, o.get("len", 5.5))
	tell(way, length + 1.5, 1.2, 0.55)
	await wind(0.55, false)
	await rush(way, length, 16.0)
	look()
	await slash(2.4, 1.1, 0.2)
	await wait(0.5)

func a_pulse(o: Dictionary) -> void:
	zone(global_position, aim, {"radius": o.reach, "warn": 0.9, "live": 0.25, "owner_foe": self, "look": "bolt"})
	await wind(0.9)
	for i in 8:
		Fx.sparks(host, global_position + Fx.way(i * TAU / 8) * o.reach * 0.6 + Vector3.UP * 0.5, colour)
	await wait(0.6)

func a_heal(_o: Dictionary) -> void:
	var hurt_ones := allies().filter(func(a): return a.has_method("heal") and a.health < a.max_health and a.global_position.distance_to(global_position) < 12.0)
	if hurt_ones.is_empty():
		walking = true
		if dist() < 10.0 and randf() < 0.5:
			await wind(0.5)
			shoot(look(), {"speed": 6.0, "look": "capsule", "colour": Color("ff3c8c")})
		return
	var a = hurt_ones[0]
	sfx("foe-heal", -12.0)
	var b := bar(Color(0.4, 1.0, 0.6), 0.1)
	var left := 1.0
	while left > 0.0 and is_instance_valid(a) and a.health > 0.0:
		left -= await tick
		face(a.global_position - global_position)
		_rig.charge = 1.0 - left
		stretch(b, global_position + Vector3.UP * 1.3, a.global_position + Vector3.UP)
	_rig.charge = 0.0
	b.queue_free()
	if is_instance_valid(a) and a.health > 0.0:
		a.heal(2.0 * a.tough)
		Fx.rise(host, a.global_position, Color(0.4, 1.0, 0.6), 0.8, 5, 2.5, Fx.Bits.PLUS)

func a_lob(o: Dictionary) -> void:
	await wind(0.5)
	for i in o.n:
		var at: Vector3 = player.global_position + (Vector3.ZERO if i == 0 else Fx.way(randf() * TAU) * 2.2)
		var z := {"radius": 1.3, "warn": 1.0 + i * 0.2, "live": 0.2, "drop": o.get("drop", "blob"), "lob_from": global_position + Vector3.UP * 1.2}
		if o.has("pool"):
			z.merge({"live": o.pool, "churn": 0.6, "damage": 0, "slow": 0.6, "glow": 0.6, "colour": Color("6a7a50")}, true)
			zone(at, aim, {"radius": 1.3, "warn": z.warn, "live": 0.15})
		zone(at, aim, z)
	await wait(0.6)

func sink(down: bool, t := 0.4, depth := 1.6) -> void:
	if down:
		sfx("splash-big" if id.begins_with("undercity-l") else "dig", -10.0)
	var left := t
	while left > 0.0:
		left -= await tick
		var k := 1.0 - maxf(left, 0.0) / t
		_rig.position.y = -depth * (k if down else 1.0 - k)

func a_burrow(_o: Dictionary) -> void:
	Fx.sparks(host, global_position + Vector3.UP * 0.3, colour)
	await sink(true)
	hide_body(true)
	var mound = zone(global_position, aim, {"radius": 0.7, "warn": 0.0, "live": 3.0, "harmless": true, "follow": self, "colour": Color("8a6a48")})
	var left := 1.6
	while left > 0.0 and dist() > 1.0:
		left -= await tick
		global_position = Fx.keep(host, global_position, global_position + look() * 6.0 * get_physics_process_delta_time(), 1.0)
	if is_instance_valid(mound):
		mound.queue_free()
	global_position = Fx.keep(host, global_position, player.global_position, 1.0)
	_trail.clear()
	zone(global_position, aim, {"radius": 1.6, "warn": 0.8, "live": 0.2, "owner_foe": self})
	await wait(0.8)
	hide_body(false)
	thump(0.06)
	await sink(false, 0.2)
	ring(6, {"speed": 5.0, "life": 1.6, "look": "goo"})
	await wait(1.0)

func a_strike(_o: Dictionary) -> void:
	var b := bar(colour, 0.07, Fx.SIGHT)
	sfx("lock-on", -10.0)
	var left := 0.6
	while left > 0.0:
		left -= await tick
		look()
		_rig.charge = 1.0 - left / 0.6
		stretch(b, global_position + Vector3.UP * 1.5, player.global_position + Vector3.UP)
	b.queue_free()
	_rig.charge = 0.0
	zone(player.global_position, aim, {"radius": 1.7, "warn": 1.5, "live": 0.25, "follow": player, "follow_for": 0.8, "drop": "missile"})
	await wait(0.5)

func a_shove(_o: Dictionary) -> void:
	look()
	zone(global_position, aim, {"shape": Zone.CONE, "radius": 2.7, "arc": 0.7, "warn": 0.85, "live": 0.1, "harmless": true, "owner_foe": self})
	await wind(0.85, false)
	_rig.whirl = 8.0
	sfx("shove", -8.0)
	if hit_near(2.9, 1, 0.8):
		throw(to_player(), 900.0)
	_guard = 1.4
	await wait(1.0)
	_rig.whirl = 1.0

func a_slots(_o: Dictionary) -> void:
	sfx("slots", -10.0)
	await wind(1.0)
	match randi() % 3:
		0:
			sfx("jackpot", -9.0)
			for i in 3:
				ring(10, {"look": "coin", "speed": 5.5}, i * 0.3)
				await wait(0.4)
		1:
			sfx("ding", -10.0)
			var way := look()
			var l := Fx.reach(self, global_position, way, 16.0)
			zone(global_position, way, {"shape": Zone.LANE, "length": l, "width": 0.9, "warn": 0.7, "live": 0.4, "beam": 1.0, "owner_foe": self})
			await wait(1.1)
		_:
			sfx("ding", -10.0)
			await a_lob({"n": 4, "drop": "coin"})
	await wait(0.4)

func grab_throw(hold := 0.5, power := 1300.0) -> void:
	var left := hold
	sfx("grab", -7.0)
	while left > 0.0 and not player.dead:
		left -= await tick
		var g := global_position + aim * (radius + 0.6)
		var off := Fx.flat(g - player.global_position)
		player.shove(Vector2(off.x, off.z) * 10.0)
		player.slow(0.0, 0.1)
	var way := aim.rotated(Vector3.UP, randf_range(-0.8, 0.8))
	face(way)
	_rig.kick()
	Fx.hurt(player, 1, way, self)
	throw(way, power)
	thump(0.1)
	if grand:
		Fx.blast(host, player.global_position + Vector3.UP, colour, 3.5, 0.3)
		Fx.spray(host, player.global_position + Vector3.UP, colour, 14, 12.0, way)

func a_grab(_o: Dictionary) -> void:
	var way := look()
	tell(way, 5.0, 1.8, 0.7)
	await wind(0.7, false)
	if await rush(way, 4.5, 11.0, {"grab": true}):
		remove_collision_exception_with(player)
		await grab_throw()
	await wait(0.7)

func a_gravity(_o: Dictionary) -> void:
	_rig.whirl = 4.0
	zone(global_position, aim, {"radius": 7.0, "warn": 0.3, "live": 1.6, "damage": 0, "push": -3.2, "glow": 0.25, "churn": -1.0, "follow": self})
	zone(global_position, aim, {"radius": 2.8, "warn": 1.9, "live": 0.25, "owner_foe": self})
	await wind(1.9)
	_rig.whirl = 1.0
	thump(0.08)
	await wait(0.6)

func a_arrow(_o: Dictionary) -> void:
	sfx("lock-on", -12.0, 0.5)
	look()
	var z = tell(aim, maxf(Fx.reach(self, global_position, aim, 18.0), 2.0), 0.35, 1.0, {"aim_at": true, "track": 2.5, "until": 0.7})
	var left := 1.0
	while left > 0.0:
		left -= await tick
		_rig.charge = 1.0 - left
		if is_instance_valid(z):
			face(Fx.way(z.rotation.y))
	_rig.charge = 0.0
	_rig.kick()
	shoot(aim, {"look": "arrow", "speed": 22.0, "life": 1.2, "radius": 0.25})
	await wait(0.5)

func a_cloak(_o: Dictionary) -> void:
	sfx("smoke", -9.0)
	Fx.dust(host, global_position, 1.0, 8, Fx.SMOKE, 1.3)
	hide_body(true)
	await wait(1.0)
	global_position = Fx.spot(host, player.global_position, 4.0, 6.0)
	look()
	_rig.face = Vector2(aim.x, aim.z)
	_rig.snap()
	hide_body(false)
	Fx.dust(host, global_position, 1.0, 6, Fx.SMOKE, 1.1)
	sfx("smoke", -11.0)
	await wind(0.45)
	fan(look(), 3, 0.5, {"look": "star", "speed": 10.0})
	await wait(0.5)

func a_steal(o: Dictionary) -> void:
	if Fx.guarded(player):
		return
	var n := mini(Run.scrap, o.get("take", 5))
	if n <= 0 or not Run.spend_scrap(n):
		_knock = -toward() * 8.0
		await wait(0.8)
		return
	_stolen = n
	say("SCRAP STOLEN")
	sfx("steal", -5.0)
	Fx.chunks(host, player.global_position + Vector3.UP, GOLD, 6, 4.0, 0.2)
	_flee = o.get("flee", 8.0)
	_goal = Vector3.INF

## The pickpocket digs away with what it stole. It can still be killed while it digs.
func _tunnel() -> void:
	busy = true
	walking = false
	move = Vector3.ZERO
	var dirt := Color("8a6a48")
	var hole = zone(global_position, aim, {"radius": 0.8, "warn": 0.0, "live": 1.6, "harmless": true, "colour": dirt})
	var t := 1.2
	sfx("dig-long", -8.0)
	var left := t
	while left > 0.0:
		var dt: float = await tick
		left -= dt
		_rig.twirl += dt * 16.0
		_rig.position.y = -1.6 * (1.0 - maxf(left, 0.0) / t)
		if _age - _puffed > 0.08:
			_puffed = _age
			Fx.chunks(host, global_position + Vector3.UP * 0.2, dirt, 2, 3.5, 0.25)
			Fx.puff(host, global_position + Fx.way(randf() * TAU) * 0.5 + Vector3.UP * 0.3, Vector3.UP * 1.5, Fx.DUST, 0.8, 0.5)
	Fx.dust(host, global_position, 1.0, 8, dirt, 1.0)
	Fx.scorch(host, global_position, dirt, 1.0, 3.0)
	if is_instance_valid(hole):
		hole.queue_free()
	say("PICKPOCKET ESCAPED WITH %d SCRAP" % _stolen)
	sfx("escape", -7.0)
	_stolen = 0
	health = 0.0
	remove_from_group("enemy")
	queue_free()
