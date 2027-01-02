extends RefCounted
## The Chief Surgeon's own effects. Deep colours and heavy ink keep them clear on the white clinic floor.

const Fx := preload("res://scripts/render/foes/foe_fx.gd")
const Kit := preload("res://scripts/render/foes/shot_kit.gd")
const Prop := preload("res://scripts/render/foes/clinic_prop.gd")
const FLAT: Shader = preload("res://scripts/render/foes/clinic_flat.gdshader")
const Combat := preload("res://scripts/render/combat_mesh.gd")
const ROD: Shader = preload("res://scripts/render/foes/foe_beam.gdshader")

enum { INCISION, GUIDE, FAN, BOLT, INFUSE, GLINT, CROSS, CHARGE }
enum { LANE, TARGET, CHARGE_MARK, PULSE, PULSE_WALL, SEAL, SEAL_WALL, SCAR, SHOCK, WHIRL, SHADOW, RETICLE }

const RED := Color("e8104a")
const VIOLET := Color("8a2be2")
const BLUE := Color("1f4dff")
const GOLD := Color("ffb000")
const GREEN := Color("0aa85a")
const CYAN := Color("00b4e6")

static func paint(shader: Shader, kind: int, c: Color, c2 := CYAN, shared := false) -> ShaderMaterial:
	var key := "clinic%d%d%s%s" % [shader.get_instance_id(), kind, c.to_html(false), c2.to_html(false)]
	if shared and Fx._paints.has(key):
		return Fx._paints[key]
	var m := Fx.paint(shader, kind, c)
	m.set_shader_parameter("second", c2)
	if shared:
		Fx._paints[key] = m
	return m

static func beam(parent: Node, kind: int, c: Color, width: float, length := 1.0, c2 := CYAN) -> MeshInstance3D:
	var n := Fx.drawn(parent, "orb", Fx.paint(ROD, kind, c, false, 1.0), Vector3(width, width, length))
	n.mesh = Combat.rod()
	n.material_override = Fx.paint(ROD, kind, c, false, 1.0)
	var core := Combat.drawn(Combat.rod(), Combat.solid(c.lerp(Color.WHITE, 0.7), Color.WHITE))
	core.name = "BeamCore"
	core.scale = Vector3(0.38, 0.38, 0.98)
	n.add_child(core)
	if not Combat.cheap():
		for i in 3:
			var ring := Combat.drawn(Combat.hoop(), Combat.solid(c, c2))
			ring.rotation.x = PI * 0.5
			ring.position = Vector3(0.0, 0.0, -0.28 + 0.28 * float(i))
			ring.scale = Vector3(1.16, 1.16, 0.04)
			n.add_child(ring)
	return n

static func glow(parent: Node, kind: int, c: Color, size: float, at := Vector3.ZERO, c2 := CYAN) -> MeshInstance3D:
	var n := Combat.drawn(Combat.sphere(), Combat.shell(c, c.lerp(c2, 0.35)))
	n.scale = Vector3.ONE * size
	n.position = at
	parent.add_child(n)
	return n

static func disc(parent: Node, kind: int, c: Color, radius: float, y := 0.1, c2 := CYAN) -> MeshInstance3D:
	var m := paint(FLAT, kind, c, c2)
	m.set_shader_parameter("extent", Vector2(radius, radius))
	return Fx.drawn(parent, "plane", m, Vector3(radius * 2.0, 1, radius * 2.0), Vector3(0, y, 0))

static func prop(host: Node, at: Vector3, life: float, step: Callable, keep := true) -> Node3D:
	var n = Prop.new()
	n.life = life
	n.step = step
	if keep:
		n.add_to_group(Fx.LEFTOVER)
		host.add_child(n)
		n.global_position = at
	else:
		Fx.add(host, n, at)
	step.call(n, 0.0, 0.0)
	return n

static func burst(host: Node, at: Vector3, kind: int, c: Color, size: float, t := 0.35, c2 := CYAN, delay := 0.0) -> void:
	Fx._play(host, at, t, {"delay": delay}, func(b): return glow(b, kind, c, size, Vector3.ZERO, c2))

