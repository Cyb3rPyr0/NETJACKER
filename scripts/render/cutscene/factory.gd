extends Node3D
## The factory J4ck is built in, and the room the tutorial is played in.
## Laid out around the end of the assembly line, as the cutscene is.

const Kit := preload("res://scripts/render/cutscene/cutscene_kit.gd")
const F := preload("res://scripts/render/cutscene/factory_kit.gd")
const Pose := preload("res://scripts/render/cutscene/cutscene_rig.gd")
const Batch := preload("res://scripts/render/env/env_batch.gd")
const Art := preload("res://scripts/render/hud/hud_art.gd")
const Fx := preload("res://scripts/render/foes/foe_fx.gd")
const Bits := preload("res://scripts/render/foes/foe_bits.gd")

## Where the end of the line stands in the world, and where J4ck lands off it.
const LINE := Vector3(1.5, 0, -9.0)
const LAND := Vector3(0, 0, 3.6)
const DECK := 0.82
const REST := Vector3(-12.4, 0.69, 3.4)
const WEST := -17.5
const EAST := 14.5
const NORTH := -6.5
const SOUTH := 21.5
const BEDS := 7
const BED_FROM := -13.0
## The floor that can be walked on.
const FLOOR: Array[Vector2] = [Vector2(-9.6, 1.2), Vector2(6.5, 1.2), Vector2(6.5, 5.0), Vector2(10.5, 5.0), Vector2(10.5, 17.2), Vector2(-9.5, 17.2), Vector2(-9.5, 13.4), Vector2(-13.5, 13.4), Vector2(-13.5, 5.6), Vector2(-9.6, 5.6)]
const ARENA := Vector2(-1.5, 9.0)
const CYAN := Color(0.35, 0.8, 1.0)
const AMBER := Color(1.0, 0.65, 0.3)
const COOL := Color(0.8, 0.9, 1.0)

static var _built: Dictionary = {}
static var _exit := false
## Wreck bodies to keep clear of tutorial pickups and the exit portal.
static var _solids: Array[Dictionary] = []
## South-wall door, local to the line. The hallway sits beyond it.
const DOOR := Vector2(-1.5, SOUTH)
const SPUR := 1.0

var slats: MultiMesh
var pallet: Node3D
var _signs: Array[Label3D] = []
var _glows: Array[Node3D] = []
var _arms: Array[Dictionary] = []
var _ram: Node3D
var _time := 0.0
var _lit := 1.0
var _due := 0.0
## Missing left shoulder of the reject beside the waking head, and the way out of that socket.
var _reject_spark := Vector3.ZERO
var _reject_out := Vector3.ZERO
var _reject_paint: ShaderMaterial
var _reject_body: SurfaceTool
var _reject_ink: SurfaceTool

# While building.
## Pieces are baked in blocks, so the ones off screen are not drawn.
var _blocks: Dictionary = {}
var _shade := PackedVector3Array()
var _lamps: Array = []
var _words: Array = []
var _count := 0

static func walk(exit: bool = false) -> Array[Vector2]:
	if not exit:
		return FLOOR
	var out: Array[Vector2] = []
	for p in FLOOR:
		if p == Vector2(10.5, 17.2):
			out.append(p)
			out.append(Vector2(DOOR.x + SPUR, 17.2))
			out.append(Vector2(DOOR.x + SPUR, SOUTH))
			out.append(Vector2(DOOR.x - SPUR, SOUTH))
			out.append(Vector2(DOOR.x - SPUR, 17.2))
			continue
		out.append(p)
	return out

static func outline(exit: bool = false) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in walk(exit):
		out.append(p + Vector2(LINE.x, LINE.z))
	return out

## Door on the walk outline, before the wall depth is added.
static func exit_door() -> Dictionary:
	return {"position": Vector2(LINE.x, LINE.z) + DOOR, "dir": Vector2i(0, 1), "kind": ""}

static func start() -> Vector3:
	return LINE + LAND

## Builds the factory into `room` and answers as EnvRoom.build does.
## `exit` opens the south door into the tutorial hallway.
static func build(room: Node3D, exit: bool = false) -> Dictionary:
	EnvRoom._hide_old(room)
	EnvFloor.drains.clear()
	EnvFloor.wet_cells.clear()
	EnvFloor.crushers.clear()
	EnvFloor.tube_cells.clear()
	EnvFloor.pad = Rect2()
	EnvBiome.fittings.clear()
	EnvBiome.Layout.holes = []
	EnvPanels.use_biome("forge")
	EnvPanels.Later.arena = ""
	EnvInterior.biome = "forge"
	EnvDoors.biome = "plant" if exit else "forge"
	EnvPanels.set_lamps(Color("35d6ff"))
	if _exit != exit:
		_built.clear()
		_exit = exit
	var shell := PackedVector2Array()
	for p in [Vector2(WEST, NORTH), Vector2(EAST, NORTH), Vector2(EAST, SOUTH), Vector2(WEST, SOUTH)]:
		shell.append(p + Vector2(LINE.x, LINE.z))
	EnvRoom._fit_floor(room, shell)
	var path := outline(exit)
	var gaps: Array = []
	if exit:
		gaps.append(exit_door())
	EnvWalls.solids(room, path, gaps)
	var me = load("res://scripts/render/cutscene/factory.gd").new()
	me.name = "EnvFactory"
	me.position = LINE
	room.add_child(me)
	me._make()
	var none: Array[Dictionary] = []
	none.append_array(EnvOuter.build(room, shell, [], "factory", 4))
	EnvLights.build(room, none, "factory", "forge", shell)
	for l: Array in _built.lamps:
		EnvLights.extra(room, LINE + l[0], l[1], l[2], l[3])
	var doors: Array = []
	if exit:
		var way: Dictionary = exit_door()
		way.position = way.position + Vector2(way.dir) * EnvEdge.DEPTH
		way.style = "a"
		way.glow = ""
		doors.append(EnvRoom._door(room, way, 0))
	EnvLights.bake(room)
	var blocked: Array[Dictionary] = []
	for s: Dictionary in _built.get("solids", []):
		var local: Vector3 = s.at
		blocked.append({"at": Vector3(LINE.x + local.x, 0.0, LINE.z + local.z), "radius": s.radius})
	return {"doors": doors, "blocked": blocked, "middle": Vector2(LINE.x + ARENA.x, LINE.z + ARENA.y), "stash": Vector2.ZERO}

