extends Node3D
## Drawn flash at the barrel and spark burst on a hit, blue for the player and orange for enemies. Frees itself when done.

const BOLT: Shader = preload("res://scripts/render/test_bolt.gdshader")
const SPARK: Shader = preload("res://scripts/render/test_spark.gdshader")
const BULLET: Shader = preload("res://scripts/render/test_bullet.gdshader")
const GLOW: Shader = preload("res://scripts/render/foes/shot_glow.gdshader")
const Combat := preload("res://scripts/render/combat_mesh.gd")
const Bits := preload("res://scripts/render/foes/foe_bits.gd")
const Paint := preload("res://scripts/render/paint.gd")
const DRAW_LAYER: int = 2
enum { PLASMA, GOO, NEON, POP, FLAME, RIBBON, DATA, HELIX, JET, POOL, WHIRL }
## Look of each gun's bullets: kind, body colour, width, length, muzzle size.
const GUNS: Dictionary = {
	"pistol": [0, Color(0.12, 0.72, 0.95), 0.7, 1.7, 1.0],
	"dual_pistols": [0, Color(0.2, 0.9, 0.75), 0.65, 1.6, 0.9],
	"mac10": [1, Color(0.3, 0.6, 1.0), 0.55, 1.3, 0.8],
	"dual_mac10s": [1, Color(0.45, 0.55, 1.0), 0.55, 1.3, 0.75],
	"mp5": [1, Color(0.1, 0.85, 1.0), 0.55, 1.6, 0.8],
	"rifle": [2, Color(0.25, 0.8, 1.0), 0.7, 2.8, 1.2],
	"ak47": [2, Color(0.35, 0.95, 0.6), 0.75, 2.3, 1.15],
	"revolver": [3, Color(0.2, 0.65, 1.0), 1.0, 2.6, 1.5],
	"desert_eagle": [3, Color(0.6, 0.5, 1.0), 1.15, 3.0, 1.7],
	"shotgun": [4, Color(0.15, 0.8, 0.9), 0.5, 1.1, 1.8],
	"minigun": [1, Color(1.0, 0.75, 0.3), 0.6, 1.8, 1.1],
	"double_barrel": [4, Color(1.0, 0.6, 0.25), 0.6, 1.4, 2.6],
	"burst_rifle": [2, Color(0.2, 0.9, 0.75), 0.75, 2.8, 1.2],
	"smart_smg": [1, Color(1.0, 0.3, 0.35), 0.6, 1.6, 0.8],
	"confetti_cannon": [4, Color(1.0, 0.4, 0.8), 0.7, 1.2, 2.0],
}

const FLASH_LIFE: float = 0.09
const FLASH_SIZE: float = 0.58
const STAR_LIFE: float = 0.18
const STAR_SIZE: float = 1.2
const SPARK_LIFE: float = 0.42
const SPARKS: int = 11
const SPARK_LENGTH: float = 0.96
const SPARK_WIDTH: float = 0.11
## A shot that hits a wall or a prop bursts this far above the floor.
const LOW_BURST: float = 0.42
const REACH_LOW: float = 0.15
const GRAVITY: float = 15.0
const SLOWDOWN: float = 3.5

## Middle and body colour of the drawing.
const PLAYER: Array[Color] = [Color(0.88, 1.0, 1.0), Color(0.12, 0.72, 0.86)]
const ENEMY: Array[Color] = [Color(1.0, 0.95, 0.78), Color(1.0, 0.42, 0.08)]

static var _spark_materials: Dictionary = {}
static var _glows: Dictionary = {}
static var _quad_mesh: QuadMesh

var _age: float = 0.0
var _life: float = 0.0
var _star_life: float = 0.0
var _star: MeshInstance3D
var _sparks: MultiMesh
var _at: PackedVector3Array = []
var _speed: PackedVector3Array = []
var _size: PackedFloat32Array = []

static func gun(id: String) -> Array:
	var look: Array = GUNS.get(id, GUNS["pistol"])
	if id == "banana":
		look = look.duplicate()
		look[1] = Color(0.96, 0.8, 0.12)
		return look
	if id == "confetti_cannon" or not Paint.dyed():
		return look
	look = look.duplicate()
	look[1] = Paint.shot(look[1])
	return look

