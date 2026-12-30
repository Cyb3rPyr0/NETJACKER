extends RefCounted
## Shared drawing and world helpers for themed enemies.

const MARK: Shader = preload("res://scripts/render/foes/foe_mark.gdshader")
const ShotFx := preload("res://scripts/render/test_shot_fx.gd")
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

static var _heard := {}
static func sound(host: Node, stream: AudioStream, pitch: float = 1.0, db: float = -8.0) -> void:
	var now := Time.get_ticks_msec()
	if now - int(_heard.get(stream, -1000)) < 70:
		return
	_heard[stream] = now
	var s: AudioStreamPlayer = Sfx.play(host, stream, "FoeSfx")
	if s != null:
		s.pitch_scale = pitch
		s.volume_db = db

static func jolt(host: Node, size: float) -> void:
	var cam := host.get_viewport().get_camera_3d()
	if cam != null and cam.has_method("jolt"):
		cam.call("jolt", size)

static func hurt(player: Node3D, amount: int, push: Vector3) -> bool:
	if player == null or amount <= 0 or player.dead or player.invulnerable or player.hit_invulnerable:
		return false
	player.take_damage(amount, Vector2(push.x, push.z))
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