func _make() -> void:
	if _built.is_empty():
		_plan()
	_reject_spark = _built.get("reject_spark", Vector3.ZERO)
	_reject_out = _built.get("reject_out", Vector3.ZERO)
	_show(_built.ground)
	for m: Mesh in _built.meshes:
		_show(m)
	_show_reject()
	add_child(Batch._caster(_built.shade))
	Kit.switch(1.0)
	Pose.still_paint().set_shader_parameter("dusk", 1.0)
	Pose.still_paint().set_shader_parameter("gain", 1.0)

	slats = MultiMesh.new()
	slats.transform_format = MultiMesh.TRANSFORM_3D
	slats.mesh = Kit.mesh("slat")
	slats.instance_count = BEDS * 5
	var mm := MultiMeshInstance3D.new()
	mm.multimesh = slats
	mm.layers = 2
	mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mm)
	pallet = Kit.make(self, "pallet")
	pallet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	park()

	for w: Array in _built.words:
		var l := Label3D.new()
		l.text = w[0]
		l.font = Art.FONT_SLANT
		l.font_size = 72
		l.pixel_size = w[3]
		l.modulate = w[2]
		l.outline_size = 0
		l.double_sided = false
		l.layers = 2
		l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		l.transform = w[1]
		l.set_meta("c", w[2])
		add_child(l)
		_signs.append(l)

	preload("res://scripts/render/env/screen_detail.gd").attach(self, "factory")
	_ram = F.make(self, "ram", PRESS + Vector3(0, 2.2, 0))
	for i in ARMS.size():
		var a: Array = ARMS[i]
		var arm := {"at": a[0], "goal": a[1], "a": Kit.make(self, "link_a"), "b": Kit.make(self, "link_b"), "tip": Kit.make(self, "torch"), "phase": i * 1.7}
		arm.glow = Fx.glow(self, Fx.FLARE, Color(1.0, 0.75, 0.35), 0.4, a[1], false)
		arm.halo = Fx.glow(self, Fx.HALO, Color(0.65, 0.85, 1.0), 1.4, a[1], false, 0.7)
		for k in ["a", "b", "tip"]:
			arm[k].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_arms.append(arm)
	_glows.append(Fx.glow(self, Fx.HALO, CYAN, 4.0, REACTOR + Vector3(0, 1.9, 0.6), false, 0.5))
	_process(0.0)

func _show(mesh: Mesh) -> void:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.layers = 2
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)

## Moves the belt and its pallet.
func run(x: float, moved: float) -> void:
	pallet.position = Vector3(x, DECK, 0)
	for i in slats.instance_count:
		slats.set_instance_transform(i, Transform3D(Basis(), Vector3(BED_FROM + fposmod(i * 0.4 + moved, BEDS * 2.0), 0, 0)))

## Leaves the line as it stands after the cutscene.
func park() -> void:
	run(0.0, 9.8)

