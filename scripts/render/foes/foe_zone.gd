extends Node3D
## A patch of floor that warns, then hurts, slows or shoves whoever stands in it.

const Fx := preload("res://scripts/render/foes/foe_fx.gd")
const Clinic := preload("res://scripts/render/foes/clinic_fx.gd")
const CLINIC := ["scalpel", "saw", "defib", "mend"]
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
## Boss attacks get the full set of effects.
var grand := false
## Floor look, see foe_mark.gdshader. -1 picks one.
var style := -1
## Effect look: "cut", "wall", "bolt", "quake", "splash" or "steam".
var look := ""
## How far along a beam its muzzle sits.
var start := 0.0
var _beam: MeshInstance3D
var _sight: MeshInstance3D
var _tip: MeshInstance3D
var _root: MeshInstance3D
var _wall: MeshInstance3D
var _tick := 0.0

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
var _hum: AudioStreamPlayer
var _fell := false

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
	_paint.set_shader_parameter("age", 0.0)
	if style < 0:
		style = 0
		if push != 0.0 and shape == DISC: style = 4
		elif beam > 0.0 and look in ["", "laser", "bolt", "cut"]: style = 5
		elif churn != 0.0 and damage > 0: style = 1 if colour.r > colour.b else 2
	_paint.set_shader_parameter("style", style)
	if look in CLINIC:
		Clinic.dress(self)
	if lob_from != Vector3.INF:
		Fx.sound(get_parent(), "lob", grand, -11.0, 0.15)
	elif not harmless and warn >= 0.6 and (beam > 0.0 or drop == "pillar"):
		Fx.sound(get_parent(), "lock-on", grand, -13.0, 0.8)
	if drop != "":
		_thing = _make_thing()
		_thing.visible = false
		if drop == "pillar":
			_sight = Fx.pillar(self, Fx.SIGHT, colour, 0.5, 12.0, Vector3.ZERO, true)
	if beam > 0.0 and look != "scalpel":
		_build_beam()

func _build_beam() -> void:
	_bar = Node3D.new()
	add_child(_bar)
	_bar.visible = false
	match look:
		"wall":
			var Combat := preload("res://scripts/render/combat_mesh.gd")
			_beam = Combat.drawn(Combat.slab(), Combat.solid(colour, colour.lerp(Color.WHITE, 0.7)))
			_beam.scale = Vector3(0.82, 1.85, length)
			_beam.position = Vector3(0.0, 1.0, length * 0.5)
			_bar.add_child(_beam)
			var wall_core := Combat.drawn(Combat.slab(), Combat.solid(colour.lerp(Color.WHITE, 0.55), Color.WHITE))
			wall_core.scale = Vector3(0.35, 0.72, 0.96)
			_beam.add_child(wall_core)
			if not Combat.cheap():
				var wall_shell := Combat.drawn(Combat.slab(), Combat.husk(colour, colour.lerp(Color.WHITE, 0.3)))
				wall_shell.scale = Vector3(1.15, 1.04, 1.02)
				_beam.add_child(wall_shell)
			Fx.beam(_bar, Fx.LASER, colour, width * 1.6, length, Vector3(0, 0.3, 0), true)
			for z in [0.0, length]:
				Fx.glow(_bar, Fx.FLARE, colour, 2.2, Vector3(0, 1.0, z))
		"cut":
			_beam = Fx.beam(_bar, Fx.CUT, colour, width * 1.3, length, Vector3(0, beam, 0))
		"bolt":
			_beam = Fx.beam(_bar, Fx.BOLT, colour, width * 2.2, length, Vector3(0, beam, 0))
			Fx.beam(_bar, Fx.STREAK, colour, width * 1.2, length, Vector3(0, beam, 0), true)
		_:
			_beam = Fx.beam(_bar, Fx.LASER, colour, width * 2.4, length, Vector3(0, beam, 0))
			_sight = Fx.beam(self, Fx.SIGHT, colour, 0.45, length, Vector3(0, beam, 0), true)
			_tip = Fx.glow(_bar, Fx.FLARE, colour, width * 2.6, Vector3(0, beam, length))
			_root = Fx.glow(_bar, Fx.FLARE, colour, width * 3.0, Vector3(0, beam, minf(start, length * 0.5)))

