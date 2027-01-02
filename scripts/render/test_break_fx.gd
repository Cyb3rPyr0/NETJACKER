extends Node3D
## How each room prop comes apart. Five looks, one per prop, all drawn: flat grey pieces, ink rims, round puffs.
## Frees itself when the last piece is gone.

const Graphics := preload("res://scripts/autoload/graphics.gd")
const Models := preload("res://scripts/render/test_prop_models.gd")
const Combat := preload("res://scripts/render/combat_mesh.gd")
const WARP: Shader = preload("res://scripts/render/test_warp.gdshader")
const DRAW_LAYER: int = 2

const GRAVITY: float = 14.0
const PIECE_LIFE: float = 1.15
const SHRINK_TIME: float = 0.28

const DUST: Array[Color] = [Color("6a6a6a"), Color("4a4a4a"), Color("303030")]
const OIL: Array[Color] = [Color("4c4c5c"), Color("1a1a22"), Color("0c0c12")]
const ACID: Array[Color] = [Color("a6f06a"), Color("6cc43a"), Color("3a7a22")]
const FOAM: Array[Color] = [Color("ffffff"), Color("d8e4ec"), Color("a8b8c8")]
const FIRE: Array[Color] = [Color("fff2b8"), Color("ffb52e"), Color("f0660f")]
const EMBER: Array[Color] = [Color("ff9a2a"), Color("c23a0c"), Color("4a1a12")]
const SMOKE: Array[Color] = [Color("3c3a3a"), Color("282626"), Color("171616")]

class Piece:
	var node: Node3D
	var speed: Vector3
	var spin: Vector3
	var rest: float
	var born: float
	var life: float
	var breaks: Array = []

class Puff:
	var node: MeshInstance3D
	var speed: Vector3
	var born: float
	var life: float
	var size: float
	var fire: bool

var _age: float = 0.0
var _pieces: Array[Piece] = []
var _puffs: Array[Puff] = []
var _waiting: Array[Dictionary] = []
var _flashes: Array[Dictionary] = []
var _light: OmniLight3D
var _holder: Node3D
var _bits: Array = []

## `push` is the way the shot was travelling, flat on the floor. `blast` is only used by the explosive barrel.
static func spawn(host: Node, kind: String, at: Vector3, turn: float, push: Vector3, blast: float = 0.0) -> void:
	if host == null or not host.is_inside_tree():
		return
	var effect = new()
	effect.name = "PropBreak"
	host.add_child(effect)
	effect.global_position = at
	if host.has_method("debris_holder"):
		effect._holder = host.call("debris_holder")
		effect.add_to_group("prop_break")
	var info: Dictionary = Models.info(kind)
	var later: String = Models.Later.floor_of(kind)
	_set_bits(effect, info.get("bits", []), "later:%s:" % later if later != "" else "forgekit-" if kind.begins_with("forge") else "kit-")
	if info.get("blast", false):
		if kind == "clinic-oxygen" or info.get("fire", false):
			effect._fireball(blast)
		else:
			effect._foam_burst(blast, 0.5 + float(info.get("lift", 0.0)), Vector3.BACK.rotated(Vector3.UP, turn) if info.has("lift") else Vector3.ZERO)
		return
	if info.has("bits"):
		effect._smash(info["solid"], turn, push)
		return
	match kind:
		"boxes-a", "wood-crate", "wood-tall":
			effect._burst_open(kind, turn, push)
		"boxes-b", "wood-stack", "wood-pile":
			effect._knock_down(kind, turn, push)
		"boxes-c":
			effect._chain_pop(turn, push)
		"oil-barrel", "toxic-barrel":
			effect._spill(push, kind == "toxic-barrel")
		"explosive-barrel":
			effect._fireball(blast)
		"door":
			effect._dust(Vector3.ZERO, 9, 0.5, 2.1)

static func _set_bits(effect, bits: Array, prefix: String = "kit-") -> void:
	for bit in bits:
		effect._bits.append(prefix + str(bit))

func _bit(i: int) -> String:
	return _bits[i % _bits.size()]

## Clinic and vault props: panels, rods and chips in the prop's own colours.
func _smash(size: Vector3, turn: float, push: Vector3) -> void:
	var centre := Vector3(0.0, size.y * 0.5, 0.0)
	_flash(centre, 1.2, 6.0, 0.1, DUST[0])
	_dust(Vector3.ZERO, 6, 0.5, 1.5)
	for i in 12:
		var out := Vector3.FORWARD.rotated(Vector3.UP, turn + i * TAU / 12.0 + randf() * 0.4)
		var shape := Vector3(randf_range(0.2, 0.4), 0.03, randf_range(0.15, 0.3))
		if i % 4 == 3:
			shape = Vector3(randf_range(0.3, 0.5), 0.035, 0.035)
		elif i % 4 == 2:
			shape = Vector3(0.1, 0.05, 0.08)
		var at: Vector3 = out * size.x * 0.3 + Vector3.UP * randf_range(0.2, size.y)
		_throw(_box(shape, _bit(i), Vector3.ZERO), at, out * randf_range(1.4, 3.0) + push * 0.6 + Vector3.UP * randf_range(1.2, 3.4), Vector3(randf_range(-9, 9), randf_range(-5, 5), randf_range(-9, 9)), 0.03)