## Dims the factory for the cutscene. `dusk` lights the dead frames, `lit` the lamps and signs.
func dim(dusk: float, gain: float, lit: float) -> void:
	Pose.still_paint().set_shader_parameter("dusk", dusk)
	Pose.still_paint().set_shader_parameter("gain", gain)
	if _reject_paint != null:
		_reject_paint.set_shader_parameter("dusk", dusk)
		_reject_paint.set_shader_parameter("gain", gain)
	Kit.switch(lit)
	if is_equal_approx(lit, _lit):
		return
	_lit = lit
	for l in _signs:
		var c: Color = l.get_meta("c")
		l.modulate = Color(c.r * lit, c.g * lit, c.b * lit, c.a)
	for g in _glows:
		g.visible = lit > 0.02
		((g as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("power", 0.5 * lit)

func _process(delta: float) -> void:
	_time += delta
	var beat := fmod(_time, 3.2) / 3.2
	var down := smoothstep(0.55, 0.62, beat) * (1.0 - smoothstep(0.7, 0.95, beat))
	_ram.position.y = lerpf(2.3, 1.05, down)
	_due -= delta
	var emit := _due <= 0.0
	if emit:
		_due = 0.08
	for arm in _arms:
		var t: float = _time + arm.phase
		var work := fmod(t, 4.0) < 2.2
		var ease := smoothstep(2.2, 2.8, fmod(t, 4.0)) * (1.0 - smoothstep(3.4, 4.0, fmod(t, 4.0)))
		var root: Vector3 = arm.at + Vector3(0, 0.75, 0)
		var out: Vector3 = (arm.goal - arm.at) * Vector3(1, 0, 1)
		var rest: Vector3 = root + out * 0.6 + Vector3(0, 1.3, 0)
		var goal: Vector3 = (arm.goal + out.cross(Vector3.UP).normalized() * sin(t * 2.0) * 0.25).lerp(rest, ease)
		reach(arm.a, arm.b, arm.tip, root, goal, Vector3.UP - out.normalized() * 0.3, (out.normalized() + Vector3.DOWN * 1.4).normalized(), true, 1.25)
		var on := work and _lit > 0.5
		arm.glow.visible = on
		arm.halo.visible = on
		if on:
			arm.glow.position = goal
			arm.halo.position = goal
			arm.glow.scale = Vector3.ONE * randf_range(0.25, 0.5)
			if emit and delta > 0.0 and is_inside_tree():
				var p = Bits.pool(get_parent())
				for i in Bits.count(2):
					p.emit(Bits.SPARK, global_position + goal, Vector3(randf_range(-1, 1), randf_range(0.2, 1.2), randf_range(-1, 1)).normalized() * 3.0, 0.5, 0.04, Color(1.0, 0.72, 0.3), 9.0, 1.2)

## Bends a two-link arm so its tip meets `goal`.
static func reach(a: Node3D, b: Node3D, tip: Node3D, root: Vector3, goal: Vector3, pole: Vector3, dir: Vector3, torch: bool, thick := 1.0) -> void:
	var l1 := 1.6
	var l2 := 1.5
	var wrist: Vector3 = goal - dir * (0.4 if torch else 0.32)
	var d := wrist - root
	var len := clampf(d.length(), 0.3, (l1 + l2) * 0.99)
	var line := d.normalized()
	wrist = root + line * len
	var along := (l1 * l1 - l2 * l2 + len * len) / (2.0 * len)
	var bend := (pole - line * pole.dot(line)).normalized()
	var elbow := root + line * along + bend * sqrt(maxf(l1 * l1 - along * along, 0.0))
	var axis := line.cross(bend).normalized()
	_link(a, root, elbow, axis, Vector3(0.7 * thick, l1 / 1.4, 0.7 * thick))
	_link(b, elbow, wrist, axis, Vector3(0.75 * thick, l2 / 1.3, 0.75 * thick))
	_link(tip, wrist, wrist + dir, axis, Vector3.ONE)

static func _link(m: Node3D, a: Vector3, b: Vector3, axis: Vector3, size: Vector3) -> void:
	var y := (b - a).normalized()
	var x := (axis - y * axis.dot(y)).normalized()
	m.transform = Transform3D(Basis(x * size.x, y * size.y, x.cross(y) * size.z), a)

# --- building ---

const PRESS := Vector3(6.6, 0, -4.6)
const REACTOR := Vector3(12.4, 0, -4.4)
## Floor arms and what they weld.
const ARMS: Array = [
	[Vector3(9.6, 0, -3.6), Vector3(9.6, 1.15, -1.6)],
	[Vector3(13.4, 0, 6.0), Vector3(12.0, 1.15, 7.6)],
	[Vector3(-16.2, 0, 11.6), Vector3(-15.0, 1.15, 10.0)],
]

func _put(id: String, x: float, z: float, yaw := 0.0, y := 0.0, size := 1.0) -> void:
	var m: ArrayMesh = Kit.mesh(id.substr(1)) if id.begins_with("@") else F.mesh(id)
	var t := Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * size), Vector3(x, y, z))
	var st := _block("k", x, z)
	st[0].append_from(m, 0, t)
	if m.get_surface_count() > 1:
		st[1].append_from(m, 1, t)
	var box := m.get_aabb()
	if box.size.y > 0.5 and not id in ["rail", "bollard", "@rack", "shelf", "low_wall", "corner"]:
		_cast(t, box.grow(-0.12) if box.size.x > 0.6 else box)

func _cast(t: Transform3D, b: AABB) -> void:
	var c: Array[Vector3] = []
	for i in 8:
		c.append(t * b.get_endpoint(i))
	for f in [[0, 1, 3, 2], [4, 5, 7, 6], [0, 1, 5, 4], [2, 3, 7, 6], [0, 2, 6, 4], [1, 3, 7, 5]]:
		for i in [0, 1, 2, 0, 2, 3]:
			_shade.append(c[f[i]])

func _wreck(missing: Array, pose: String, x: float, z: float, yaw := 0.0, y := 0.0) -> void:
	_count += 1
	var seed := _count * 7 + 3 + int(x * 17 + z * 31)
	var r := Pose.wreck(self, missing, pose, seed)
	r.position = Vector3(x, y, z)
	r.rotation.y = yaw
	# The reject by the waking head had its left foot through the floor.
	var reject := pose == "sit" and missing == ["arms.L"] and is_equal_approx(x, REST.x - 2.1) and is_equal_approx(z, REST.z - 0.7)
	if reject:
		_plant_reject(r)
	_solids.append({"at": Vector3(x, 0.0, z), "radius": 1.15})
	# This one stays on its own paint, so its lamps can flicker without lighting every wreck.
	if reject:
		_reject_body = _tool()
		_reject_ink = _tool()
		Pose.freeze(r, _reject_body, _reject_ink)
		return
	var st := _block("f", x, z)
	Pose.freeze(r, st[0], st[1])