func _make_thing() -> Node3D:
	var t := Node3D.new()
	add_child(t)
	var s := radius
	match drop:
		"crate":
			var k := s * 1.1
			Fx.bit(t, "box", Vector3.ONE * k, Color("8a6a40"), Vector3.ZERO, false)
			for y in [-0.45, 0.45]:
				Fx.bit(t, "box", Vector3(k * 1.06, k * 0.14, k * 1.06), Color("4a3a28"), Vector3(0, y * k, 0), false)
			for x in [-0.45, 0.45]:
				for z in [-0.45, 0.45]:
					Fx.bit(t, "box", Vector3(k * 0.14, k * 1.04, k * 0.14), Color("4a3a28"), Vector3(x * k, 0, z * k), false)
			Fx.bit(t, "box", Vector3(k * 1.04, k * 0.16, k * 1.04), colour)
			Fx.pillar(t, Fx.STREAK, colour, k, 4.0, Vector3.ZERO, true, 0.6).rotation.x = PI / 2
		"saw" when look == "saw":
			Clinic.make_saw(self, t)
		"case" when not grand:
			Clinic.Kit.make(t, "case", colour, 1.1)
		"coin" when not grand:
			Clinic.Kit.make(t, "coin", colour, 1.6).rotation.x = PI / 2
			Fx.glow(t, Fx.HALO, Color("ffc840"), 2.0)
		"missile" when not grand:
			Clinic.Kit.make(t, "missile", colour, 1.5).rotation.x = PI / 2
			Fx.ShotFx.glow(t, Fx.ShotFx.PLASMA, Color("ffb040"), 1.2, Vector3(0, 0.9, 0))
			Fx.pillar(t, Fx.STREAK, Color("ffb040"), 0.7, 5.0, Vector3(0, 0.8, 0), true).rotation.x = PI / 2
		"blob" when not grand and lob_from != Vector3.INF:
			Fx.ShotFx.glow(t, Fx.ShotFx.GOO, colour, 1.6)
		"saw":
			Fx.bit(t, "cyl", Vector3(s * 1.6, 0.08, s * 1.6), Color("b0b8c0"), Vector3.ZERO, false)
			Fx.bit(t, "cyl", Vector3(s * 0.6, 0.14, s * 0.6), colour)
			for i in 12:
				var b := Fx.bit(t, "box", Vector3(0.25, 0.07, 0.4), colour.lerp(Color.WHITE, 0.6), Fx.way(i * TAU / 12) * s * 0.82)
				b.rotation.y = i * TAU / 12 + 0.6
			Fx.wave(t, Fx.WHIRL, colour, s * 1.1, Vector3(0, 0.1, 0), true)
		"pillar":
			_beam = Fx.pillar(t, Fx.PILLAR, colour, s * 2.6, 16.0)
			Fx.glow(t, Fx.FLARE, colour, s * 2.4, Vector3(0, 0.6, 0))
			Fx.wave(t, Fx.POOL, colour, s * 2.2, Vector3(0, 0.1, 0), true, 0.8)
		"missile":
			Fx.bit(t, "cyl", Vector3(0.3, 1.0, 0.3), Color("9098a0"), Vector3.ZERO, false)
			Fx.bit(t, "cone", Vector3(0.32, 0.4, 0.32), colour, Vector3(0, -0.7, 0)).rotation.x = PI
			for i in 2:
				Fx.bit(t, "box", Vector3(0.7, 0.25, 0.05), colour, Vector3(0, 0.4, 0)).rotation.y = i * PI / 2
			Fx.glow(t, Fx.ORB, Color("ffb040"), 1.0, Vector3(0, 0.7, 0))
			Fx.pillar(t, Fx.STREAK, Color("ffb040"), 0.6, 5.0, Vector3(0, 0.6, 0), true).rotation.x = PI / 2
		"coin":
			var c := Fx.bit(t, "cyl", Vector3(0.8, 0.12, 0.8), Color("ffc840"))
			c.rotation.x = PI / 2
			Fx.bit(t, "cyl", Vector3(0.5, 0.16, 0.5), Color("c88a20")).rotation.x = PI / 2
			Fx.glow(t, Fx.HALO, Color("ffc840"), 2.0)
		"container":
			Fx.bit(t, "box", Vector3(width, 2.2, length), Color("b8602c"), Vector3(0, 1.1, length * 0.5), false)
			for i in 6:
				Fx.bit(t, "box", Vector3(width + 0.1, 2.0, 0.12), Color("8a4420"), Vector3(0, 1.1, 0.25 + i * (length - 0.5) / 5), false)
		"case":
			Fx.bit(t, "box", Vector3(0.8, 0.5, 0.6), Color("c8642a"), Vector3.ZERO, false)
			Fx.bit(t, "box", Vector3(0.84, 0.54, 0.1), Color("202020"), Vector3.ZERO, false)
		"mine":
			Fx.bit(t, "cyl", Vector3(0.8, 0.2, 0.8), Color("3a3e48"), Vector3(0, -0.15, 0), false)
			Fx.bit(t, "cyl", Vector3(0.86, 0.06, 0.86), colour, Vector3(0, -0.15, 0))
			_tip = Fx.glow(t, Fx.ORB, colour, 0.9, Vector3(0, 0.1, 0))
		_:
			var k := clampf(s * 1.1, 0.8, 1.8)
			Fx.glow(t, Fx.ORB, colour, k)
			if lob_from == Vector3.INF:
				Fx.pillar(t, Fx.STREAK, colour, k * 0.6, 5.0, Vector3.ZERO, true).rotation.x = PI / 2
	return t