## Fire extinguisher: a pressure burst and a cloud of white foam.
func _foam_burst(blast: float, up: float, away: Vector3) -> void:
	_flash(Vector3(0.0, up, 0.0), blast * 1.6, 9.0, 0.12, Color("cfe8ff"))
	_light = OmniLight3D.new()
	_light.light_color = Color(0.8, 0.9, 1.0)
	_light.omni_range = blast * 2.4
	_light.position = Vector3(0.0, 1.2, 0.0)
	add_child(_light)
	preload("res://scripts/render/env/env_lamp_map.gd").live(_light)
	_ring(blast, true)
	_puff(Vector3(0.0, up, 0.0), 1.8, Vector3.UP * 0.6, 0.8, FOAM)
	for i in 12:
		var out := Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 12.0 + randf() * 0.4)
		_puff(out * 0.3 + Vector3(0.0, randf_range(0.3, up + 0.3), 0.0), randf_range(0.8, 1.3), out * blast * randf_range(1.5, 2.6) + Vector3.UP * randf_range(0.2, 1.2), randf_range(0.6, 1.0), FOAM)
	for i in 10:
		var out := Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 10.0 + randf() * 0.3)
		if away != Vector3.ZERO:
			out = away.rotated(Vector3.UP, (i / 9.0 - 0.5) * 2.4)
		_throw(_box(Vector3(randf_range(0.1, 0.2), randf_range(0.15, 0.3), 0.03), _bit(i), Vector3.ZERO), away * 0.6 + out * 0.2 + Vector3(0.0, up, 0.0), out * randf_range(3.0, 5.5) + Vector3.UP * randf_range(2.0, 4.0), Vector3(randf_range(-9, 9), randf_range(-9, 9), randf_range(-9, 9)), 0.04)

## Single crate: the lid jumps straight up and the four sides fall open.
func _burst_open(kind: String, turn: float, push: Vector3) -> void:
	var crate: Array = _placed(Models.PROPS[kind]["crates"][0], turn)
	_flash(crate[0], 1.3, 6.0, 0.11, DUST[0])
	_shatter(crate, push * 0.6, 1.0, true, "plank" if kind.begins_with("wood") else "polymer")
	_dust(crate[0] * Vector3(1, 0, 1), 7, 0.55, 1.6)

## Stack of two: the bottom crate breaks at once, the top one is knocked off and breaks where it lands.
func _knock_down(kind: String, turn: float, push: Vector3) -> void:
	var crates: Array = Models.PROPS[kind]["crates"]
	var low: Array = _placed(crates[0], turn)
	var top: Array = _placed(crates[1], turn)
	_flash(low[0], 1.2, 5.0, 0.10, DUST[0])
	_shatter(low, push * 0.5, 0.8, false, "plank" if kind.begins_with("wood") else "polymer")
	_dust(low[0] * Vector3(1, 0, 1), 5, 0.5, 1.4)
	var whole := Node3D.new()
	var size: Vector3 = top[1]
	var wooden: bool = kind.begins_with("wood")
	if wooden:
		whole.add_child(_box(size * 0.94, "plank", Vector3.ZERO))
		for sx in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				whole.add_child(_box(Vector3(0.09, size.y, 0.09), "plank", Vector3(sx * (size.x * 0.5 - 0.045), 0.0, sz * (size.z * 0.5 - 0.045))))
		for sy in [-1.0, 1.0]:
			whole.add_child(_box(Vector3(size.x * 0.99, 0.08, size.z * 0.99), "plank", Vector3(0.0, sy * (size.y * 0.5 - 0.045), 0.0)))
	else:
		whole.add_child(_box(size, "polymer", Vector3.ZERO))
		whole.add_child(_box(Vector3(size.x * 1.03, 0.05, size.z * 1.03), "gun", Vector3(0.0, size.y * 0.5, 0.0)))
		whole.add_child(_box(Vector3(size.x * 0.56, size.y * 0.46, 0.02), "dark", Vector3(0.0, 0.0, size.z * 0.5)))
		whole.add_child(_box(Vector3(0.05, 0.03, 0.05), "orange", Vector3(-0.18, size.y * 0.5 + 0.03, 0.14)))
	var away: Vector3 = push if push.length() > 0.1 else Vector3(1.0, 0.0, 0.3).normalized()
	var piece: Piece = _throw(whole, top[0], away * 2.6 + Vector3.UP * 3.4, away.cross(Vector3.DOWN) * 5.5, size.y * 0.5)
	whole.rotation.y = top[2]
	piece.breaks = [top[1], top[2], "plank" if wooden else "polymer"]
	piece.life = 3.0