## Square both feet, then lift the frame so both soles sit on the floor.
func _plant_reject(r: Node3D) -> void:
	var me = r.get_meta("rig")
	# Same seated bend on both sides, shins forward, so the feet can sit square.
	me.leg("L", Vector3(0.18, 0.22, 1.0), Vector3(0.08, -0.2, 1.0))
	me.leg("R", Vector3(0.18, 0.22, 1.0), Vector3(0.08, -0.2, 1.0))
	# Yaw is already on the root. A second yaw twists the soles off the rest heading.
	me.flat_foot("L")
	me.flat_foot("R")
	me.sk.force_update_all_bone_transforms()
	var left := _sole(me, "feet.L")
	var right := _sole(me, "feet.R")
	var floor_y := 0.016
	var lift := floor_y - minf(left, right)
	if lift > 0.0:
		r.position.y += lift
		me.sk.force_update_all_bone_transforms()
	var place: Transform3D = r.transform * (r.get_child(0) as Node3D).transform
	var shoulder: Vector3 = place * me.sk.get_bone_global_pose(me.sk.find_bone("upper.L")).origin
	var chest: Vector3 = place * me.sk.get_bone_global_pose(me.sk.find_bone("chest")).origin
	var out := shoulder - chest
	out.y = 0.0
	if out.length_squared() < 0.0001:
		out = Vector3(-1, 0, 0)
	_reject_spark = shoulder
	_reject_out = out.normalized()

## The reject that sparks, drawn apart from the other still frames.
func _show_reject() -> void:
	var mesh: Mesh = _built.get("reject_mesh")
	if mesh == null:
		return
	_reject_paint = Pose.still_paint().duplicate() as ShaderMaterial
	_reject_paint.set_shader_parameter("lamp_on", 0.0)
	_reject_paint.set_shader_parameter("dusk", 1.0)
	_reject_paint.set_shader_parameter("gain", 1.0)
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.layers = 2
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.set_surface_override_material(0, _reject_paint)
	add_child(m)

## Lamps on this reject only. Other dead frames stay dark.
func reject_lamps(k: float) -> void:
	if _reject_paint != null:
		_reject_paint.set_shader_parameter("lamp_on", k)

## Lowest skinned point of one foot, in the factory's space.
func _sole(me: Object, id: String) -> float:
	var mesh := me.mounts[id].meshes[0] as MeshInstance3D
	var sk: Skeleton3D = me.sk
	var skin: Skin = mesh.skin
	var arrays := mesh.mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var stride := 4 if bones.size() < verts.size() * 8 else 8
	var low := 999.0
	for i in verts.size():
		var posed := Vector3.ZERO
		var total := 0.0
		for k in stride:
			var w: float = weights[i * stride + k]
			if w <= 0.0:
				continue
			var bind := bones[i * stride + k]
			var bone := skin.get_bind_bone(bind)
			if bone < 0:
				bone = sk.find_bone(skin.get_bind_name(bind))
			posed += ((sk.get_bone_global_pose(bone) * skin.get_bind_pose(bind)) * verts[i]) * w
			total += w
		if total > 0.0:
			posed /= total
		low = minf(low, (sk.global_transform * posed).y)
	return low

func _part(key: String, at: Vector3, turn := Vector3.ZERO, size := 1.15) -> void:
	var slot := key.get_slice(".", 0)
	var side := key.get_slice(".", 1) if key.contains(".") else ""
	var st := _block("f", at.x, at.z)
	# Rig keys include the frame id and the arm and leg scales.
	Pose.loose_part("%s/frame/%s/1.00/1.00" % [slot, side], Transform3D(Basis.from_euler(turn).scaled(Vector3.ONE * size), at), st[0], st[1])

func _lamp(at: Vector3, c: Color, energy: float, reach_: float) -> void:
	_lamps.append([at, c, energy, reach_])

func _say(text: String, at: Vector3, c: Color, size: float, yaw := 0.0, flat := false) -> void:
	var b := Basis(Vector3.UP, yaw) * (Basis(Vector3.RIGHT, -PI / 2) if flat else Basis())
	_words.append([text, Transform3D(b, at), c, size])

func _tool() -> SurfaceTool:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	return s

func _block(kind: String, x: float, z: float) -> Array:
	var key := "%s%d%d" % [kind, clampi(floori((x - WEST) / 11.0), 0, 2), clampi(floori((z - NORTH) / 9.5), 0, 2)]
	if not _blocks.has(key):
		_blocks[key] = [_tool(), _tool()]
	return _blocks[key]

func _plan() -> void:
	_solids.clear()
	_walls()
	_line()
	_rejects()
	_works()
	_sides()
	var meshes: Array[Mesh] = []
	for key: String in _blocks:
		var st: Array = _blocks[key]
		if key.begins_with("f"):
			meshes.append(Pose.still_mesh(st[0], st[1]))
			continue
		var solid: ArrayMesh = st[0].commit()
		solid.surface_set_material(0, Kit.paint())
		st[1].commit(solid)
		if solid.get_surface_count() > 1:
			solid.surface_set_material(1, Kit._ink())
		meshes.append(solid)
	_blocks.clear()
	var reject_mesh: Mesh = null
	if _reject_body != null:
		reject_mesh = Pose.still_mesh(_reject_body, _reject_ink)
		_reject_body = null
		_reject_ink = null
	_built = {"ground": _ground(), "meshes": meshes, "shade": Batch._shade_mesh(_shade), "lamps": _lamps, "words": _words, "solids": _solids, "reject_spark": _reject_spark, "reject_out": _reject_out, "reject_mesh": reject_mesh}
	_shade = PackedVector3Array()