static func shock(host: Node, at: Vector3, c: Color, radius: float, t := 0.45, c2 := CYAN, delay := 0.0) -> void:
	Fx._play(host, Fx.flat(at), t, {"delay": delay, "grow": Vector2(0.28, 1.0), "fade": true}, func(b):
		var ring := Combat.drawn(Combat.hoop(), Combat.solid(c, c.lerp(c2, 0.45)))
		ring.scale = Vector3(radius * 0.9, 0.9, radius * 0.9)
		ring.position = Vector3(0.0, 0.34, 0.0)
		b.add_child(ring)
		var heart := Combat.drawn(Combat.hoop(), Combat.solid(c.lerp(Color.WHITE, 0.4), Color.WHITE))
		heart.scale = Vector3(0.9, 0.5, 0.9)
		ring.add_child(heart)
		if not Combat.cheap():
			var shell := Combat.drawn(Combat.hoop(), Combat.husk(c, c2))
			shell.scale = Vector3(1.08, 0.6, 1.08)
			ring.add_child(shell)
		return ring
	)

static func bolt(host: Node, from: Vector3, to: Vector3, width := 1.8, t := 0.3, delay := 0.0) -> void:
	Fx._play(host, from, t, {"delay": delay, "fade": true}, func(b):
		var m := beam(b, BOLT, BLUE, width, 1.0, GOLD)
		Fx.lay(m, from, to, width)
		return m)

static func arcs(host: Node, at: Vector3, reach: float, n: int) -> void:
	for i in n:
		bolt(host, at, Fx.flat(at) + Fx.way(i * TAU / n + randf()) * reach * randf_range(0.7, 1.0) + Vector3.UP * 0.2, 2.0, 0.35, i * 0.015)

static func bits(host: Node, at: Vector3, c: Color, n: int, speed: float, kind: int, size := 0.4, t := 0.7) -> void:
	var p = Fx._bits(host)
	if p == null:
		return
	for i in Fx.Bits.count(n):
		var v := Fx.way(randf() * TAU) * speed * randf_range(0.5, 1.2) + Vector3.UP * randf_range(0.5, 3.0)
		p.emit(kind, at, v, t * randf_range(0.7, 1.2), size * randf_range(0.7, 1.3), c, 0.0, 3.0)

## Repaints a zone's floor mark in the clinic style.
static func dress(z) -> void:
	var m: ShaderMaterial
	match z.look:
		"scalpel":
			m = paint(FLAT, LANE, RED)
			z._sight = beam(z, GUIDE, RED, 0.6, z.length)
			z._sight.position = Vector3(0, z.beam, z.length * 0.5)
		"saw":
			m = paint(FLAT, TARGET, RED)
		"defib":
			m = paint(FLAT, PULSE if z.shape == z.RING else CHARGE_MARK, BLUE, GOLD)
		"mend":
			m = paint(FLAT, SEAL, GREEN, CYAN)
	m.set_shader_parameter("extent", z._paint.get_shader_parameter("extent"))
	m.set_shader_parameter("gaps", z.gaps)
	m.set_shader_parameter("age", 0.0)
	z._paint = m
	z._mark.material_override = m
	z._mark.position.y = 0.09

static func make_saw(z, t: Node3D) -> void:
	var tilt := Node3D.new()
	tilt.rotation.x = 0.35
	t.add_child(tilt)
	var s := Kit.make(tilt, "saw", RED, z.radius / 1.6)
	s.name = "Blade"
	disc(tilt, WHIRL, RED, z.radius * 1.35, -0.1)
	z._wall = disc(z, SHADOW, RED, z.radius, 0.11)
	z._tip = Fx.pillar(t, Fx.STREAK, RED, z.radius, 6.0, Vector3.ZERO, true)
	z._tip.rotation.x = PI / 2

## The saw hangs over its mark, spins up and drops.
static func hang_saw(z, t: float, delta: float) -> void:
	var thing: Node3D = z._thing
	thing.visible = true
	var tilt: Node3D = thing.get_child(0)
	var grow := minf(t * 4.0, 1.0)
	var drop := clampf((t - 0.72) / 0.28, 0.0, 1.0)
	thing.position = Vector3(0, lerpf(3.0 + sin(t * 12.0) * 0.2, 0.5, drop * drop), 0)
	thing.scale = Vector3.ONE * maxf(grow, 0.01)
	tilt.rotation.x = 0.5 * (1.0 - drop)
	tilt.rotation.y += delta * 3.0
	tilt.get_child(0).rotation.y += delta * (8.0 + 25.0 * t)
	z._tip.visible = drop > 0.0
	z._wall.scale = Vector3.ONE * z.radius * 2.0 * (0.5 + 0.5 * t)
	z._wall.scale.y = 1.0