## Pile of three: they pop one after another, each with its own flash.
func _chain_pop(turn: float, push: Vector3) -> void:
	var crates: Array = Models.PROPS["boxes-c"]["crates"]
	for i in crates.size():
		var crate: Array = _placed(crates[i], turn)
		var whole := Node3D.new()
		whole.add_child(_box(crate[1], "polymer", Vector3.ZERO))
		whole.position = crate[0]
		whole.rotation.y = crate[2]
		add_child(whole)
		_later(i * 0.11, func() -> void:
			whole.queue_free()
			_flash(crate[0], 1.0, 4.0 + i, 0.10, Color("ffc56a"))
			_shatter(crate, push * 0.4, 1.35, false)
			_dust(crate[0] * Vector3(1, 0.6, 1), 3, 0.42, 1.6))

## Oil drum: the lid flips up, hoops roll off, and black drops splash out over the growing puddle.
func _spill(push: Vector3, toxic: bool = false) -> void:
	var liquid: Array[Color] = ACID if toxic else OIL
	_flash(Vector3(0.0, 0.45, 0.0), 1.0, 5.0, 0.09, liquid[0])
	var lid := CylinderMesh.new()
	lid.top_radius = 0.275
	lid.bottom_radius = 0.275
	lid.height = 0.035
	lid.radial_segments = 14
	_throw(Models.piece(lid, "plank-toxic" if toxic else "gunlight"), Vector3(0.0, 0.86, 0.0), push * 0.6 + Vector3(0.3, 5.2, 0.0), Vector3(11.0, 1.0, 3.0), 0.03)
	for i in 2:
		var hoop := TorusMesh.new()
		hoop.inner_radius = 0.265
		hoop.outer_radius = 0.31
		hoop.rings = 14
		hoop.ring_segments = 5
		var side: Vector3 = Vector3(1.0 - 2.0 * i, 0.0, 0.5 - i).normalized()
		_throw(Models.piece(hoop, "plank-iron" if toxic else "metal"), Vector3(0.0, 0.25 + 0.4 * i, 0.0), side * 2.0 + push * 0.8 + Vector3.UP * 2.4, Vector3(4.0, 2.0, 7.0 * (1 - 2 * i)), 0.05)
	for i in 6:
		var out := Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 6.0 + 0.3)
		var stave: MeshInstance3D = _box(Vector3(0.24, 0.62, 0.025), "plank-toxic" if toxic else "gun", Vector3.ZERO)
		_throw(stave, out * 0.27 + Vector3(0.0, 0.42, 0.0), out * randf_range(1.3, 2.2) + push * 0.7 + Vector3.UP * randf_range(0.6, 1.6), out.cross(Vector3.DOWN) * randf_range(3.0, 5.0), 0.03)
		stave.rotation.y = atan2(out.x, out.z)
	for i in 18:
		var out := Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
		var drop: Puff = _puff(Vector3(0.0, 0.5, 0.0), randf_range(0.10, 0.26), out * randf_range(0.8, 2.8) + push * 0.6 + Vector3.UP * randf_range(2.0, 4.6), randf_range(0.5, 0.75), liquid)
		drop.fire = false