func _walls() -> void:
	var north := ["wall", "pods", "booth", "board", "pods", "wall", "shutter", "wall"]
	for i in north.size():
		_bay(north[i], Vector3(WEST + 2 + i * 4, 0, NORTH), 0.0, i)
	var west := ["wall", "wall", "pods", "shutter", "wall", "booth", "wall"]
	for i in west.size():
		_bay(west[i], Vector3(WEST, 0, SOUTH - 2 - i * 4), PI / 2, i + 8)
	var east := ["wall", "booth", "pods", "wall", "shutter", "wall", "wall"]
	for i in east.size():
		_bay(east[i], Vector3(EAST, 0, NORTH + 2 + i * 4), -PI / 2, i + 16)
	if _exit:
		_south_door()
	else:
		for i in 8:
			_put("low_wall", WEST + 2 + i * 4, SOUTH, PI)
	for x in [WEST, EAST]:
		_put("corner", x, NORTH)

## Camera-side wall with the real plant doorway cut in.
func _south_door() -> void:
	var Plant := preload("res://scripts/render/env/plant_kit.gd")
	var half: float = EnvPanels.TILE * 0.5
	_south_run(WEST, DOOR.x - half)
	_south_run(DOOR.x + half, EAST)
	var mesh: ArrayMesh = Plant.door_wall(true)
	var t := Transform3D(Basis(Vector3.UP, PI), Vector3(DOOR.x, 0.0, SOUTH))
	var st := _block("k", DOOR.x, SOUTH)
	st[0].append_from(mesh, 0, t)
	if mesh.get_surface_count() > 1:
		st[1].append_from(mesh, 1, t)
	_lamp(Vector3(DOOR.x, 2.0, SOUTH - 1.4), CYAN, 2.0, 6.0)

func _south_run(from: float, to: float) -> void:
	var length: float = to - from
	if length < 0.05:
		return
	var count: int = maxi(1, roundi(length / 4.0))
	var width: float = length / count
	for i in count:
		var x: float = from + (i + 0.5) * width
		var m: ArrayMesh = F.mesh("low_wall")
		var stretch := width / 4.0
		var t := Transform3D(Basis(Vector3.UP, PI) * Basis.from_scale(Vector3(stretch, 1.0, 1.0)), Vector3(x, 0.0, SOUTH))
		var st := _block("k", x, SOUTH)
		st[0].append_from(m, 0, t)
		if m.get_surface_count() > 1:
			st[1].append_from(m, 1, t)
	_say("J4CK ASSEMBLY", Vector3(WEST + 14, 3.6, NORTH + 0.4), Art.CYAN, 0.0052)
	_say("LINE 04", Vector3(WEST + 14, 2.95, NORTH + 0.4), Art.GOLD, 0.0075)

func _bay(id: String, at: Vector3, yaw: float, n: int) -> void:
	_put(id, at.x, at.z, yaw)
	var b := Basis(Vector3.UP, yaw)
	match id:
		"pods":
			var gaps := [["head", "arms.L"], ["legs"], ["chest", "arms.R"], ["arms"], ["legs.L", "hands.R"], ["head"]]
			for s in 2:
				var p: Vector3 = at + b * Vector3(-0.85 + s * 1.7, 0, 0.5)
				_wreck(gaps[(n * 2 + s) % gaps.size()], "hang", p.x, p.z, yaw, 0.75)
			_lamp(at + b * Vector3(0, 1.8, 1.8), CYAN, 2.2, 5.5)
		"booth":
			_lamp(at + b * Vector3(0, 2.6, 2.0), CYAN, 2.0, 6.0)
		"board":
			_lamp(at + b * Vector3(0, 2.6, 1.6), CYAN, 2.0, 6.0)
		"shutter":
			_lamp(at + b * Vector3(0, 3.0, 1.6), AMBER, 1.8, 5.5)
		_:
			_lamp(at + b * Vector3(0, 3.2, 1.8), AMBER, 2.4, 7.0)

func _line() -> void:
	for i in BEDS:
		_put("@bed", BED_FROM + 1 + i * 2, 0)
	_put("@bed_end", 1, 0)
	_put("tunnel", -13.6, 0)
	for i in 5:
		_put("@column", -12 + i * 3, 0)
		_put("@feeder", -8.0 + i * 1.6, -1.75)
		_lamp(Vector3(-10.5 + i * 3, 3.4, -1.0), AMBER, 2.0, 6.5)
	_put("@post", 3, 0)
	_lamp(Vector3(0, 2.5, 2.0), CYAN, 2.0, 6.0)

