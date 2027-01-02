extends RefCounted
## Shared drawing and world helpers for themed enemies.

const MARK: Shader = preload("res://scripts/render/foes/foe_mark.gdshader")
const ShotFx := preload("res://scripts/render/test_shot_fx.gd")
const Combat := preload("res://scripts/render/combat_mesh.gd")
const Sfx := preload("res://scripts/render/test_sfx.gd")
const GROUP := "foe_fx"
const FLY := 0.7

static var _mats: Dictionary = {}
static var _meshes: Dictionary = {}

static func flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)

static func yaw(d: Vector3) -> float:
	return atan2(d.x, d.z)

static func way(a: float) -> Vector3:
	return Vector3(sin(a), 0.0, cos(a))

static func mat(c: Color, lit: bool = true) -> StandardMaterial3D:
	var key := "%s%s" % [c.to_html(), lit]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if lit:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	else:
		m.roughness = 0.8
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = 0.35
	if c.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mats[key] = m
	return m

static func mesh(kind: String) -> Mesh:
	if _meshes.has(kind):
		return _meshes[kind]
	var m: Mesh
	match kind:
		"ball":
			var s := SphereMesh.new(); s.radius = 0.5; s.height = 1.0; s.radial_segments = 12; s.rings = 6; m = s
		"cyl":
			var s := CylinderMesh.new(); s.top_radius = 0.5; s.bottom_radius = 0.5; s.height = 1.0; s.radial_segments = 12; s.rings = 1; m = s
		"cone":
			var s := CylinderMesh.new(); s.top_radius = 0.0; s.bottom_radius = 0.5; s.height = 1.0; s.radial_segments = 8; s.rings = 1; m = s
		"plane":
			var s := PlaneMesh.new(); s.size = Vector2.ONE; m = s
		"hoop":
			var s := TorusMesh.new(); s.inner_radius = 0.44; s.outer_radius = 0.5; s.rings = 32; s.ring_segments = 6; m = s
		_:
			m = BoxMesh.new()
	_meshes[kind] = m
	return m

static func bit(parent: Node, kind: String, size: Vector3, c: Color, at: Vector3 = Vector3.ZERO, lit: bool = true) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh(kind)
	n.material_override = mat(c, lit)
	n.scale = size
	n.position = at
	n.layers = 2
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(n)
	return n

static func add(host: Node, node: Node3D, at: Vector3) -> Node3D:
	node.add_to_group(GROUP)
	host.add_child(node)
	node.global_position = at
	return node

static func clear(tree: SceneTree) -> void:
	for n in tree.get_nodes_in_group(GROUP):
		n.remove_from_group(GROUP)
		n.queue_free()

static func mark(parent: Node, shape: int, extent: Vector2, c: Color) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh("plane")
	var m := ShaderMaterial.new()
	m.shader = MARK
	m.set_shader_parameter("colour", c)
	m.set_shader_parameter("shape", shape)
	m.set_shader_parameter("extent", extent)
	n.material_override = m
	n.scale = Vector3(extent.x * 2.0, 1.0, extent.y * 2.0)
	n.position.y = 0.07
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(n)
	return n

static func sparks(host: Node, at: Vector3, c: Color, d: Vector3 = Vector3.FORWARD) -> void:
	var cols: Array[Color] = [c.lerp(Color.WHITE, 0.7), c]
	ShotFx.sparks(host, at, d, cols)

## Bosses sound louder and lower.
static func sound(host: Node, id: String, grand := false, db := -10.0, gap := 0.1, pitch := 1.0) -> AudioStreamPlayer:
	return Sfx.cue(host, id, db + (3.0 if grand else 0.0), pitch * (0.85 if grand else 1.0), 0.07, gap)

static func jolt(host: Node, size: float) -> void:
	var cam := host.get_viewport().get_camera_3d()
	if cam != null and cam.has_method("jolt"):
		cam.call("jolt", size)