## Explosive barrel: a white-hot flash, a rolling fireball, a ring over the floor, then dark smoke.
func _fireball(blast: float) -> void:
	_flash(Vector3(0.0, 0.6, 0.0), blast * 1.45, 9.0, 0.13, Color("ffcf6a"))
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.55, 0.18)
	_light.omni_range = blast * 2.6
	_light.position = Vector3(0.0, 1.2, 0.0)
	add_child(_light)
	preload("res://scripts/render/env/env_lamp_map.gd").live(_light)
	_ring(blast)
	_fire_puff(Vector3(0.0, 0.7, 0.0), 1.45, Vector3.UP * 0.8, 0.78)
	var bits := 9 if Graphics.full_effects else 4
	for i in bits:
		var out := Vector3.FORWARD.rotated(Vector3.UP, i * TAU / float(bits) + randf() * 0.4)
		_fire_puff(out * 0.3 + Vector3(0.0, randf_range(0.3, 0.9), 0.0), randf_range(0.62, 0.98), out * blast * randf_range(2.4, 3.6) + Vector3.UP * randf_range(0.3, 1.8), randf_range(0.5, 0.78))
	for i in (5 if Graphics.full_effects else 2):
		_fire_puff(Vector3(randf_range(-0.3, 0.3), 1.0 + 0.25 * i, randf_range(-0.3, 0.3)), randf_range(0.55, 0.85), Vector3(randf_range(-0.6, 0.6), randf_range(2.2, 3.6), randf_range(-0.6, 0.6)), randf_range(0.7, 1.05))
	for i in 12:
		var out := Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 12.0 + randf() * 0.3)
		var hot: bool = i % 3 == 0
		var chunk: MeshInstance3D = _box(Vector3(0.07, 0.07, 0.07) if hot else Vector3(randf_range(0.10, 0.20), randf_range(0.2, 0.42), 0.03), "orange" if hot else (_bit(i) if not _bits.is_empty() else ["gunlight", "polymer"][i % 2]), Vector3.ZERO)
		if hot:
			chunk.set_meta("ember", true)
		_throw(chunk, out * 0.3 + Vector3(0.0, 0.5, 0.0), out * randf_range(3.5, 6.5) + Vector3.UP * randf_range(2.5, 5.0), Vector3(randf_range(-9, 9), randf_range(-9, 9), randf_range(-9, 9)), 0.04)

func _ring(blast: float, cold: bool = false) -> void:
	var body := Color("9cc8e8") if cold else Color("f0660f")
	var core := Color("ffffff") if cold else Color("fff2b8")
	var ring := Combat.drawn(Combat.hoop(), Combat.husk(body, core) if Graphics.full_effects else Combat.solid(body, core), DRAW_LAYER)
	ring.position = Vector3(0.0, 0.32, 0.0)
	ring.scale = Vector3(blast * 0.32, 0.95, blast * 0.32)
	ring.set_meta("span", blast * 0.88)
	add_child(ring)
	var heart := Combat.drawn(Combat.hoop(), Combat.solid(core, Color.WHITE), DRAW_LAYER)
	heart.name = "RingCore"
	heart.scale = Vector3(0.9, 0.55, 0.9)
	ring.add_child(heart)
	if Graphics.full_effects:
		var shell := Combat.drawn(Combat.hoop(), Combat.husk(body, core), DRAW_LAYER)
		shell.name = "RingShell"
		shell.scale = Vector3(1.08, 0.65, 1.08)
		ring.add_child(shell)
		for i in 5:
			var bit := Combat.drawn(Combat.shard(), Combat.solid(body, core), DRAW_LAYER)
			var yaw := float(i) * TAU / 5.0 + 0.3
			bit.position = Vector3(sin(yaw), 0.1, cos(yaw)) * 0.98
			bit.rotation = Vector3(0.7, yaw, 0.15)
			bit.scale = Vector3(0.14, 0.26, 0.14)
			ring.add_child(bit)
	_flashes.append({"node": ring, "born": 0.0, "life": 0.42})
	if Graphics.full_effects and not cold:
		var warp := MeshInstance3D.new()
		var plane := PlaneMesh.new()
		plane.size = Vector2.ONE * blast * 2.15
		warp.mesh = plane
		var haze := ShaderMaterial.new()
		haze.shader = WARP
		haze.set_shader_parameter("seed", randf() * TAU)
		haze.set_shader_parameter("warp", 0.008)
		warp.material_override = haze
		warp.layers = DRAW_LAYER
		warp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		warp.position = Vector3(0.0, 0.06, 0.0)
		add_child(warp)
		_flashes.append({"node": warp, "born": 0.0, "life": 0.28})

func _placed(crate: Array, turn: float) -> Array:
	return [(crate[0] as Vector3).rotated(Vector3.UP, turn), crate[1], turn + deg_to_rad(float(crate[2]))]