## The corner where the head wakes.
func _rejects() -> void:
	var g := REST
	_put("@plinth", g.x, g.z)
	_put("crate", g.x - 2.85, g.z - 0.95, 1.25)
	_wreck(["arms.L"], "sit", g.x - 2.1, g.z - 0.7, 1.25)
	_wreck(["head", "legs.R"], "lie", g.x + 1.9, g.z - 0.6, -1.3)
	_wreck(["chest", "arms.R"], "slump", g.x + 1.3, g.z - 1.85, -0.6)
	_wreck(["legs", "arms.R"], "prone", g.x - 1.1, g.z - 1.75, 1.4)
	_put("bin", g.x - 3.6, g.z - 3.6, PI / 2)
	_junk(Vector3(g.x - 3.6, 0.8, g.z - 3.6), PI / 2)
	_put("crate_small", g.x - 3.9, g.z + 0.6, 0.3)
	_put("crate_small", g.x - 2.9, g.z - 1.0, 0.9, 0.98, 0.8)
	_part("head", Vector3(g.x + 0.9, 0.16, g.z + 0.7), Vector3(0.2, -0.8, 1.4))
	_part("arms.L", Vector3(g.x - 1.0, 0.1, g.z + 0.9), Vector3(0, 0.7, 0))
	_part("legs.R", Vector3(g.x + 2.2, 0.1, g.z + 1.2), Vector3(PI / 2, 0.5, 0))
	_put("bollard", -9.6, 5.6)
	_put("bollard", -9.6, 1.5)
	_say("REJECTS", Vector3(-11.6, 0.03, 5.0), Color(0.85, 0.3, 0.25, 0.8), 0.009, 0.0, true)
	_lamp(Vector3(g.x, 3.0, g.z + 1.0), Color(1.0, 0.45, 0.35), 1.8, 6.0)

func _junk(at: Vector3, yaw: float) -> void:
	var b := Basis(Vector3.UP, yaw)
	var bits := [["head", Vector3(-0.5, 0.05, 0.1), Vector3(0.3, 0.5, 0.6)], ["arms.R", Vector3(0.2, 0.1, -0.2), Vector3(0, 0.4, 0.3)],
		["legs.L", Vector3(0.4, 0.15, 0.15), Vector3(0.4, 0, 1.1)], ["chest", Vector3(-0.05, 0.0, 0.15), Vector3(-1.2, 0.3, 0)],
		["hands.L", Vector3(0.6, 0.1, -0.25), Vector3(0, 1, 0.5)], ["head", Vector3(0.1, 0.2, -0.2), Vector3(-0.5, 2, 0.2)]]
	for p: Array in bits:
		_part(p[0], at + b * p[1], p[2] + Vector3(0, yaw, 0))

func _stocked(x: float, z: float, yaw: float) -> void:
	_put("shelf", x, z, yaw)
	var b := Basis(Vector3.UP, yaw)
	var o := Vector3(x, 0, z)
	for i in 3:
		_part("head", o + b * Vector3(-0.75 + i * 0.75, 2.07, 0.05), Vector3(0, yaw + (i - 1) * 0.2, 0))
	for i in 3:
		_part("chest", o + b * Vector3(-0.75 + i * 0.75, 1.28, 0.05), Vector3(0, yaw, 0))
	for i in 3:
		_part("legs.L" if i % 2 else "legs.R", o + b * Vector3(-0.75 + i * 0.75, 0.42, 0.0), Vector3(PI / 2, yaw, 0), 0.95)

func _hung(x: float, z: float, yaw: float, gaps: Array) -> void:
	_put("@rack", x, z, yaw)
	for i in 3:
		var p := Vector3(x, 0, z) + Basis(Vector3.UP, yaw) * Vector3(-0.95 + i * 0.95, 0, 0.1)
		_wreck(gaps[i], "hang", p.x, p.z, yaw, 0.62)

func _on_table(x: float, z: float, yaw: float, gaps: Array) -> void:
	_put("table", x, z, yaw)
	_wreck(gaps, "lie", x, z, yaw + PI / 2, 0.8)

## Behind the line and beyond its end.
func _works() -> void:
	_put("tanks", -15.6, -5.2)
	_stocked(-8.6, -5.4, 0.0)
	_put("console", -5.6, -4.4, 0.15)
	_put("bench", -1.6, -5.3)
	_part("head", Vector3(-1.9, 1.12, -5.2), Vector3(0, 0.4, 0))
	_part("arms.R", Vector3(-1.2, 1.05, -5.2), Vector3(0, 0.3, 0))
	_put("cart", -3.6, -4.6, 0.3)
	_wreck(["arms.R", "feet.L"], "sit", -5.4, -3.6, 0.3)
	_wreck(["head", "chest"], "lie", -8.6, -3.7, 1.5)
	_wreck(["legs.L", "arms.L"], "sit", -1.4, -4.3, 0.2)
	_hung(3.0, -5.6, 0.0, [["head"], ["arms.L", "legs.R"], ["chest"]])
	_put("press", PRESS.x, PRESS.z)
	_put("stack", 6.4, -1.8, 0.1)
	_put("arm_base", ARMS[0][0].x, ARMS[0][0].z)
	_on_table(9.6, -1.5, 0.0, ["head", "arms.R", "legs.L"])
	_put("reactor", REACTOR.x, REACTOR.z)
	_lamp(REACTOR + Vector3(-0.5, 2.0, 1.5), CYAN, 3.0, 8.0)
	_lamp(PRESS + Vector3(0, 2.5, 2.0), AMBER, 2.2, 6.0)
	_put("crate", 12.6, -1.2, 0.2)
	_put("crate_small", 12.6, -1.2, -0.2, 0.98)
	_wreck(["arms", "legs.R"], "sit", 11.6, -0.4, -0.5)
	for i in 2:
		_put("rail", 3.5 + i * 2.0, 1.0)
	_put("bollard", 1.9, 1.0)