static func gun_colours(id: String) -> Array[Color]:
	var body: Color = gun(id)[1]
	var out: Array[Color] = [body.lerp(Color.WHITE, 0.85), body]
	return out

static func muzzle(host: Node, at: Vector3, direction: Vector3, id := "pistol") -> void:
	var look := gun(id)
	var size: float = look[4]
	var colours := gun_colours(id)
	var d := direction.normalized()
	var burst: Node3D = _spawn(host, at + d * 0.05, "MuzzleFlash", FLASH_LIFE, FLASH_SIZE * size, 4.0, colours, JET)
	if burst == null:
		return
	# A forward fire volume seated on the barrel. Large blast lumps float off the gun and hide the flash.
	burst._star.mesh = Combat.flash()
	var up := Vector3.UP if absf(d.dot(Vector3.UP)) < 0.96 else Vector3.RIGHT
	burst._star.basis = Basis.looking_at(d, up, true)
	burst._star.scale = Vector3(2.05, 2.15, 2.10) * size
	burst._star.position = Vector3.ZERO
	var flank := d.cross(up).normalized()
	(burst._star.material_override as ShaderMaterial).set_shader_parameter("body_color", colours[1].darkened(0.28))
	(burst._star.material_override as ShaderMaterial).set_shader_parameter("core_color", colours[1].lerp(Color.WHITE, 0.55))
	(burst._star.material_override as ShaderMaterial).set_shader_parameter("heat", 1.0)
	var lump: float = FLASH_SIZE * size
	var lobe := Combat.drawn(Combat.flash(), Combat.flame(colours[1].darkened(0.34), colours[1].lerp(Color.WHITE, 0.22)))
	lobe.name = "MuzzleLobe"
	lobe.basis = Basis.looking_at(d, up, true)
	lobe.position = d * 0.18 * size + Vector3.UP * 0.10 * size + flank * 0.10 * size
	lobe.scale = Vector3(1.28, 1.38, 1.18) * size
	burst.add_child(lobe)
	var crown := Combat.drawn(Combat.ember(), Combat.flame(colours[1].darkened(0.04), colours[1].lerp(Color.WHITE, 0.62)))
	crown.name = "MuzzleCore"
	crown.position = d * 0.04 * size + Vector3.UP * 0.24 * size
	crown.scale = Vector3(0.70, 0.78, 0.66) * lump / FLASH_SIZE
	burst.add_child(crown)
	var belly := Combat.drawn(Combat.ember(), Combat.flame(colours[1].darkened(0.42), colours[1]))
	belly.name = "MuzzleBelly"
	belly.position = d * 0.08 * size + Vector3.DOWN * 0.04 * size - flank * 0.10 * size
	belly.scale = Vector3(0.50, 0.40, 0.46) * size
	burst.add_child(belly)
	var jet := Combat.drawn(Combat.flash(), Combat.flame(colours[1].darkened(0.12), colours[1].lerp(Color.WHITE, 0.48)))
	jet.name = "MuzzleJet"
	jet.basis = Basis.looking_at(d, up, true)
	jet.position = d * 0.32 * size + Vector3.UP * 0.06 * size
	jet.scale = Vector3(1.12, 1.22, 1.28) * size
	burst.add_child(jet)
	var chip := Combat.drawn(Combat.plate(), Combat.solid(colours[1].darkened(0.28), colours[1].lerp(Color.WHITE, 0.45)))
	chip.name = "MuzzleShard"
	chip.position = d * 0.18 * size + Vector3.UP * 0.26 * size - flank * 0.12 * size
	chip.rotation = Vector3(0.28, atan2(d.x, d.z), 0.22)
	chip.scale = Vector3(0.55, 0.62, 0.50) * size
	burst.add_child(chip)
	var flash_glow := burst._star.get_node_or_null("FlashGlow") as MeshInstance3D
	if flash_glow != null:
		flash_glow.visible = false
	bounce(burst, Vector3.ZERO, colours[1], 1.35 * size, 2.4 * size)
	if not Bits.Graphics.full_effects:
		return
	var pool = Bits.pool(host)
	for i in (2 if size < 1.4 else 6):
		var v := (d + Vector3(randf_range(-0.4, 0.4), randf_range(-0.1, 0.3), randf_range(-0.4, 0.4))).normalized()
		pool.emit(Bits.SPARK, at, v * randf_range(6.0, 12.0), randf_range(0.08, 0.16), 0.06, colours[1], 4.0, 4.0)
	if size >= 1.4 or randf() < 0.25:
		pool.emit(Bits.PUFF, at + d * 0.2, d * 1.5 + Vector3.UP * 0.6, 0.45, 0.35 * size, Color(0.7, 0.72, 0.76, 0.45), 0.0, 3.0)
	if id != "revolver":
		# A spent casing.
		var side := d.cross(Vector3.UP).normalized()
		pool.emit(Bits.CHUNK, at - d * 0.35, side * randf_range(1.5, 2.5) + Vector3.UP * 3.0 - d * 0.5, 0.6, 0.09, Color(0.95, 0.72, 0.25) if id != "shotgun" else Color(0.85, 0.2, 0.15), 14.0, 0.5)