## Extra metres a larger player body reaches into attacks.
static func bulk(player: Node) -> float:
	var b: Variant = player.get("bulk") if player != null else null
	return float(b) if b != null else 0.0

static func guarded(player: Node) -> bool:
	if player == null:
		return true
	if player.dead or player.invulnerable or player.hit_invulnerable:
		return true
	return player.has_method("burst_safe") and bool(player.call("burst_safe"))

static func hitch(who: Node) -> void:
	if who != null and is_instance_valid(who) and who.get("hitch") != null:
		who.set("hitch", maxf(float(who.get("hitch")), 0.07))

static func hitch_pair(a: Node, b: Node) -> void:
	hitch(a)
	hitch(b)

static func hurt(player: Node3D, amount: int, push: Vector3, from: Node = null) -> bool:
	if player == null or amount <= 0 or guarded(player):
		return false
	var before: int = int(player.health)
	player.take_damage(player.foe_hit(amount), Vector2(push.x, push.z), 0.0, from)
	var landed: bool = player.dead or int(player.health) < before
	if landed and from != null and from.get("grand") == true:
		var attacker: Node = from
		if from.get("hitch") == null:
			var owner = from.get("owner_foe")
			if owner == null:
				owner = from.get("thrower")
			attacker = owner if owner != null else player.get_tree().get_first_node_in_group("boss")
		hitch_pair(attacker, player)
	return true

## Distance to the first wall or prop along a line. `skip` passes through breakables.
static func reach(from: Node3D, at: Vector3, d: Vector3, most: float, skip: bool = false) -> float:
	var space := from.get_world_3d().direct_space_state
	var o := Vector3(at.x, FLY, at.z)
	var gone := 0.0
	for i in 6:
		var q := PhysicsRayQueryParameters3D.create(o + d * gone, o + d * most, 1)
		q.exclude = _bodies(from)
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			return most
		gone = o.distance_to(hit.position)
		if skip and (hit.collider as Node).is_in_group("breakable"):
			gone += 0.6
			if gone >= most:
				return most
			continue
		return gone
	return gone

static var _skip: Array[RID] = []
static var _skip_frame := -1
static func _bodies(from: Node) -> Array[RID]:
	var f := Engine.get_physics_frames()
	if f != _skip_frame:
		_skip_frame = f
		_skip = []
		for g in ["enemy", "player"]:
			for n in from.get_tree().get_nodes_in_group(g):
				if n is CollisionObject3D:
					_skip.append(n.get_rid())
	return _skip

static func wall(from: Node3D, a: Vector3, b: Vector3) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(Vector3(a.x, FLY, a.z), Vector3(b.x, FLY, b.z), 1)
	q.exclude = _bodies(from)
	return from.get_world_3d().direct_space_state.intersect_ray(q)

static func inside(host: Node, at: Vector3, gap: float = 1.0) -> bool:
	var o = host.get("_debris_outline")
	if o == null or (o as PackedVector2Array).is_empty():
		return true
	var p := Vector2(at.x, at.z)
	return host._inside(o, p) and EnvShapes.wall_distance(o, p) > gap

static func bounds(host: Node) -> Rect2:
	var o = host.get("_debris_outline")
	if o == null or (o as PackedVector2Array).is_empty():
		return Rect2(-12, -10, 24, 20)
	return host._outline_bounds(o)

## A free floor spot near `at`.
static func spot(host: Node, at: Vector3, near: float, far: float, gap: float = 1.5) -> Vector3:
	for i in 24:
		var p := flat(at) + way(randf() * TAU) * randf_range(near, far)
		if inside(host, p, gap) and not (host.has_method("_is_taken") and host._is_taken(p, gap)):
			return p
	var mid = host.get("_middle")
	return mid if mid != null else Vector3.ZERO