func _sides() -> void:
	# West.
	var w := PI / 2
	_stocked(-16.6, 8.0, w)
	_put("arm_base", ARMS[2][0].x, ARMS[2][0].z)
	_on_table(-15.0, 10.2, w, ["arms.L", "chest"])
	_put("block", -15.2, 14.4, w)
	_wreck(["head", "arms.R"], "sit", -14.5, 14.0, w + 0.2)
	_wreck(["legs.L"], "sit", -14.5, 14.9, w - 0.3)
	_wreck(["arms.L", "legs.R", "chest"], "prone", -15.0, 17.6, 0.4)
	_put("crate", -16.5, 19.8, 0.1)
	_put("crate", -15.2, 20.4, -0.2)
	_put("crate_small", -16.5, 19.8, 0.4, 0.98)
	_put("cart", -14.4, 7.0, w + 0.2)
	# East.
	var e := -PI / 2
	_put("console", 12.8, 2.6, e)
	_put("arm_base", ARMS[1][0].x, ARMS[1][0].z)
	_on_table(12.0, 7.8, e, ["legs", "arms.R"])
	_put("bin", 12.0, 11.2, e)
	_junk(Vector3(12.0, 0.8, 11.2), e)
	_wreck(["head", "arms"], "lie", 11.7, 14.0, 0.3)
	_put("stack", 13.0, 17.0, e)
	_wreck(["arms.L", "feet.R"], "sit", 12.0, 16.8, e + 0.3)
	_put("crate", 13.2, 20.2, 0.3)
	_put("cart", 11.6, 20.4, -0.4)
	# South, kept low for the camera.
	_wreck(["legs.R", "arms.L"], "lie", -10.5, 18.8, 1.4)
	_put("stack", -6.8, 19.6, 0.1)
	_wreck(["head", "legs.L"], "prone", -3.6, 18.7, -1.3)
	_put("bin", 1.0, 19.4)
	_junk(Vector3(1.0, 0.8, 19.4), 0.0)
	_wreck(["arms", "chest"], "lie", 4.6, 18.9, 1.7)
	_put("crate_small", 7.6, 20.2, 0.2)
	_wreck(["chest", "legs"], "slump", 8.4, 18.6, 0.4)
	_part("head", Vector3(-8.4, 0.16, 18.2), Vector3(0, 1.0, 1.5))
	_part("arms.R", Vector3(-0.8, 0.1, 18.1), Vector3(0, 0.4, 0))
	_part("legs.L", Vector3(6.6, 0.1, 18.3), Vector3(PI / 2, 1.2, 0))
	# Repair bays cut into two corners of the floor.
	_put("bollard", 6.5, 5.0)
	_put("bollard", -9.5, 13.4)
	_put("block", 8.3, 2.2, -0.2)
	_put("crate", 10.2, 2.6, 0.2)
	_put("crate_small", 10.2, 2.6, -0.3, 0.98, 0.9)
	_wreck(["chest", "arms.L"], "sit", 7.8, 3.0, -0.3)
	_wreck(["legs", "head"], "sit", 8.9, 3.2, 0.1)
	_wreck(["arms.R", "legs.L"], "lie", 9.6, 4.1, 1.3)
	_part("arms.R", Vector3(7.4, 0.1, 4.3), Vector3(0, 1.2, 0))
	_put("crate", -12.6, 14.3, 0.25)
	_put("crate_small", -12.6, 14.3, 0.6, 0.98, 0.9)
	_put("crate_small", -11.3, 14.1, -0.2)
	_wreck(["arms.R", "legs.L"], "sit", -12.3, 15.3, 0.35)
	_wreck(["head", "arms.L"], "slump", -11.0, 15.0, -0.5)
	_wreck(["chest", "legs.R"], "lie", -11.4, 16.6, 1.4)
	_lamp(Vector3(8.5, 3.0, 4.5), AMBER, 1.8, 6.0)
	_lamp(Vector3(-11.0, 3.0, 16.5), AMBER, 1.8, 6.0)
	for p in [Vector3(-14.5, 3, 10), Vector3(-14.5, 3, 15), Vector3(11.5, 3, 8), Vector3(11.5, 3, 15), Vector3(-8, 3, 19), Vector3(4, 3, 19)]:
		_lamp(p, COOL if p.z < 18 else AMBER, 1.8, 6.5)
	for p in [Vector3(-7, 5, 6), Vector3(4, 5, 6), Vector3(-7, 5, 13), Vector3(4, 5, 13)]:
		_lamp(p, COOL, 1.2, 10.0)