## Breaks one crate, given as [centre, size, yaw], into planks, a lid and corner caps.
func _shatter(crate: Array, push: Vector3, force: float, fall_open: bool, paint: String = "polymer") -> void:
	var centre: Vector3 = crate[0]
	var size: Vector3 = crate[1]
	var turn: float = crate[2]
	if paint == "plank":
		_splinter(centre, size, turn, push, force)
		return
	for i in 4:
		var out := Vector3.BACK.rotated(Vector3.UP, turn + i * PI * 0.5)
		var wide: float = size.x if i % 2 == 0 else size.z
		var deep: float = (size.z if i % 2 == 0 else size.x) * 0.5
		var rows: int = 1 if fall_open else 2
		for row in rows:
			var tall: float = size.y / rows
			var up: float = (row + 0.5) * tall - size.y * 0.5
			var plank := Node3D.new()
			plank.add_child(_box(Vector3(wide * 0.94, tall * 0.92, 0.035), paint, Vector3.ZERO))
			plank.add_child(_box(Vector3(wide * 0.56, tall * 0.5, 0.05), "dark", Vector3.ZERO))
			var speed: Vector3 = out * randf_range(1.5, 2.4) * force + push + Vector3.UP * (randf_range(0.4, 1.0) if fall_open else randf_range(1.2, 3.0)) * force
			var spin: Vector3 = out.cross(Vector3.DOWN) * (4.2 if fall_open else randf_range(4.0, 9.0)) + Vector3(0.0, 0.0 if fall_open else randf_range(-4.0, 4.0), 0.0)
			_throw(plank, centre + out * deep + Vector3.UP * up, speed, spin, 0.03)
			plank.rotation.y = turn + i * PI * 0.5
	var lid: Node3D = _box(Vector3(size.x, 0.05, size.z), "gun", Vector3.ZERO)
	lid.add_child(_box(Vector3(size.x * 0.7, 0.03, 0.05), "metal", Vector3(0.0, 0.035, 0.0)))
	lid.add_child(_box(Vector3(0.05, 0.03, 0.05), "orange", Vector3(size.x * 0.34, 0.04, size.z * 0.3)))
	_throw(lid, centre + Vector3.UP * size.y * 0.5, push * 0.5 + Vector3(randf_range(-0.4, 0.4), 4.4 if fall_open else 2.8, randf_range(-0.4, 0.4)) * force, Vector3(randf_range(4.0, 7.0), randf_range(-2.0, 2.0), randf_range(-3.0, 3.0)), 0.03)
	lid.rotation.y = turn
	for i in 6:
		var out := Vector3.FORWARD.rotated(Vector3.UP, turn + i * TAU / 6.0)
		_throw(_box(Vector3.ONE * 0.06, "gunlight", Vector3.ZERO), centre + out * size.x * 0.4 + Vector3.UP * randf_range(-0.2, 0.2), out * randf_range(2.0, 3.6) * force + push + Vector3.UP * randf_range(1.5, 3.8), Vector3(randf_range(-12, 12), randf_range(-12, 12), 0.0), 0.035)

## A wooden crate comes apart into loose boards and a few iron brackets.
func _splinter(centre: Vector3, size: Vector3, turn: float, push: Vector3, force: float) -> void:
	for i in 4:
		var out := Vector3.BACK.rotated(Vector3.UP, turn + i * PI * 0.5)
		var wide: float = size.x if i % 2 == 0 else size.z
		var deep: float = (size.z if i % 2 == 0 else size.x) * 0.5
		for row in 3:
			var board: Node3D = _box(Vector3(wide * randf_range(0.45, 0.95), 0.03, 0.12), "plank", Vector3.ZERO)
			var at: Vector3 = centre + out * deep + Vector3.UP * (row - 1) * size.y * 0.3
			_throw(board, at, out * randf_range(1.4, 2.8) * force + push + Vector3.UP * randf_range(1.2, 3.4) * force, Vector3(randf_range(-9, 9), randf_range(-5, 5), randf_range(-9, 9)), 0.02)
			board.rotation.y = turn + i * PI * 0.5
		var bracket: Node3D = _box(Vector3(0.12, 0.02, 0.05), "plank-iron", Vector3.ZERO)
		_throw(bracket, centre + out * deep, out * randf_range(2.0, 3.4) * force + push + Vector3.UP * randf_range(2.0, 3.8), Vector3(randf_range(-12, 12), randf_range(-12, 12), 0.0), 0.02)
	for i in 3:
		var lid: Node3D = _box(Vector3(size.x * 0.9, 0.03, size.z * 0.28), "plank", Vector3.ZERO)
		var off := Vector3(0.0, size.y * 0.5, (i - 1) * size.z * 0.32).rotated(Vector3.UP, turn)
		_throw(lid, centre + off, push * 0.5 + off * Vector3(3.0, 0.0, 3.0) + Vector3(randf_range(-0.6, 0.6), 4.0, randf_range(-0.6, 0.6)) * force, Vector3(randf_range(4.0, 7.0), randf_range(-2.0, 2.0), randf_range(-3.0, 3.0)), 0.02)
		lid.rotation.y = turn
	for i in 6:
		var out := Vector3.FORWARD.rotated(Vector3.UP, turn + i * TAU / 6.0)
		_throw(_box(Vector3(0.16, 0.02, 0.03), "plank", Vector3.ZERO), centre + out * size.x * 0.3, out * randf_range(2.0, 3.6) * force + push + Vector3.UP * randf_range(1.5, 3.8), Vector3(randf_range(-12, 12), randf_range(-12, 12), 0.0), 0.015)