## Pulls a point back inside the room toward `from`.
static func keep(host: Node, from: Vector3, to: Vector3, gap: float = 1.2) -> Vector3:
	to = flat(to)
	for i in 30:
		if inside(host, to, gap):
			return to
		to = to.move_toward(flat(from), 0.6)
	return flat(from)

static func smash(host: Node, at: Vector3, r: float) -> void:
	for n in host.get_tree().get_nodes_in_group("breakable"):
		var off: Vector3 = flat(n.global_position - at)
		if off.length() < r and n.has_method("take_damage") and not (n.get("kind") in ["mimic", "secret", "explosive-barrel", "toxic-barrel"]) and not str(n.get("kind")).ends_with("-wall") and not n.Models.info(n.kind).get("blast", false) and not n.is_queued_for_deletion():
			n.take_damage(50.0, Vector2(off.x, off.z).normalized())

# --- drawn effects ---

const BEAM: Shader = preload("res://scripts/render/foes/foe_beam.gdshader")
const GLOW: Shader = preload("res://scripts/render/foes/foe_glow.gdshader")
const WAVE: Shader = preload("res://scripts/render/foes/foe_wave.gdshader")
const Bits := preload("res://scripts/render/foes/foe_bits.gd")
const Burst := preload("res://scripts/render/foes/foe_burst.gd")
enum { LASER, CUT, TETHER, STREAK, PILLAR, SIGHT, BOLT, AIM }
enum { ORB, FLARE, BLAST, CLOUD, HALO }
enum { WALL, SLASH, CRESCENT, SHIELD, CURTAIN, SCORCH, SHOCK, WHIRL, POOL, SCORCH_LANE }
const DUST := Color(0.42, 0.4, 0.4)
const SMOKE := Color(0.22, 0.21, 0.23)
const LEFTOVER := "foe_leftover"

static var _paints: Dictionary = {}

static func paint(shader: Shader, kind: int, c: Color, shared := false, power := 1.0) -> ShaderMaterial:
	var key := "%d%d%s%.2f" % [shader.get_instance_id(), kind, c.to_html(), power]
	if shared and _paints.has(key):
		return _paints[key]
	var m := ShaderMaterial.new()
	m.shader = shader
	m.set_shader_parameter("kind", kind)
	m.set_shader_parameter("colour", c)
	m.set_shader_parameter("power", power)
	m.set_shader_parameter("seed", randf())
	if shared:
		_paints[key] = m
	return m

static func shape_mesh(kind: String) -> Mesh:
	if _meshes.has(kind):
		return _meshes[kind]
	var m: Mesh
	match kind:
		"quad":
			m = QuadMesh.new()
		"orb":
			m = Combat.sphere()
		"tube":
			# Open ring of radius 1 and height 1. u runs round from +z like the gap test in foe_zone.
			var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
			for i in 96:
				var q := [Vector2(i / 96.0, 0), Vector2((i + 1) / 96.0, 0), Vector2((i + 1) / 96.0, 1), Vector2(i / 96.0, 1)]
				for j in [0, 1, 2, 0, 2, 3]:
					var uv: Vector2 = q[j]
					st.set_uv(uv); st.set_normal(way(uv.x * TAU)); st.add_vertex(way(uv.x * TAU) + Vector3.UP * uv.y)
			m = st.commit()
		"sheet":
			# Upright sheet along z from 0 to 1.
			var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var q := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
			for j in [0, 1, 2, 0, 2, 3]:
				var uv: Vector2 = q[j]
				st.set_uv(uv); st.set_normal(Vector3.RIGHT); st.add_vertex(Vector3(0, uv.y, uv.x))
			m = st.commit()
		_:
			return mesh(kind)
	_meshes[kind] = m
	return m

static func drawn(parent: Node, kind: String, m: Material, size: Vector3, at := Vector3.ZERO) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = shape_mesh(kind)
	n.material_override = m
	n.scale = size
	n.position = at
	n.layers = 2
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.extra_cull_margin = 4.0
	parent.add_child(n)
	return n