func _ground() -> ArrayMesh:
	var k = F.new()
	k.ink = false
	var mid := Vector3((WEST + EAST) * 0.5, 0, (NORTH + SOUTH) * 0.5)
	k.patch(mid + Vector3(0, -0.01, 0), EAST - WEST + 1.0, SOUTH - NORTH + 1.0, Kit.GRIME)
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	for i in 16:
		for j in 14:
			var c := Vector3(WEST + 1 + i * 2, 0, NORTH + 1 + j * 2)
			var inside := Geometry2D.is_point_in_polygon(Vector2(c.x, c.z), PackedVector2Array(walk(_exit)))
			var r := rng.randf()
			var tone: int = Kit.IRON if r < 0.7 else (Kit.STONE if r < 0.85 else Kit.RUST)
			if not inside:
				tone = Kit.DARK if r < 0.7 else Kit.RUST
			k.patch(c, 1.94, 1.94, tone)
			if not inside:
				continue
			for s in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				k.patch(c + Vector3(s.x * 0.85, 0.004, s.y * 0.85), 0.07, 0.07, Kit.GRIME)
			var far := Vector2(c.x, c.z).distance_to(ARENA)
			if far > 5.0 and absf(c.x) > 2.5:
				if r > 0.93:
					k.patch(c + Vector3(0, 0.004, 0), 1.4, 1.0, Kit.BLACK)
					for n in 9:
						k.patch(c + Vector3(-0.6 + n * 0.15, 0.008, 0), 0.07, 0.95, Kit.GREY)
				elif r > 0.88:
					k.patch(c + Vector3(0, 0.004, 0), 1.3, 1.3, Kit.GRIME)
					k.patch(c + Vector3(0, 0.008, 0), 1.2, 1.2, Kit.VERD)
					k.patch(c + Vector3(0, 0.012, 0.4), 0.4, 0.08, Kit.BLACK)
	var y := 0.016
	# Edge of the test floor.
	for i in FLOOR.size():
		var a := FLOOR[i]
		var b := FLOOR[(i + 1) % FLOOR.size()]
		var inward := EnvWalls.inward_of(a, b, PackedVector2Array(FLOOR))
		var m := (a + b) * 0.5 + inward * 0.2
		k.band(Vector3(m.x, y, m.y), a.distance_to(b), 0.3, absf(a.x - b.x) < 0.1)
		var m2 := (a + b) * 0.5 + inward * 0.6
		var along_z := absf(a.x - b.x) < 0.1
		k.patch(Vector3(m2.x, y, m2.y), 0.06 if along_z else a.distance_to(b) - 1.2, a.distance_to(b) - 1.2 if along_z else 0.06, Kit.OCHRE)
	# Lane off the line.
	for s in [-1.1, 1.1]:
		k.patch(Vector3(s, y, 3.2), 0.12, 2.6, Kit.OCHRE)
	for i in 2:
		var z := 2.4 + i * 1.1
		for s in [-1.0, 1.0]:
			k.shape([Vector2(0, z + 0.3), Vector2(s * 0.7, z - 0.2), Vector2(s * 0.7, z + 0.05), Vector2(0, z + 0.55)], y, Kit.OCHRE)
	# Calibration circle in the middle.
	var c := Vector3(ARENA.x, y, ARENA.y)
	var disc := []
	for i in 48:
		disc.append(ARENA + Vector2.from_angle(TAU * i / 48.0) * 4.2)
	k.shape(disc, y, Kit.RUST)
	k.arc(c + Vector3(0, 0.004, 0), 4.0, 4.2, Kit.OCHRE, 48)
	k.arc(c + Vector3(0, 0.004, 0), 2.6, 2.7, Kit.STONE, 40)
	k.arc(c + Vector3(0, 0.004, 0), 1.0, 1.12, Kit.OCHRE, 24)
	for i in 24:
		var a := TAU * i / 24.0
		var l := 0.5 if i % 6 == 0 else 0.22
		var d := Vector3(cos(a), 0, sin(a))
		k.patch(c + d * (3.9 - l * 0.5) + Vector3(0, 0.004, 0), l, 0.08, Kit.OCHRE, false, -a)
	for i in 4:
		var a := TAU * i / 4.0 + PI / 4.0
		k.arc(c + Vector3(0, 0.006, 0), 3.05, 3.13, Kit.G_CYAN, 8, a - 0.4, a + 0.4)
		var d := Vector3(cos(a - PI / 4.0), 0, sin(a - PI / 4.0))
		k.patch(c + d * 1.85 + Vector3(0, 0.004, 0), 1.4, 0.06, Kit.STONE, false, -(a - PI / 4.0))
	# Cable trenches from the circle to the sides.
	for s in [-1.0, 1.0]:
		var from := 4.3
		var to := 11.4
		var len := to - from
		var m := c + Vector3(s * (from + len * 0.5), 0, 0)
		k.patch(m, len, 0.7, Kit.BLACK)
		for n in int(len / 0.25):
			k.patch(m + Vector3(-len * 0.5 + 0.12 + n * 0.25, 0.004, 0), 0.14, 0.6, Kit.GREY)
		for e in [-0.4, 0.4]:
			k.patch(m + Vector3(0, 0, e), len, 0.06, Kit.OCHRE)
	# Corner brackets.
	for q in [Vector2(8.6, 15.3), Vector2(-11.6, 7.4)]:
		var sx := -signf(q.x - ARENA.x)
		var sz := -signf(q.y - ARENA.y)
		k.patch(Vector3(q.x + sx * 0.7, y, q.y), 1.5, 0.14, Kit.OCHRE)
		k.patch(Vector3(q.x, y, q.y + sz * 0.7), 0.14, 1.5, Kit.OCHRE)
	# Guide lights down both sides.
	for i in 14:
		var z := 2.6 + i * 1.0
		for x in [-12.2, 9.2]:
			if absf(z - ARENA.y) > 0.8 and (z > 6.5 and z < 12.5 if x < 0 else z > 6.0 and z < 15.0):
				k.patch(Vector3(x, y, z), 0.24, 0.5, Kit.BLACK)
				k.patch(Vector3(x, y + 0.004, z), 0.1, 0.34, Kit.G_CYAN if i % 2 else Kit.G_AMBER)
	# Trench under the line.
	k.patch(Vector3(-6, 0.01, 0), 15.5, 2.6, Kit.BLACK)
	_say("CALIBRATION BAY", Vector3(ARENA.x, 0.03, ARENA.y + 5.4), Color(0.62, 0.55, 0.36, 0.7), 0.013, 0.0, true)
	_say("04", Vector3(ARENA.x, 0.03, ARENA.y), Color(0.62, 0.55, 0.36, 0.8), 0.016, 0.0, true)
	return k.commit()