func _box(size: Vector3, paint: String, at: Vector3) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var part: MeshInstance3D = Models.piece(mesh, paint)
	part.position = at
	return part

func _throw(node: Node3D, at: Vector3, speed: Vector3, spin: Vector3, rest: float) -> Piece:
	node.position = at
	add_child(node)
	var piece := Piece.new()
	piece.node = node
	piece.speed = speed
	piece.spin = spin
	piece.rest = rest
	piece.born = _age
	piece.life = PIECE_LIFE * randf_range(0.8, 1.1) if _holder == null else 2.5
	_pieces.append(piece)
	return piece

func _dust(at: Vector3, count: int, size: float, speed: float) -> void:
	if not Graphics.full_effects:
		count = ceili(count * 0.4)
	for i in count:
		var out := Vector3.FORWARD.rotated(Vector3.UP, i * TAU / count + randf() * 0.5)
		_puff(at + out * 0.25 + Vector3.UP * 0.18, size * randf_range(0.7, 1.2), out * speed * randf_range(0.7, 1.2) + Vector3.UP * 0.5, randf_range(0.38, 0.55), DUST)

func _fire_puff(at: Vector3, size: float, speed: Vector3, life: float) -> void:
	_puff(at, size, speed, life, FIRE).fire = true

func _puff(at: Vector3, size: float, speed: Vector3, life: float, tones: Array[Color]) -> Puff:
	var puff := Puff.new()
	# The outer ball is a broken shell, so the hot core and shards make the silhouette.
	var outer: Material = Combat.husk(tones[1], tones[0]) if size >= 0.4 else Combat.solid(tones[1], tones[0])
	puff.node = Combat.drawn(Combat.sphere(), outer)
	add_child(puff.node)
	puff.node.position = at
	puff.speed = speed
	puff.born = _age
	puff.life = life
	puff.size = size
	_tone(puff, tones, tones, 0.0)
	if size >= 0.4:
		var heart := Combat.drawn(Combat.sphere(), Combat.solid(tones[0], Color.WHITE))
		heart.name = "Core"
		heart.scale = Vector3.ONE * 0.42
		puff.node.add_child(heart)
		var shards := 4 if puff.fire else 2
		if Combat.cheap():
			shards = 2
		for i in shards:
			var bit := Combat.drawn(Combat.shard(), Combat.solid(tones[1], tones[0]))
			bit.name = "Shard%d" % i
			var yaw := float(i) * TAU / float(shards) + 0.35
			bit.rotation = Vector3(0.7, yaw, 0.3)
			bit.position = Vector3(sin(yaw), 0.18, cos(yaw)) * 0.55
			bit.scale = Vector3(1.15, 1.7, 1.15)
			puff.node.add_child(bit)
	puff.node.scale = Vector3.ONE * size * (0.52 if puff.fire else 0.26)
	_puffs.append(puff)
	return puff

func _tone(puff: Puff, from: Array[Color], to: Array[Color], share: float) -> void:
	_tone_node(puff.node, from, to, share)

func _tone_node(node: Node, from: Array[Color], to: Array[Color], share: float) -> void:
	if node is MeshInstance3D and (node as MeshInstance3D).material_override is ShaderMaterial:
		var paint := (node as MeshInstance3D).material_override as ShaderMaterial
		if str(node.name) == "Core":
			paint.set_shader_parameter("core_color", Color.WHITE)
			paint.set_shader_parameter("body_color", from[0].lerp(to[0], share))
		else:
			paint.set_shader_parameter("core_color", from[0].lerp(to[0], share))
			paint.set_shader_parameter("body_color", from[1].lerp(to[1], share))
	for child in node.get_children():
		_tone_node(child, from, to, share)

func _flash(at: Vector3, size: float, points: float, life: float, tone: Color) -> void:
	var star: MeshInstance3D = Combat.drawn(Combat.sphere(), Combat.husk(tone, Color(1.0, 0.98, 0.92)))
	star.position = at
	star.scale = Vector3.ONE * size * 0.38
	add_child(star)
	var heart := Combat.drawn(Combat.sphere(), Combat.solid(Color(1.0, 0.98, 0.92), Color.WHITE))
	heart.name = "Core"
	heart.scale = Vector3.ONE * 0.4
	star.add_child(heart)
	var spikes := 4 if not Graphics.full_effects else 6
	for i in spikes:
		var spike := Combat.drawn(Combat.shard(), Combat.solid(tone, Color(1.0, 0.98, 0.92)))
		var yaw := randf() * TAU + float(i) * TAU / float(spikes)
		spike.scale = Vector3(0.22, 0.7, 0.22)
		spike.rotation = Vector3(randf_range(-0.35, 0.35), yaw, 0.15)
		spike.position = Vector3(sin(yaw), 0.05, cos(yaw)) * 0.28
		star.add_child(spike)
	_flashes.append({"node": star, "born": _age, "life": life})