static func glow(parent: Node, kind: int, c: Color, size: float, at := Vector3.ZERO, shared := true, power := 1.0) -> MeshInstance3D:
	var n := drawn(parent, "orb", paint(GLOW, kind, c, shared, power), Vector3.ONE * size, at)
	n.mesh = Combat.sphere()
	if kind != ORB:
		n.material_override = Combat.shell(c, c.lerp(Color.WHITE, 0.65))
		(n.material_override as ShaderMaterial).set_shader_parameter("glow", power)
	return n

## A beam from `at` running `length` along local +z.
static func beam(parent: Node, kind: int, c: Color, width: float, length: float, at := Vector3.ZERO, shared := false, power := 1.0) -> MeshInstance3D:
	var n := drawn(parent, "orb", paint(BEAM, kind, c, shared, power), Vector3(width, width, length), at + Vector3(0, 0, length * 0.5))
	n.mesh = Combat.rod()
	var core := Combat.drawn(Combat.rod(), Combat.solid(c.lerp(Color.WHITE, 0.75), Color.WHITE))
	core.name = "BeamCore"
	core.scale = Vector3(0.32, 0.32, 0.99)
	n.add_child(core)
	if not Combat.cheap():
		for i in 3:
			var ring := Combat.drawn(Combat.hoop(), Combat.solid(c, c.lerp(Color.WHITE, 0.55)))
			ring.name = "BeamRing%d" % i
			ring.rotation.x = PI * 0.5
			ring.position = Vector3(0.0, 0.0, -0.28 + 0.28 * float(i))
			ring.scale = Vector3(1.42, 1.42, 0.07)
			n.add_child(ring)
		var tip := Combat.drawn(Combat.shard(), Combat.solid(c.lerp(Color.WHITE, 0.4), Color.WHITE))
		tip.name = "BeamTip"
		tip.rotation.x = PI * 0.5
		tip.position = Vector3(0.0, 0.0, 0.52)
		tip.scale = Vector3(0.7, 0.55, 0.7)
		n.add_child(tip)
	return n

## An upright beam standing on `at`.
static func pillar(parent: Node, kind: int, c: Color, width: float, height: float, at := Vector3.ZERO, shared := false, power := 1.0) -> MeshInstance3D:
	var b := beam(parent, kind, c, width, height, at + Vector3.UP * height * 0.5, shared, power)
	b.rotation.x = -PI / 2
	return b

static func wave(parent: Node, kind: int, c: Color, radius: float, at := Vector3(0, 0.1, 0), shared := false, power := 1.0, mesh_kind := "plane") -> MeshInstance3D:
	# Shock and whirl rings are tubes. Floor marks and pools stay flat cards.
	if (kind == SHOCK or kind == WHIRL) and mesh_kind == "plane":
		var ring := Combat.drawn(Combat.hoop(), Combat.husk(c, c.lerp(Color.WHITE, 0.7)) if not Combat.cheap() else Combat.solid(c, c.lerp(Color.WHITE, 0.7)))
		ring.scale = Vector3(radius * 0.9, 0.95 if kind == SHOCK else 0.8, radius * 0.9)
		ring.position = at
		parent.add_child(ring)
		var heart := Combat.drawn(Combat.hoop(), Combat.solid(c.lerp(Color.WHITE, 0.45), Color.WHITE))
		heart.name = "WaveCore"
		heart.scale = Vector3(0.9, 0.5, 0.9)
		ring.add_child(heart)
		if not Combat.cheap():
			var shell := Combat.drawn(Combat.hoop(), Combat.husk(c, c.lerp(Color.WHITE, 0.35)))
			shell.name = "WaveShell"
			shell.scale = Vector3(1.08, 0.62, 1.08)
			ring.add_child(shell)
			for i in 5:
				var bit := Combat.drawn(Combat.shard(), Combat.solid(c, Color.WHITE))
				var yaw := float(i) * TAU / 5.0
				bit.position = Vector3(sin(yaw), 0.1, cos(yaw)) * 0.98
				bit.rotation = Vector3(0.75, yaw, 0.2)
				bit.scale = Vector3(0.22, 0.4, 0.22)
				ring.add_child(bit)
		return ring
	return drawn(parent, mesh_kind, paint(WAVE, kind, c, shared, power), Vector3(radius * 2.0, 1, radius * 2.0), at)