## What shows the moment the zone goes live.
func _ignite() -> void:
	var host := get_parent()
	var at := global_position
	var d := Fx.way(rotation.y)
	if _sight != null:
		_sight.queue_free()
		_sight = null
	if harmless or damage <= 0:
		return
	if look in CLINIC:
		Clinic.ignite(self)
		return
	match shape:
		LANE:
			match look:
				"cut":
					Fx.cut(host, at + Vector3.UP * beam, at + d * length + Vector3.UP * beam, colour, width * 2.0, 0.5)
					_bar.visible = false
					for i in 6:
						Fx.spray(host, at + d * length * randf() + Vector3.UP * beam, colour, 2, 7.0)
				"wall":
					pass
				"bolt":
					Fx.flash(host, at + d * length * 0.5 + Vector3.UP * beam, colour, 4.0, 0.25)
					for i in 8:
						Fx.spray(host, at + d * length * randf() + Vector3.UP * beam, colour, 2, 8.0)
				"quake":
					for i in int(clampf(length / 1.6, 3, 8)):
						var p := at + d * (i + 0.5) * 1.6
						Fx.chunks(host, p + Vector3.UP * 0.2, Color(0.35, 0.3, 0.28), 2, 3.0, 0.35)
						Fx.puff(host, p + Vector3.UP * 0.4, Vector3.UP * 2.0, Fx.DUST, width * 0.8)
						Fx.spray(host, p + Vector3.UP * 0.2, colour, 3, 9.0, Vector3.ZERO, 3.0)
					Fx.scorch_lane(host, at, d, length, width * 1.2, colour)
				_ when beam > 0.0:
					Fx.flash(host, at + d * start + Vector3.UP * beam, colour, width * (5.0 if grand else 3.0), 0.25)
					Fx.spray(host, at + d * start + Vector3.UP * beam, colour, 10, 10.0, d)
				_ when not grand:
					pass
				_:
					if drop == "container":
						Fx.impact(host, at + d * length * 0.5, colour, 2.2)
					elif style == 2:
						for i in 10:
							Fx.spray(host, at + d * length * randf() + Vector3.UP * 0.2, colour.lerp(Color.WHITE, 0.4), 2, 6.0, d, 2.0)
					elif style == 0:
						for i in 5:
							var p := at + d * length * (i + 0.5) / 5.0
							Fx.blast(host, p + Vector3.UP * 0.6, colour, width * 1.3, 0.3, {"delay": i * 0.03})
							Fx.chunks(host, p + Vector3.UP * 0.2, Color(0.35, 0.33, 0.33), 2, 5.0)
		CONE:
			if not puffs:
				Fx.slash(host, at, d, colour, radius, arc, 0.4 if grand else 0.25)
				if grand:
					for i in 5:
						Fx.spray(host, at + d.rotated(Vector3.UP, (i - 2) * arc * 0.4) * radius * 0.8 + Vector3.UP * 0.8, colour, 2, 8.0)
		SQUARE:
			if grand and (drop != "" or randf() < 0.3):
				Fx.rise(host, at, colour, radius, 5, 8.0, Fx.Bits.SPARK)
				if drop == "pillar":
					Fx.shock(host, at, colour, radius * 1.5)
					Fx.chunks(host, at + Vector3.UP * 0.3, colour, 6, 5.0, 0.25)
		DISC:
			if drop == "coin":
				Fx.flash(host, at + Vector3.UP * 0.4, colour, 1.8, 0.2)
				Fx.spray(host, at + Vector3.UP * 0.3, colour, 4, 6.0)
			elif look == "bolt":
				Fx.arcs(host, at + Vector3.UP * (2.0 if grand else 1.0), colour, radius * 1.1, 8 if grand else 5)
				Fx.shock(host, at, colour, radius * 1.2, 0.35)
				Fx.flash(host, at + Vector3.UP * 1.5, colour, radius * 1.6, 0.25)
				Fx.spray(host, at + Vector3.UP, colour, 14 if grand else 6, 10.0)
			elif not grand:
				if drop != "" or look == "quake":
					Fx.shock(host, at, colour, radius * 1.1, 0.3)
					Fx.blast(host, at + Vector3.UP * 0.4, colour, radius * 1.6, 0.25)
					if drop == "blob":
						Fx.chunks(host, at + Vector3.UP * 0.3, colour, 8, 5.0, 0.25)
						Fx.spray(host, at + Vector3.UP * 0.3, colour, 8, 8.0, Vector3.ZERO, 2.0)
					elif drop == "case":
						Fx.chunks(host, at + Vector3.UP * 0.3, Color("c8642a"), 8, 5.0, 0.3)
						Fx.dust(host, at, radius, 5)
					elif drop == "missile":
						Fx.spray(host, at + Vector3.UP * 0.3, colour, 10, 9.0)
						Fx.puff(host, at + Vector3.UP * 0.6, Vector3.UP * 1.5, Fx.SMOKE, 1.4, 0.7)
						Fx.scorch(host, at, colour, radius, 1.5)
			elif look == "splash":
				Fx.shock(host, at, colour, radius * 1.4, 0.5)
				Fx.spray(host, at + Vector3.UP * 0.3, colour.lerp(Color.WHITE, 0.3), 30, 12.0, Vector3.ZERO, 3.0)
				Fx.dust(host, at, radius, 10, colour.lerp(Color.WHITE, 0.3), 1.6)
				Fx.chunks(host, at + Vector3.UP * 0.3, Color(0.3, 0.32, 0.3), 10, 6.0, 0.4)
			elif style == 1:
				Fx.blast(host, at + Vector3.UP * 0.6, colour, radius * 2.4, 0.35)
				Fx.shock(host, at, colour, radius * 1.3)
				Fx.spray(host, at + Vector3.UP * 0.3, colour, 12, 10.0, Vector3.ZERO, 2.5)
				Fx.chunks(host, at + Vector3.UP * 0.3, colour, 5, 4.0, 0.25)
			elif drop == "crate":
				Fx.impact(host, at, colour, radius, Color("8a6a40"))
				Fx.chunks(host, at + Vector3.UP * 0.6, Color("a07a48"), 8, 6.0, 0.4)
			elif style == 6:
				_wall = Fx.wave(self, Fx.WHIRL, colour, radius, Vector3(0, 1.0, 0))
				Fx.wave(self, Fx.WHIRL, colour, radius * 0.7, Vector3(0, 1.8, 0), true, 0.6)
				Fx.shock(host, at, colour, radius * 1.2)
			elif look == "steam":
				Fx.dust(host, at, radius, 14, colour, 2.0)
			elif live < 1.0:
				Fx.impact(host, at, colour, radius)
		RING:
			if grand:
				var Combat := preload("res://scripts/render/combat_mesh.gd")
				_wall = Combat.drawn(Combat.ring_wall(gaps), Combat.solid(colour, colour.lerp(Color.WHITE, 0.7)))
				_wall.scale = Vector3(radius * 0.92, 1.1, radius * 0.92)
				add_child(_wall)
				var wall_core := Combat.drawn(Combat.hoop(), Combat.solid(colour.lerp(Color.WHITE, 0.4), Color.WHITE))
				wall_core.position = Vector3(0.0, 0.55, 0.0)
				wall_core.scale = Vector3(0.96, 0.45, 0.96)
				_wall.add_child(wall_core)