static func sparks(host: Node, at: Vector3, shot_dir: Vector3, colours: Array[Color] = PLAYER, size := 1.0) -> void:
	var burst: Node3D = _spawn(host, at - shot_dir.normalized() * 0.1, "HitSparks", STAR_LIFE, 0.42 * size, 6.0, colours, POP)
	if burst != null:
		burst._throw_sparks((shot_dir.normalized() + Vector3(0.0, 0.18, 0.0)).normalized(), colours)

## A burst on the room itself sits low, on the part of a wall or prop the player sees.
static func strike(host: Node, at: Vector3, shot_dir: Vector3, body: Node, colours: Array[Color] = PLAYER, size := 1.0) -> void:
	var foe := body != null and (body.is_in_group("enemy") or body.is_in_group("player"))
	if not foe:
		at.y = minf(at.y, LOW_BURST)
	sparks(host, at, shot_dir, colours, size)
	if host == null or not host.is_inside_tree() or not Bits.Graphics.full_effects:
		return
	var pool = Bits.pool(host)
	var back := -shot_dir.normalized()
	if foe:
		for i in int(3 * size):
			var v := (shot_dir.normalized() + Vector3(randf_range(-0.8, 0.8), randf_range(0.0, 0.8), randf_range(-0.8, 0.8))).normalized()
			pool.emit(Bits.SPARK, at, v * randf_range(7.0, 13.0) * size, randf_range(0.15, 0.3), 0.09, colours[1], 10.0, 3.0)
		if size > 1.3:
			for i in 4:
				pool.emit(Bits.CHUNK, at, back * 3.0 + Vector3(randf_range(-3, 3), randf_range(3, 6), randf_range(-3, 3)), 0.6, 0.16, Color(0.4, 0.42, 0.46), 20.0, 0.5)
	elif randf() < 0.5 * size:
		pool.emit(Bits.PUFF, at, back * 1.2 + Vector3.UP * 0.5, 0.4, 0.45 * size, Color(0.55, 0.55, 0.58, 0.5), 0.0, 3.0)
		pool.emit(Bits.CHUNK, at, back * 2.5 + Vector3(randf_range(-1.5, 1.5), 3.5, randf_range(-1.5, 1.5)), 0.5, 0.12, Color(0.45, 0.45, 0.48), 18.0, 0.5)

## A faint wisp left where a bullet ran out of range.
static func fizzle(host: Node, at: Vector3, d: Vector3, c: Color) -> void:
	if host == null or not host.is_inside_tree():
		return
	var pool = Bits.pool(host)
	for i in Bits.count(3):
		pool.emit(Bits.SPARK, at, (d + Vector3(randf_range(-0.5, 0.5), randf_range(-0.2, 0.4), randf_range(-0.5, 0.5))) * 5.0, 0.18, 0.07, c, 6.0, 4.0)