## Clears the leftovers of attacks when the room changes.
static func sweep(tree: SceneTree) -> void:
	for n in tree.get_nodes_in_group(LEFTOVER):
		n.queue_free()

## One-shot effect. It outlives the fight that made it.
static func burst(host: Node, at: Vector3, t: float) -> Node3D:
	var b = Burst.new()
	b.life = t
	b.add_to_group(LEFTOVER)
	host.add_child(b)
	b.global_position = at
	return b

static func _play(host: Node, at: Vector3, t: float, o: Dictionary, make_mesh: Callable) -> Node3D:
	if host == null or not host.is_inside_tree():
		return null
	var b = burst(host, at, t)
	var m: MeshInstance3D = make_mesh.call(b)
	b.delay = o.get("delay", 0.0)
	b.grow = o.get("grow", Vector2.ONE)
	b.fade = o.get("fade", false)
	b.rotation.y = o.get("yaw", 0.0)
	b.setup(m, t)
	return b

static func flash(host: Node, at: Vector3, c: Color, size := 2.0, t := 0.18, o := {}) -> void:
	var opts := {"fade": true, "grow": Vector2(1.0, 0.7)}
	opts.merge(o, true)
	_play(host, at, t, opts, func(b): return glow(b, FLARE, c, size, Vector3.ZERO, false))

static func blast(host: Node, at: Vector3, c: Color, size := 2.0, t := 0.35, o := {}) -> void:
	var opts := {"grow": Vector2(0.42, 1.12)}
	opts.merge(o, true)
	_play(host, at, t, opts, func(b): return glow(b, BLAST, c, size, Vector3.ZERO, false))
	if host != null and host.is_inside_tree() and Bits.Graphics.full_effects:
		var lamp := OmniLight3D.new()
		lamp.light_color = c
		lamp.light_energy = 3.2
		lamp.omni_range = size * 1.6
		lamp.shadow_enabled = false
		host.add_child(lamp)
		lamp.global_position = at + Vector3.UP * 0.4
		preload("res://scripts/render/env/env_lamp_map.gd").live(lamp)
		var tree := host.get_tree()
		tree.create_timer(0.22).timeout.connect(func() -> void:
			if is_instance_valid(lamp):
				lamp.queue_free())

static func shock(host: Node, at: Vector3, c: Color, radius := 2.0, t := 0.35, o := {}) -> void:
	var opts := {"grow": Vector2(0.28, 1.0), "fade": true}
	opts.merge(o, true)
	_play(host, flat(at), t, opts, func(b): return wave(b, SHOCK, c, radius))
	if host == null or not host.is_inside_tree() or not Bits.Graphics.full_effects:
		return
	var warp := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * radius * 2.1
	warp.mesh = plane
	var haze := ShaderMaterial.new()
	haze.shader = preload("res://scripts/render/test_warp.gdshader")
	haze.set_shader_parameter("warp", 0.008)
	warp.material_override = haze
	warp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	warp.layers = 2
	var burst_node = burst(host, flat(at) + Vector3.UP * 0.06, t)
	burst_node.add_child(warp)
	burst_node.setup(warp, t)

static func scorch(host: Node, at: Vector3, c: Color, radius := 2.0, t := 2.5, o := {}) -> void:
	if not Bits.Graphics.full_effects and radius < 2.0:
		return
	_play(host, flat(at), t, o, func(b): return wave(b, SCORCH, c, radius, Vector3(0, 0.05, 0)))