## What keeps showing while the zone is live.
func _burn(delta: float, left: float) -> void:
	var host := get_parent()
	var age := _age - warn
	_paint.set_shader_parameter("age", age)
	var out := clampf(left / clampf(live * 0.5, 0.05, 0.2), 0.0, 1.0)
	if look in CLINIC:
		if not harmless:
			Clinic.burn(self, delta, out)
		return
	if _beam != null and look != "cut":
		# Fires wide, then settles.
		_beam.material_override.set_shader_parameter("power", out * (1.0 + 0.6 * maxf(0.0, 1.0 - age / 0.15)))
	if _wall != null and shape == DISC:
		_wall.scale = Vector3(radius * 2.0, 1, radius * 2.0) * (0.6 + 0.4 * out)
	elif _wall != null:
		_wall.scale = Vector3(radius, 1.8 * out + 0.01, radius)
	_tick -= delta
	if _tick > 0.0 or harmless:
		return
	_tick = 0.06 if Fx.Bits.Graphics.full_effects else 0.12
	var at := global_position
	var d := Fx.way(rotation.y)
	if beam > 0.0:
		match look:
			"wall":
				Fx.mote(host, at + d * length * randf() + Vector3.UP * randf() * 2.0, Vector3.UP * 2.0 - drift * 0.3, colour, 0.5, 0.25, Fx.Bits.CHUNK)
			"cut", "bolt":
				pass
			_:
				if _tip != null:
					var reach := Fx.reach(self, at + d * start, d, length - start, true) + start if grand else length
					_tip.position.z = reach
					Fx.spray(host, at + d * reach + Vector3.UP * beam, colour, 3, 9.0, -d)
					if randf() < 0.4:
						Fx.spray(host, at + d * randf() * reach + Vector3.UP * beam, colour, 1, 5.0)
	elif not grand:
		pass
	elif shape == RING:
		for i in 3:
			var a := randf() * TAU
			if gaps > 0.0 and fposmod(a / TAU * gaps, 1.0) < 0.35:
				continue
			var w := Fx.way(rotation.y + a)
			if look == "bolt":
				Fx.spray(host, at + w * radius + Vector3.UP * 0.5, colour, 2, 8.0, w)
			else:
				Fx.puff(host, at + w * radius + Vector3.UP * 0.3, w * 2.0 + Vector3.UP, Fx.DUST.lerp(colour, 0.3), 0.9, 0.5, 0.6)
	elif look == "steam":
		Fx.puff(host, at + Fx.way(randf() * TAU) * radius * randf() + Vector3.UP * 0.4, Vector3.UP * 3.0, colour, 1.6, 0.7, 0.7)
	elif shape == DISC and style == 1 and randf() < 0.35:
		Fx.rise(host, at, colour, radius * 0.8, 1, 3.0)
	elif shape == LANE and style == 2:
		Fx.spray(host, at + d * length * randf() + Vector3.UP * 0.2, colour.lerp(Color.WHITE, 0.5), 2, 5.0, d, 1.5)
	elif shape == LANE and style == 1 and randf() < 0.5:
		Fx.rise(host, at + d * length * randf(), colour, 0.3, 1, 4.0)
	elif style == 4:
		for i in 3:
			var w := Fx.way(randf() * TAU)
			var far := randf_range(4.0, maxf(minf(radius, 14.0), 4.5))
			Fx.mote(host, at + w * far + Vector3.UP * randf_range(0.3, 1.5), w * signf(push) * 10.0, colour, 0.35, 0.08, Fx.Bits.SPARK)
	elif style == 6:
		var w := Fx.way(randf() * TAU)
		Fx.spray(host, at + w * radius * 0.9 + Vector3.UP * 0.6, colour, 2, 10.0, w.cross(Vector3.UP))