## Short light on a shot or muzzle so nearby floor and bodies pick up the colour.
static func bounce(host: Node3D, at: Vector3, colour: Color, energy := 1.1, reach := 2.2) -> OmniLight3D:
	if host == null:
		return null
	var lamp := OmniLight3D.new()
	lamp.name = "BounceLight"
	lamp.light_color = colour
	lamp.light_energy = energy if Bits.Graphics.full_effects else energy * 0.45
	lamp.set_meta("peak", lamp.light_energy)
	lamp.omni_range = reach
	lamp.shadow_enabled = false
	lamp.position = at
	host.add_child(lamp)
	preload("res://scripts/render/env/env_lamp_map.gd").live(lamp)
	return lamp

static func glow_paint(kind: int, c: Color, shared := true, power := 1.0) -> ShaderMaterial:
	var key := "%d%s%.2f" % [kind, c.to_html(false), power]
	if shared and _glows.has(key):
		return _glows[key]
	var m := ShaderMaterial.new()
	m.shader = GLOW
	m.set_shader_parameter("kind", kind)
	m.set_shader_parameter("colour", c)
	m.set_shader_parameter("power", power)
	m.set_shader_parameter("seed", randf())
	if kind >= FLAME and kind <= JET:
		m.render_priority = -1
	elif kind >= POOL:
		m.render_priority = -2
	if shared:
		_glows[key] = m
	return m

static func glow(parent: Node, kind: int, c: Color, size: float, at := Vector3.ZERO, power := 1.0) -> MeshInstance3D:
	var q: MeshInstance3D
	if kind >= POOL:
		q = _quad()
		q.material_override = glow_paint(kind, c, true, power)
	else:
		q = Combat.drawn(Combat.sphere(), Combat.shell(c, c.lerp(Color.WHITE, 0.7)))
		(q.material_override as ShaderMaterial).set_shader_parameter("glow", power)
	q.scale = Vector3.ONE * size
	q.position = at
	q.extra_cull_margin = 3.0
	parent.add_child(q)
	return q

## A trail whose head sits at local z.
static func trail(parent: Node, kind: int, c: Color, width: float, length: float, z := 0.0, power := 1.0) -> MeshInstance3D:
	var q := Combat.drawn(Combat.rod(), Combat.shell(c, c.lerp(Color.WHITE, 0.55)))
	(q.material_override as ShaderMaterial).set_shader_parameter("glow", power)
	(q.material_override as ShaderMaterial).set_shader_parameter("half_len", 0.5)
	q.scale = Vector3(width, width, length)
	q.position = Vector3(0, 0, z - length * 0.5)
	parent.add_child(q)
	q.set_meta("trail", Vector3(width, length, z))
	return q

## Grows a trail out of the barrel over the first metres.
static func grow(q: MeshInstance3D, flown: float) -> void:
	var t: Vector3 = q.get_meta("trail")
	var l := clampf(flown, 0.05, t.y)
	q.scale = Vector3(t.x, t.x, l)
	q.position.z = t.z - l * 0.5

## Makes a shot hit things that are lower than its flight line.
static func reach_down(shot: Node3D, shape: CollisionShape3D, width: float) -> void:
	var column := CylinderShape3D.new()
	column.radius = width
	column.height = maxf(shot.global_position.y - REACH_LOW, 0.0) + width
	shape.shape = column
	shape.position.y = width - column.height * 0.5

static func bolt_material(id := "pistol", twist := 0) -> ShaderMaterial:
	var m := _drawn(BULLET, gun_colours(id))
	m.set_shader_parameter("kind", gun(id)[0])
	m.set_shader_parameter("twist", twist)
	m.set_shader_parameter("twist_color", Paint.shot(Color(0.8, 0.5, 1.0)).lerp(Color.WHITE, 0.35) if Paint.dyed() else Color(0.8, 0.5, 1.0))
	return m

static func _drawn(shader: Shader, colours: Array[Color]) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("core_color", colours[0])
	material.set_shader_parameter("body_color", colours[1])
	return material