static func scorch_lane(host: Node, at: Vector3, d: Vector3, length: float, width: float, c: Color, t := 2.0) -> void:
	_play(host, flat(at) + d * length * 0.5, t, {"yaw": yaw(d)}, func(b):
		var m := drawn(b, "plane", paint(WAVE, SCORCH_LANE, c), Vector3(width, 1, length), Vector3(0, 0.05, 0))
		m.material_override.set_shader_parameter("span", length)
		return m)

static func slash(host: Node, at: Vector3, d: Vector3, c: Color, radius: float, arc: float, t := 0.3, loud := true) -> void:
	if loud:
		sound(host, "boss-slash" if radius > 3.5 else "foe-slash", false, -7.0 if radius > 3.5 else -9.0)
	_play(host, flat(at), t, {"yaw": yaw(d), "fade": true}, func(b):
		# Old slash spanned -arc..+arc, so the tube uses twice that sweep.
		var m := Combat.drawn(Combat.arc(arc * 2.0), Combat.husk(c, c.lerp(Color.WHITE, 0.7)) if not Combat.cheap() else Combat.solid(c, c.lerp(Color.WHITE, 0.7)))
		m.scale = Vector3(radius * 0.86, 1.15, radius * 0.86)
		m.position = Vector3(0, 0.9, 0)
		b.add_child(m)
		var edge := Combat.drawn(Combat.arc(arc * 2.0), Combat.solid(c.lerp(Color.WHITE, 0.55), Color.WHITE))
		edge.name = "SlashCore"
		edge.scale = Vector3(0.92, 0.4, 0.92)
		m.add_child(edge)
		if not Combat.cheap():
			var shell := Combat.drawn(Combat.arc(arc * 1.7), Combat.husk(c, c.lerp(Color.WHITE, 0.35)))
			shell.name = "SlashShell"
			shell.scale = Vector3(1.04, 0.65, 1.04)
			m.add_child(shell)
		return m)

static func cut(host: Node, from: Vector3, to: Vector3, c: Color, width := 1.5, t := 0.35, kind: int = CUT, loud := true) -> void:
	var l := from.distance_to(to)
	if l < 0.1:
		return
	if not loud:
		pass
	elif kind == CUT:
		sound(host, "cut", false, -7.0, 0.12)
	elif kind == BOLT:
		sound(host, "zap", false, -9.0, 0.15)
	_play(host, from, t, {"fade": kind != CUT}, func(b):
		var m := beam(b, kind, c, width, l)
		lay(m, from, to, width)
		return m)

static func lay(m: Node3D, from: Vector3, to: Vector3, width: float) -> void:
	var d := to - from
	var l := d.length()
	if l < 0.05:
		m.visible = false
		return
	m.visible = true
	m.global_transform = Transform3D(Basis.looking_at(-d, Vector3.UP if absf(d.y / l) < 0.99 else Vector3.RIGHT).scaled_local(Vector3(width, width, l)), (from + to) * 0.5)

static func column(host: Node, at: Vector3, c: Color, width := 2.0, height := 8.0, t := 0.5, o := {}) -> void:
	var opts := {"fade": true}
	opts.merge(o, true)
	_play(host, flat(at), t, opts, func(b): return pillar(b, PILLAR, c, width, height))

# --- particles ---

static func _bits(host: Node):
	return Bits.pool(host) if host != null and host.is_inside_tree() else null

static func spray(host: Node, at: Vector3, c: Color, n := 10, speed := 8.0, d := Vector3.ZERO, up := 0.6) -> void:
	var p = _bits(host)
	if p == null: return
	for i in Bits.count(n):
		var v := (way(randf() * TAU) + d * 1.6 + Vector3.UP * randf_range(0.1, 1.0) * up).normalized()
		p.emit(Bits.SPARK, at, v * speed * randf_range(0.5, 1.3), randf_range(0.25, 0.55), randf_range(0.08, 0.14), c, 14.0, 2.5)