func _physics_process(delta: float) -> void:
	# A warning or attack tied to a frozen or stunned enemy waits with it.
	if (_owned or _follows) and is_instance_valid(owner_foe if _owned else follow):
		var tied: Node = owner_foe if _owned else follow
		if tied.get("drag") == 0.0 and float(tied.get("health")) > 0.0:
			return
	if not _fell and drop != "" and drop != "pillar" and lob_from == Vector3.INF and warn - _age < 0.6:
		_fell = true
		Fx.sound(get_parent(), "fall", grand, -12.0, 0.4)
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
		if grand and _bar != null and _sight != null and randf() < 0.5:
			Fx.gather(get_parent(), global_position + Fx.way(rotation.y) * start + Vector3.UP * beam, colour, 2.5, 1)
		if look == "saw":
			Clinic.hang_saw(self, t, delta)
			return
		if _thing != null:
			if lob_from != Vector3.INF:
				_thing.visible = true
				_thing.global_position = lob_from.lerp(global_position, t) + Vector3.UP * sin(t * PI) * 3.0
			elif drop != "pillar" and t > 0.5:
				_thing.visible = true
				_thing.position.y = (1.0 - t) * 2.0 * 10.0 + 0.3
			if drop != "container":
				_thing.rotation.y += delta * 12.0
			if _thing.visible and drop in ["blob", "mine"] and lob_from != Vector3.INF and (grand or randf() < 0.5):
				Fx.mote(get_parent(), _thing.global_position, Vector3.ZERO, colour, 0.25, 0.7)
				if not grand and randf() < 0.4:
					Fx.chunks(get_parent(), _thing.global_position, colour, 1, 1.0, 0.16)
			elif not grand and _thing.visible and drop == "missile" and randf() < 0.5:
				Fx.puff(get_parent(), _thing.global_position + Vector3.UP, Vector3.UP, Color(0.55, 0.55, 0.58), 0.7, 0.5, 0.6)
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
		_ignite()
		_voice()
		if on_fire.is_valid():
			on_fire.call()
	var left := warn + live - _age
	if left <= 0.0:
		if is_instance_valid(_hum):
			_hum.queue_free()
		queue_free()
		return
	if shape == RING and grow > 0.0:
		radius += grow * delta
		_mark.scale = Vector3(radius * 2.0, 1, radius * 2.0)
		_paint.set_shader_parameter("extent", Vector2(radius, radius))
		_paint.set_shader_parameter("inner", maxf(0.0, 1.0 - thick / radius))
	_paint.set_shader_parameter("fade", clampf(left / clampf(live * 0.6, 0.08, 0.25), 0.0, 1.0))
	if _thing != null and drop == "pillar":
		var k := clampf(left / minf(maxf(live, 0.01), 0.3), 0.05, 1.0)
		_thing.scale = Vector3(k, 1, k)
	elif _thing != null and drop == "mine":
		_tip.scale = Vector3.ONE * (0.6 + 0.6 * absf(sin(_age * (6.0 + 10.0 / maxf(left, 0.3)))))
	_burn(delta, left)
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
	if damage > 0 and Fx.hurt(_player, damage, off if off.length() > 0.05 else Fx.way(rotation.y), owner_foe if owner_foe != null else (self if grand else null)):
		_done = once