func _later(wait: float, action: Callable) -> void:
	_waiting.append({"at": _age + wait, "do": action})

func _process(delta: float) -> void:
	_age += delta
	for item in _waiting.duplicate():
		if _age >= float(item["at"]):
			_waiting.erase(item)
			(item["do"] as Callable).call()
	for flash in _flashes.duplicate():
		var t: float = (_age - float(flash["born"])) / float(flash["life"])
		var node: MeshInstance3D = flash["node"]
		if t >= 1.0:
			_flashes.erase(flash)
			node.queue_free()
		else:
			if node.has_meta("span"):
				var span: float = float(node.get_meta("span"))
				var grow: float = lerpf(0.28, 1.0, 1.0 - pow(1.0 - t, 3.0))
				node.scale = Vector3(span * grow, 0.72 + 0.22 * (1.0 - t), span * grow)
			_fade_solid(node, t)
	for piece in _pieces.duplicate():
		_move_piece(piece, delta)
	for puff in _puffs.duplicate():
		_move_puff(puff, delta)
	if _light != null:
		var fade: float = pow(maxf(1.0 - _age / 0.5, 0.0), 2.0)
		var flick: float = 0.72 + 0.28 * sin(_age * 54.0) * sin(_age * 31.0)
		_light.light_energy = 9.0 * fade * flick
	if _pieces.is_empty() and _puffs.is_empty() and _waiting.is_empty() and _flashes.is_empty():
		queue_free()

func _move_piece(piece: Piece, delta: float) -> void:
	var age: float = _age - piece.born
	if age >= piece.life:
		if _holder == null:
			_pieces.erase(piece)
			piece.node.queue_free()
		elif not piece.breaks.is_empty():
			_land(piece)
		else:
			_keep(piece)
		return
	piece.speed.y -= GRAVITY * delta
	var before: Vector3 = piece.node.position
	piece.node.position += piece.speed * delta
	if _holder != null and not get_parent().call("debris_inside", global_position + piece.node.position) and get_parent().call("debris_inside", global_position + before):
		piece.node.position = Vector3(before.x, piece.node.position.y, before.z)
		piece.speed = Vector3(-piece.speed.x * 0.4, piece.speed.y, -piece.speed.z * 0.4)
	var turn: float = piece.spin.length()
	if turn > 0.01:
		piece.node.global_rotate(piece.spin / turn, turn * delta)
	if piece.node.position.y < piece.rest and piece.speed.y < 0.0:
		if not piece.breaks.is_empty():
			_land(piece)
			return
		piece.node.position.y = piece.rest
		piece.speed = Vector3(piece.speed.x * 0.55, -piece.speed.y * 0.32, piece.speed.z * 0.55)
		piece.spin *= 0.5
		if piece.speed.y < 0.7:
			piece.speed.y = 0.0
			_settle(piece)
			if _holder != null:
				_keep(piece)
				return
	if _holder == null:
		var left: float = piece.life - age
		piece.node.scale = Vector3.ONE * maxf(minf(left / SHRINK_TIME, 1.0), 0.01)

func _size_of(piece: Piece) -> Vector3:
	var flat: Mesh = (piece.node as MeshInstance3D).mesh if piece.node is MeshInstance3D else (piece.node.get_child(0) as MeshInstance3D).mesh
	return flat.get_aabb().size

## Lies the piece flat on its widest side once it stops bouncing.
func _settle(piece: Piece) -> void:
	piece.spin = Vector3.ZERO
	var basis: Basis = piece.node.basis.orthonormalized()
	var up: Vector3 = basis.y
	var size: Vector3 = _size_of(piece)
	if size.z < size.y:
		up = basis.z
	var want: Vector3 = Vector3.UP if up.y >= 0.0 else Vector3.DOWN
	if up.cross(want).length() > 0.001:
		piece.node.basis = Basis(Quaternion(up, want).slerp(Quaternion.IDENTITY, 0.35)) * basis