static func ignite(z) -> void:
	var host: Node = z.get_parent()
	var at: Vector3 = z.global_position
	var d := Fx.way(z.rotation.y)
	match z.look:
		"scalpel":
			var l: float = z.length
			var up := Vector3.UP * float(z.beam)
			Fx.sound(host, "cut", true, -9.0, 0.12)
			Fx._play(host, at + up, 0.7, {"yaw": z.rotation.y}, func(b):
				var m := beam(b, INCISION, RED, z.width * 2.6, l)
				m.position.z = l * 0.5
				return m)
			Fx._play(host, at + d * l * 0.5, 2.2, {"yaw": z.rotation.y, "delay": 0.12}, func(b):
				var m := paint(FLAT, SCAR, RED)
				m.set_shader_parameter("extent", Vector2(0.8, l * 0.5))
				return Fx.drawn(b, "plane", m, Vector3(1.6, 1, l), Vector3(0, 0.06, 0)))
			var run := prop(host, at + up, 0.3, func(n, t, _dt):
				n.global_position = at + up + Vector3.UP * 0.3 + d * l * minf(t * 2.1, 1.0)
				n.scale = Vector3.ONE * maxf(1.0 - smoothstep(0.5, 1.0, t), 0.01)
				if t < 0.5:
					Fx.spray(host, n.global_position, RED, 3, 10.0, -d * 0.5))
			run.rotation.y = z.rotation.y
			Kit.make(run, "scalpel", RED, 1.1).rotation.z = 0.3
			for i in 8:
				var p: Vector3 = at + d * l * (i + 0.5) / 8.0 + up
				Fx.spray(host, p, RED if i % 2 else CYAN, 3, 9.0)
				Fx.chunks(host, p, Color(0.8, 0.84, 0.88), 1, 4.0, 0.3)
		"saw":
			z._thing.visible = true
			z._thing.position.y = 0.5
			z._tip.visible = false
			z._wall.visible = false
			shock(host, at, RED, z.radius * 1.5, 0.4)
			burst(host, at + Vector3.UP, GLINT, RED, 3.2, 0.25)
			Fx.spray(host, at + Vector3.UP * 0.4, GOLD, 18, 12.0)
			Fx.chunks(host, at + Vector3.UP * 0.3, Color(0.85, 0.88, 0.9), 10, 6.0, 0.35)
			Fx.dust(host, at, z.radius, 8, Color(0.75, 0.78, 0.82), 1.2)
			Fx.scorch(host, at, RED, z.radius, 2.0)
			Fx.jolt(z, 0.08)
		"defib":
			if z.shape == z.RING:
				z._wall = Combat.drawn(Combat.ring_wall(z.gaps), Combat.solid(BLUE, GOLD))
				z._wall.scale = Vector3(z.radius, 1.6, z.radius)
				z.add_child(z._wall)
			else:
				arcs(host, at + Vector3.UP * 2.5, z.radius * 1.2, 10)
				shock(host, at, BLUE, z.radius * 1.6, 0.45, GOLD)
				burst(host, at + Vector3.UP * 2.0, GLINT, BLUE, 6.0, 0.3, GOLD)
				Fx.spray(host, at + Vector3.UP, GOLD, 24, 13.0)

static func burn(z, delta: float, out: float) -> void:
	var host: Node = z.get_parent()
	var at: Vector3 = z.global_position
	if z.look == "saw":
		z._thing.get_child(0).get_child(0).rotation.y += delta * 35.0
		z._thing.scale = Vector3.ONE * maxf(out, 0.01)
	elif z._wall != null:
		z._wall.scale = Vector3(z.radius, 2.4 * out + 0.01, z.radius)
	z._tick -= delta
	if z._tick > 0.0:
		return
	z._tick = 0.05 if Fx.Bits.Graphics.full_effects else 0.12
	if z.look == "saw":
		var w := Fx.way(randf() * TAU)
		Fx.spray(host, at + w * z.radius * 0.8 + Vector3.UP * 0.4, GOLD, 4, 12.0, w.cross(Vector3.UP))
	elif z.shape == z.RING:
		for n in Fx.Bits.count(2):
			var i := randi() % int(z.gaps)
			var a0: float = z.rotation.y + (i + 0.4) * TAU / z.gaps
			var a1: float = a0 + 0.55 * TAU / z.gaps
			var mid := (a0 + a1) * 0.5
			var lift := Vector3.UP * randf_range(0.6, 1.4)
			var from := a0 if n == 0 else mid
			bolt(host, at + Fx.way(from) * z.radius + lift, at + Fx.way(from + (mid - a0)) * z.radius + lift, 2.0, 0.15)
			var w := Fx.way(lerpf(a0, a1, randf()))
			Fx.spray(host, at + w * z.radius + lift, GOLD if randf() < 0.5 else BLUE, 3, 9.0, w)