func end() -> void:
	if is_instance_valid(_hum):
		_hum.queue_free()
	live = minf(live, maxf(_age - warn, 0.0) + 0.2)

func _holds(off: Vector3) -> bool:
	var d := off.length()
	var bulk := Fx.bulk(_player)
	var pad := 0.2 + bulk
	match shape:
		DISC:
			return d < radius + 0.1 + bulk
		RING:
			if gaps > 0.0 and fposmod(angle_difference(rotation.y, Fx.yaw(off)) / TAU * gaps, 1.0) < 0.35:
				return false
			return d < radius + pad and d > radius - thick - pad
		CONE:
			return d < radius + pad and (d < 0.6 + bulk or absf(angle_difference(rotation.y, Fx.yaw(off))) < arc + 0.1 + bulk / maxf(d, 0.6))
	var l := off.rotated(Vector3.UP, -rotation.y)
	if shape == SQUARE:
		return absf(l.x) < radius + bulk and absf(l.z) < radius + bulk
	return absf(l.x) < width * 0.5 + pad and l.z > -pad and l.z < length + pad

func _blow(delta: float) -> void:
	_puff -= delta
	if _puff > 0.0:
		return
	_puff = 0.03
	var d := Fx.way(rotation.y + randf_range(-arc, arc) * 0.9)
	Fx.puff(get_parent(), global_position + d * 0.6 + Vector3.UP * 0.9, d * radius * 3.2, colour.lerp(Color.WHITE, randf() * 0.5), 0.9, 0.45, 0.85)
	Fx.spray(get_parent(), global_position + d + Vector3.UP * 0.9, colour, 1, radius * 2.0, d * 3.0, 0.2)