## Leaves a landed piece on the floor for good. Debris is only drawn, so nothing collides with it.
func _keep(piece: Piece) -> void:
	_pieces.erase(piece)
	var at: Vector3 = global_position + piece.node.position
	if not get_parent().call("debris_fits", at):
		piece.node.queue_free()
		return
	var size: Vector3 = _size_of(piece)
	var basis: Basis = piece.node.basis.orthonormalized()
	var up: Vector3 = basis.z if size.z < size.y else basis.y
	var want: Vector3 = Vector3.UP if up.y >= 0.0 else Vector3.DOWN
	if up.cross(want).length() > 0.001:
		basis = Basis(Quaternion(up, want)) * basis
	# A slight lift and tilt per piece keeps overlapping debris from flickering.
	basis = Basis(Vector3.RIGHT, randf_range(-0.05, 0.05)) * Basis(Vector3.BACK, randf_range(-0.05, 0.05)) * basis
	at.y = global_position.y + 0.03 + minf(size.y, size.z) * 0.5 + randf() * 0.02
	if piece.node.has_meta("ember"):
		(piece.node as MeshInstance3D).material_override = _cooled()
	remove_child(piece.node)
	_holder.add_child(piece.node)
	piece.node.global_transform = Transform3D(basis, at)
	for part in piece.node.find_children("*", "GeometryInstance3D", true, false) + [piece.node]:
		if part is GeometryInstance3D:
			(part as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _cooled() -> Material:
	var spare: MeshInstance3D = Models.piece(BoxMesh.new(), "gun")
	var paint: Material = spare.material_override
	spare.free()
	return paint

## Lands everything still in the air, for when the player leaves mid-break.
func finish() -> void:
	if _holder != null:
		for item in _waiting.duplicate():
			_waiting.erase(item)
			(item["do"] as Callable).call()
		while not _pieces.is_empty():
			var piece: Piece = _pieces[0]
			if piece.breaks.is_empty():
				_keep(piece)
			else:
				_land(piece)
	_holder = null
	_pieces.clear()
	_waiting.clear()
	queue_free()

func _land(piece: Piece) -> void:
	var at: Vector3 = piece.node.position
	_pieces.erase(piece)
	piece.node.queue_free()
	_flash(at, 1.1, 6.0, 0.10, DUST[0])
	_shatter([at, piece.breaks[0], piece.breaks[1]], piece.speed * Vector3(0.5, 0.0, 0.5), 0.9, false, piece.breaks[2])
	_dust(at * Vector3(1, 0, 1), 5, 0.45, 1.5)

func _move_puff(puff: Puff, delta: float) -> void:
	var t: float = (_age - puff.born) / puff.life
	if t >= 1.0:
		_puffs.erase(puff)
		puff.node.queue_free()
		return
	var drop: bool = puff.speed.y != 0.0 and not puff.fire and puff.size < 0.3
	if drop:
		puff.speed.y -= GRAVITY * delta
		puff.node.position += puff.speed * delta
		puff.node.scale = Vector3.ONE * puff.size
		if puff.node.position.y < 0.05:
			_puffs.erase(puff)
			puff.node.queue_free()
		return
	puff.speed *= exp(-(7.2 if puff.fire else 3.5) * delta)
	puff.speed.y += (2.2 if puff.fire else 0.4) * delta
	puff.node.position += puff.speed * delta
	if puff.fire:
		# Snap out fast, then linger while the noise eats the cloud.
		var snap: float = 1.0 - pow(1.0 - minf(t * 8.0, 1.0), 4.0)
		puff.node.scale = Vector3.ONE * puff.size * lerpf(0.52, 0.78, snap)
		_wear(puff.node, smoothstep(0.38, 1.0, t), t, lerpf(1.6, 0.85, minf(t * 1.4, 1.0)))
		if t < 0.32:
			_tone(puff, FIRE, EMBER, smoothstep(0.08, 0.32, t))
		else:
			_tone(puff, EMBER, SMOKE, smoothstep(0.32, 0.78, t))
	else:
		puff.node.scale = Vector3.ONE * puff.size * (0.3 + 0.7 * (1.0 - pow(1.0 - minf(t * 2.2, 1.0), 3.0)))
		_wear(puff.node, smoothstep(0.45, 1.0, t), t, 1.0)

func _wear(node: Node, worn: float, age: float, power: float) -> void:
	if node is MeshInstance3D and (node as MeshInstance3D).material_override is ShaderMaterial:
		var paint := (node as MeshInstance3D).material_override as ShaderMaterial
		paint.set_shader_parameter("worn", worn)
		paint.set_shader_parameter("age", age)
		paint.set_shader_parameter("power", power)
		paint.set_shader_parameter("fade", 1.0 - age * 0.65)
	for child in node.get_children():
		_wear(child, worn, age, power)

func _fade_solid(node: Node, t: float) -> void:
	if node is MeshInstance3D and (node as MeshInstance3D).material_override is ShaderMaterial:
		((node as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("age", t)
		((node as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("fade", 1.0 - t)
	for child in node.get_children():
		_fade_solid(child, t)