static func dust(host: Node, at: Vector3, radius := 1.5, n := 8, c := DUST, size := 1.0) -> void:
	var p = _bits(host)
	if p == null: return
	for i in Bits.count(n):
		var d := way(i * TAU / n + randf())
		p.emit(Bits.PUFF, flat(at) + d * radius * 0.5 + Vector3.UP * 0.4, d * radius * 2.5 + Vector3.UP * 0.8, randf_range(0.5, 0.9), size * randf_range(0.8, 1.4), Color(c, 0.8), 0.0, 4.0)

static func puff(host: Node, at: Vector3, v: Vector3, c := SMOKE, size := 0.8, t := 0.6, a := 0.8) -> void:
	var p = _bits(host)
	if p != null:
		p.emit(Bits.PUFF, at, v, t, size, Color(c, a), 0.0, 2.0)

static func chunks(host: Node, at: Vector3, c: Color, n := 8, speed := 6.0, size := 0.3) -> void:
	var p = _bits(host)
	if p == null: return
	for i in Bits.count(n):
		var v := way(randf() * TAU) * speed * randf_range(0.4, 1.0) + Vector3.UP * randf_range(4.0, 9.0)
		p.emit(Bits.CHUNK, at, v, randf_range(0.6, 1.0), size * randf_range(0.6, 1.4), c, 22.0, 0.5)

static func mote(host: Node, at: Vector3, v: Vector3, c: Color, t := 0.6, size := 0.3, kind: int = Bits.MOTE) -> void:
	var p = _bits(host)
	if p != null:
		p.emit(kind, at, v, t, size, c, 0.0, 0.0 if kind == Bits.SPARK else 1.0)

static func rise(host: Node, at: Vector3, c: Color, radius := 1.5, n := 6, speed := 3.0, kind: int = Bits.MOTE) -> void:
	var p = _bits(host)
	if p == null: return
	for i in Bits.count(n):
		p.emit(kind, flat(at) + way(randf() * TAU) * radius * sqrt(randf()) + Vector3.UP * 0.2, Vector3.UP * speed * randf_range(0.6, 1.4), randf_range(0.5, 1.0), randf_range(0.25, 0.45) if kind != Bits.SPARK else 0.1, c, 0.0, 0.5)

## Motes drawn in toward a point.
static func gather(host: Node, at: Vector3, c: Color, radius := 3.0, n := 2) -> void:
	var p = _bits(host)
	if p == null: return
	for i in n:
		var d := (way(randf() * TAU) + Vector3.UP * randf_range(-0.3, 0.8)).normalized()
		p.emit(Bits.SPARK, at + d * radius, -d * radius / 0.3, 0.3, 0.1, c, 0.0, 0.0)

## Something heavy hitting the floor.
static func impact(host: Node, at: Vector3, c: Color, radius := 2.0, rubble := Color(0.35, 0.33, 0.33)) -> void:
	var k := clampf(radius / 2.0, 0.5, 2.0)
	sound(host, "slam", false, -8.0 + k * 2.0, 0.12, 1.15 - k * 0.15)
	blast(host, flat(at) + Vector3.UP * 0.8, c, radius * 2.6, 0.4)
	shock(host, at, c, radius * 1.25, 0.4)
	scorch(host, at, c, radius * 1.1)
	spray(host, flat(at) + Vector3.UP * 0.3, c, int(12 * k), 9.0 * k)
	dust(host, at, radius, int(7 * k), DUST, 1.1 * k)
	chunks(host, flat(at) + Vector3.UP * 0.3, rubble, int(7 * k), 5.0 * k, 0.3 * k)

## Lightning jumping out from a point.
static func arcs(host: Node, at: Vector3, c: Color, reach := 4.0, n := 6) -> void:
	for i in n:
		var to := flat(at) + way(i * TAU / n + randf()) * reach * randf_range(0.6, 1.0) + Vector3.UP * 0.2
		cut(host, at, to, c, 1.8, 0.3, BOLT)