static func _spawn(host: Node, at: Vector3, node_name: String, star_life: float, star_size: float, _points: float, colours: Array[Color] = PLAYER, kind := POP) -> Node3D:
	if host == null or not host.is_inside_tree():
		return null
	var effect = new()
	effect.name = node_name
	effect._star_life = star_life
	effect._life = star_life
	effect._star = Combat.drawn(Combat.flash(), Combat.solid(colours[1], colours[0]))
	effect._star.scale = Vector3(star_size, star_size, star_size) * 0.9
	effect.add_child(effect._star)
	var shell := Combat.drawn(Combat.flash(), Combat.shell(colours[1], colours[0]))
	shell.name = "FlashGlow"
	shell.scale = Vector3.ONE * 1.02
	effect._star.add_child(shell)
	host.add_child(effect)
	effect.global_position = at
	return effect

static func _quad() -> MeshInstance3D:
	var quad := MeshInstance3D.new()
	if _quad_mesh == null:
		_quad_mesh = QuadMesh.new()
	quad.mesh = _quad_mesh
	quad.layers = DRAW_LAYER
	quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	quad.extra_cull_margin = 1.0
	return quad

func _throw_sparks(bounce: Vector3, colours: Array[Color]) -> void:
	if not _spark_materials.has(colours):
		_spark_materials[colours] = Combat.solid(colours[1], colours[0])
	_life = SPARK_LIFE
	_sparks = MultiMesh.new()
	_sparks.transform_format = MultiMesh.TRANSFORM_3D
	_sparks.mesh = Combat.shard()
	_sparks.instance_count = SPARKS
	for i in SPARKS:
		var loose := Vector3(randf_range(-0.35, 0.35), randf_range(-0.12, 0.28), randf_range(-0.35, 0.35))
		_speed.append((bounce + loose).normalized() * randf_range(6.2, 11.4))
		# Start clear of the body so the needles read on the hit, not a frame later.
		_at.append(_speed[i] * 0.045)
		_size.append(randf_range(0.75, 1.25))
	var drawn := MultiMeshInstance3D.new()
	drawn.multimesh = _sparks
	drawn.material_override = _spark_materials[colours]
	drawn.layers = DRAW_LAYER
	drawn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	drawn.extra_cull_margin = 3.0
	add_child(drawn)
	_place_sparks()

func _process(delta: float) -> void:
	_age += delta
	if _age >= _life:
		queue_free()
		return
	_star.visible = _age < _star_life
	var flash_t := minf(_age / _star_life, 1.0)
	_flash_fade(_star, flash_t)
	for child in get_children():
		if child is MeshInstance3D and str(child.name).begins_with("Muzzle"):
			var bit := child as MeshInstance3D
			bit.visible = _age < _star_life
			(bit.material_override as ShaderMaterial).set_shader_parameter("age", flash_t)
			(bit.material_override as ShaderMaterial).set_shader_parameter("fade", 1.0 - flash_t)
	var lamp := get_node_or_null("BounceLight") as OmniLight3D
	if lamp != null:
		var peak: float = float(lamp.get_meta("peak", lamp.light_energy))
		lamp.set_meta("peak", peak)
		lamp.light_energy = peak * maxf(1.0 - _age / maxf(_star_life, 0.01), 0.0)
	if _sparks == null:
		return
	for i in _at.size():
		_speed[i] = _speed[i] * exp(-SLOWDOWN * delta) + Vector3.DOWN * GRAVITY * delta
		_at[i] += _speed[i] * delta
		if global_position.y + _at[i].y < 0.04:
			_at[i].y = 0.04 - global_position.y
			_speed[i].y = absf(_speed[i].y) * 0.4
	_place_sparks()

func _flash_fade(node: Node, flash_t: float) -> void:
	if node is MeshInstance3D and (node as MeshInstance3D).material_override is ShaderMaterial:
		var paint := (node as MeshInstance3D).material_override as ShaderMaterial
		paint.set_shader_parameter("age", flash_t)
		paint.set_shader_parameter("fade", 1.0 - flash_t)
	for child in node.get_children():
		_flash_fade(child, flash_t)

func _place_sparks() -> void:
	var left: float = 1.0 - _age / SPARK_LIFE
	for i in _at.size():
		var size: float = _size[i] * (0.55 + 0.45 * left)
		var along := Combat.along(_speed[i])
		var wide := SPARK_WIDTH * 1.35 * size
		_sparks.set_instance_transform(i, Transform3D(along * Basis.from_scale(Vector3(wide, SPARK_LENGTH * 0.42 * size, wide)), _at[i]))