## What the zone sounds like as it goes live.
func _voice() -> void:
	var host := get_parent()
	if drop == "mine":
		Fx.sound(host, "mine-set", false, -12.0, 0.3)
		return
	if harmless:
		return
	var id := ""
	var held := false
	if push != 0.0 and damage <= 0:
		id = "pull" if push < 0.0 else "push"
		held = true
	elif puffs:
		id = "spray"
		held = true
	elif look == "steam":
		id = "steam"
	elif look == "splash" or (churn != 0.0 and damage <= 0):
		id = "splash-big" if grand else "splash"
	elif damage <= 0:
		return
	elif look in ["cut", "scalpel"] or (shape == CONE):
		return
	elif look in ["bolt", "defib"]:
		id = "zap"
	elif look == "quake":
		id = "quake-line" if shape == LANE else "slam"
	elif look == "wall":
		id = "firewall"
	elif beam > 0.0:
		id = "beam" if live < 0.8 else ("beam-long" if live < 2.5 else "beam-huge")
		held = live >= 0.8
	elif shape == RING:
		id = "shockwave"
	elif style == 6:
		id = "whirl"
		held = true
	elif drop == "coin":
		id = "foe-coin"
	elif drop == "crate":
		id = "break-wood"
	elif drop == "saw":
		id = "saw"
	elif drop == "pillar":
		id = "pillar"
	elif drop in ["container", "case"]:
		id = "slam" if drop == "container" else "break-plastic"
	elif shape == SQUARE:
		id = "grid"
	elif churn != 0.0:
		id = ("flood" if shape == LANE else "splash") if style == 2 else "sizzle"
	elif drop != "":
		id = "blast-small"
	elif grand and live < 1.0:
		return
	else:
		id = "blast-small"
	if held:
		_hum = Fx.sound(self, id, false, -9.0 if grand else -12.0, 0.3)
		if _hum != null:
			_hum.process_mode = Node.PROCESS_MODE_INHERIT
	else:
		Fx.sound(host, id, grand, -13.0 if id in ["sizzle", "foe-coin"] else -11.0, 0.3 if id == "sizzle" else 0.14)
