extends RefCounted
## Undercity stone meshes: flat floor slabs, channel curbs, water, and the grated culvert wall tile.
## Extra paints are read by env_undercity.gdshader. Green holds brightness, blue picks a patch of stone.

const WATER := 8
const INK := 5
const MASONRY := 9
const BLOCK := 10
const IRON := 11
const TUNNEL := 12
const FLOW := 13
const CURB := 14
const PLANK := 15

## Floor tiles are laid FLOOR_DROP below the ground.
const FLOOR_TOP := 0.115
const WATER_TOP := -0.55

## Culvert in wall space: +Z faces the room, the wall face is at z 0.08 and the floor starts at z 0.5.
const HALF := 1.0
const TOP := 2.4
const FACE := 0.34
const REAR := -0.1
const FLOOR_EDGE := 0.5
const DEEP := -1.2
const LEVEL := WATER_TOP - 0.092
const FOOT := LEVEL - 0.25
const RADIUS := 0.74
const RING := 0.22
const SPRING := 0.5
## The arch carries on below its widest point, so the mouth reads as round.
const SWEEP := 0.5
const STEPS := 16

static var _st: SurfaceTool

static func _begin() -> void:
	_st = SurfaceTool.new()
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)

static func _end() -> ArrayMesh:
	var mesh := _st.commit()
	_st = null
	return mesh

static func _put(at: Vector3, n: Vector3, paint: int, light: float, patch: float) -> void:
	_st.set_color(Color8(paint * 16, roundi(clampf(light, 0.0, 1.0) * 255.0), roundi(clampf(patch, 0.0, 1.0) * 255.0)))
	_st.set_normal(n)
	_st.add_vertex(at)

static func _tri(a: Vector3, b: Vector3, c: Vector3, n: Vector3, paint: int, light: float = 1.0, patch: float = 0.0) -> void:
	# Godot draws clockwise faces.
	if (c - a).cross(b - a).dot(n) < 0.0:
		var held := b
		b = c
		c = held
	_put(a, n, paint, light, patch)
	_put(b, n, paint, light, patch)
	_put(c, n, paint, light, patch)

static func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, paint: int, light: float = 1.0, patch: float = 0.0) -> void:
	_tri(a, b, c, n, paint, light, patch)
	_tri(a, c, d, n, paint, light, patch)

## Quad whose first two corners and last two corners have different brightness.
static func _fade(a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, paint: int, near: float, far: float) -> void:
	var flip: bool = (c - a).cross(b - a).dot(n) < 0.0
	var pts: Array[Vector3] = [a, b, c, a, c, d]
	var ls: Array[float] = [near, near, far, near, far, far]
	if flip:
		pts = [a, c, b, a, d, c]
		ls = [near, far, near, near, far, far]
	for i in 6:
		_put(pts[i], n, paint, ls[i], 0.0)

static func _flat(x0: float, x1: float, z0: float, z1: float, y: float, paint: int, light: float = 1.0) -> void:
	_quad(Vector3(x0, y, z0), Vector3(x1, y, z0), Vector3(x1, y, z1), Vector3(x0, y, z1), Vector3.UP, paint, light)

## Pushes a flat outline through Z. `inside` flips the side faces to line a tunnel.
static func _prism(outline: PackedVector2Array, z0: float, z1: float, paint: int, light: float = 1.0, patch: float = 0.0, front: bool = true, back: bool = true) -> void:
	var shape := outline.duplicate()
	if Geometry2D.is_polygon_clockwise(shape):
		shape.reverse()
	var index := Geometry2D.triangulate_polygon(shape)
	for i in range(0, index.size(), 3):
		var a := shape[index[i]]
		var b := shape[index[i + 1]]
		var c := shape[index[i + 2]]
		if front:
			_tri(Vector3(a.x, a.y, z1), Vector3(b.x, b.y, z1), Vector3(c.x, c.y, z1), Vector3.BACK, paint, light, patch)
		if back:
			_tri(Vector3(a.x, a.y, z0), Vector3(b.x, b.y, z0), Vector3(c.x, c.y, z0), Vector3.FORWARD, paint, light, patch)
	for i in shape.size():
		var a := shape[i]
		var b := shape[(i + 1) % shape.size()]
		var e := (b - a).normalized()
		var n := Vector3(e.y, -e.x, 0.0)
		_quad(Vector3(a.x, a.y, z1), Vector3(b.x, b.y, z1), Vector3(b.x, b.y, z0), Vector3(a.x, a.y, z0), n, paint, light, patch)

static func _rect(x0: float, x1: float, y0: float, y1: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y1)])

static func _box(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, paint: int, light: float = 1.0, patch: float = 0.0) -> void:
	_prism(_rect(x0, x1, y0, y1), z0, z1, paint, light, patch)

## Same box with a dark hull behind it, which draws the outline.
static func _inked(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, paint: int, light: float = 1.0, patch: float = 0.0, w: float = 0.012) -> void:
	_box(x0, x1, y0, y1, z0, z1, paint, light, patch)
	_hull(_rect(x0 - w, x1 + w, y0 - w, y1 + w), z0 - w, z1 + w)

static func _hull(outline: PackedVector2Array, z0: float, z1: float) -> void:
	var shape := outline.duplicate()
	if Geometry2D.is_polygon_clockwise(shape):
		shape.reverse()
	var index := Geometry2D.triangulate_polygon(shape)
	for i in range(0, index.size(), 3):
		var a := shape[index[i]]
		var b := shape[index[i + 1]]
		var c := shape[index[i + 2]]
		_tri(Vector3(a.x, a.y, z1), Vector3(b.x, b.y, z1), Vector3(c.x, c.y, z1), Vector3.FORWARD, INK, 1.0, 1.0)
		_tri(Vector3(a.x, a.y, z0), Vector3(b.x, b.y, z0), Vector3(c.x, c.y, z0), Vector3.BACK, INK, 1.0, 1.0)
	for i in shape.size():
		var a := shape[i]
		var b := shape[(i + 1) % shape.size()]
		var e := (b - a).normalized()
		_quad(Vector3(a.x, a.y, z1), Vector3(b.x, b.y, z1), Vector3(b.x, b.y, z0), Vector3(a.x, a.y, z0), Vector3(-e.y, e.x, 0.0), INK, 1.0, 1.0)

static func _grow(outline: PackedVector2Array, w: float) -> PackedVector2Array:
	var mid := Vector2.ZERO
	for p in outline:
		mid += p
	mid /= outline.size()
	var out := PackedVector2Array()
	for p in outline:
		out.append(p + (p - mid).normalized() * w * 1.4)
	return out

# Floor

static func slab(span: Vector2) -> ArrayMesh:
	_begin()
	_flat(-span.x * 0.5, span.x * 0.5, -span.y * 0.5, span.y * 0.5, FLOOR_TOP, 0)
	return _end()

static func water() -> ArrayMesh:
	_begin()
	_flat(-1.0, 1.0, -1.0, 1.0, WATER_TOP, WATER)
	return _end()

## Water along each channel, given as the centres of its cells. UV runs across and along the flow,
## so the current follows every bend. A blue of 1 tells the shader to use it.
static func stream(flows: Array) -> ArrayMesh:
	_begin()
	for flow in flows:
		var path: PackedVector2Array = flow.duplicate()
		var reach := 1.0 + FLOOR_EDGE - FACE
		path.insert(0, path[0] + (path[0] - path[1]).normalized() * reach)
		path.append(path[-1] + (path[-1] - path[-2]).normalized() * reach)
		var gone := 0.0
		var left := Vector2.ZERO
		var right := Vector2.ZERO
		for i in path.size():
			var a: Vector2 = (path[maxi(i, 1)] - path[maxi(i, 1) - 1]).normalized()
			var b: Vector2 = (path[mini(i + 1, path.size() - 1)] - path[mini(i + 1, path.size() - 1) - 1]).normalized()
			var side := Vector2(-a.y, a.x)
			if a.dot(b) < 0.5:
				side += Vector2(-b.y, b.x)
			var l: Vector2 = path[i] + side
			var r: Vector2 = path[i] - side
			if i > 0:
				var next: float = gone + path[i].distance_to(path[i - 1])
				var pts: Array[Vector2] = [left, right, r, l]
				var uvs: Array[Vector2] = [Vector2(0, gone), Vector2(2, gone), Vector2(2, next), Vector2(0, next)]
				var order: Array[int] = [0, 1, 2, 0, 2, 3]
				if (right - left).cross(r - left) < 0.0:
					order = [0, 2, 1, 0, 3, 2]
				for k in order:
					_st.set_uv(uvs[k])
					_put(Vector3(pts[k].x, WATER_TOP, pts[k].y), Vector3.UP, WATER, 1.0, 1.0)
				gone = next
			left = l
			right = r
	return _end()

## Floor beside water. The slab runs to the edge and drops into the channel.
## Each side in `sides` is a quarter turn; side 0 drops on +Z.
static func curb(sides: Array[int], top: bool = true) -> ArrayMesh:
	_begin()
	if top:
		_flat(-1.0, 1.0, -1.0, 1.0, FLOOR_TOP, 0)
	for side in sides:
		var turn := Basis(Vector3.UP, side * PI * 0.5)
		var out: Vector3 = turn * Vector3.BACK
		var a: Vector3 = turn * Vector3(-1.0, FLOOR_TOP, 1.0)
		var b: Vector3 = turn * Vector3(1.0, FLOOR_TOP, 1.0)
		var drop := Vector3(0.0, WATER_TOP - 0.1 - FLOOR_TOP, 0.0)
		_fade(a, b, b + drop, a + drop, out if top else -out, CURB, 1.0, 0.5)
	return _end()

## Wooden footbridge over one channel cell. Local +Z is the way across.
## Planks run into both side beams and the deck rests on the floor at either end.
static func bridge() -> ArrayMesh:
	_begin()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var count := 10
	var pitch := 0.245
	for i in count:
		var z := -1.225 + pitch * i
		var lift := rng.randf_range(-0.006, 0.006)
		_inked(-0.86, 0.86, 0.09, 0.15 + lift, z + 0.03, z + pitch - 0.03, PLANK, rng.randf_range(0.78, 1.0), rng.randf() * 0.45, 0.008)
	for x in [-0.5, 0.5]:
		_box(x - 0.06, x + 0.06, -0.04, 0.09, -1.0, 1.0, PLANK, 0.5, 0.7)
	for side in [-1.0, 1.0]:
		var x: float = side * 0.87
		_inked(x - 0.06, x + 0.06, 0.02, 0.32, -1.24, 1.24, PLANK, 0.72, 0.6 + side * 0.05)
		for z in [-1.12, 0.0, 1.12]:
			_inked(x - 0.08, x + 0.08, 0.02, 0.4, z - 0.08, z + 0.08, PLANK, 0.62, 0.8)
			_box(x - 0.09, x + 0.09, 0.24, 0.3, z - 0.09, z + 0.09, IRON, 1.0)
	return _end()

# Walls

## Plain stone wall with a stepped stone base. The shader draws one large slab per 2 m, matching the floor.
static func plain_wall() -> ArrayMesh:
	_begin()
	_box(-HALF, HALF, 0.0, TOP, -0.08, 0.08, MASONRY)
	_box(-HALF, HALF, 0.0, 0.46, 0.08, 0.3, MASONRY, 0.92)
	_box(-HALF, HALF, 0.46, 0.62, 0.08, 0.2, MASONRY, 0.96)
	return _end()

static func corner() -> ArrayMesh:
	_begin()
	_box(-0.09, 0.09, 0.0, TOP + 0.004, -0.09, 0.09, MASONRY)
	return _end()

## Stone wall around a doorway, with a dark recess behind the door.
static func doorway(opening: float, height: float, recess: float) -> ArrayMesh:
	_begin()
	var h := opening * 0.5
	_box(-HALF, -h, 0.0, TOP, -0.08, 0.08, MASONRY)
	_box(h, HALF, 0.0, TOP, -0.08, 0.08, MASONRY)
	_box(-h, h, height, TOP, -0.08, 0.08, MASONRY)
	var back := -0.08 - recess
	_quad(Vector3(-h, 0, back), Vector3(h, 0, back), Vector3(h, height, back), Vector3(-h, height, back), Vector3.BACK, INK)
	for s in [-1.0, 1.0]:
		var x: float = s * h
		_quad(Vector3(x, 0, -0.08), Vector3(x, 0, back), Vector3(x, height, back), Vector3(x, height, -0.08), Vector3(-s, 0, 0), INK)
	_quad(Vector3(-h, height, -0.08), Vector3(h, height, -0.08), Vector3(h, height, back), Vector3(-h, height, back), Vector3.DOWN, INK)
	_flat(-h, h, back, -0.08, 0.0, INK)
	return _end()

## Low stone strip between the floor and the wall.
static func border(length: float, depth: float, rise: float) -> ArrayMesh:
	_begin()
	_box(-length * 0.5, length * 0.5, 0.0, rise, -depth * 0.5, depth * 0.5, MASONRY, 0.9)
	return _end()

# Culvert

static func _arc(r: float, t: float) -> Vector2:
	return Vector2(cos(t) * r, SPRING + sin(t) * r)

## The mouth, from the right foot over the top to the left foot.
static func _mouth(r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var from := -SWEEP
	var to := PI + SWEEP
	var leg := _arc(r, from).x
	pts.append(Vector2(leg, FOOT))
	for i in STEPS + 1:
		pts.append(_arc(r, lerpf(from, to, float(i) / STEPS)))
	pts.append(Vector2(-leg, FOOT))
	return pts

static func _wedge(r0: float, r1: float, t0: float, t1: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 5:
		pts.append(_arc(r1, lerpf(t0, t1, i / 4.0)))
	for i in 5:
		pts.append(_arc(r0, lerpf(t1, t0, i / 4.0)))
	return pts

static func _cap(mouth: PackedVector2Array, z: float, n: Vector3, paint: int, light: float) -> void:
	var index := Geometry2D.triangulate_polygon(mouth)
	for i in range(0, index.size(), 3):
		var a := mouth[index[i]]
		var b := mouth[index[i + 1]]
		var c := mouth[index[i + 2]]
		_tri(Vector3(a.x, a.y, z), Vector3(b.x, b.y, z), Vector3(c.x, c.y, z), n, paint, light)

static func wall() -> ArrayMesh:
	_begin()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var mouth := _mouth(RADIUS)
	var cap := TOP - 0.22

	# Masonry body with the mouth cut out, open at the bottom.
	var body := PackedVector2Array([Vector2(HALF, FOOT), Vector2(HALF, cap), Vector2(-HALF, cap), Vector2(-HALF, FOOT)])
	for i in range(mouth.size() - 1, -1, -1):
		body.append(mouth[i])
	_prism(body, REAR, FACE, MASONRY, 1.0, 0.0, true, false)
	# Closed back, so the outside of the wall looks solid.
	_quad(Vector3(-HALF, 0.0, REAR), Vector3(HALF, 0.0, REAR), Vector3(HALF, cap, REAR), Vector3(-HALF, cap, REAR), Vector3.FORWARD, MASONRY, 1.0)

	# Tunnel lining. The shader only draws it through the mouth, so it can run behind the wall.
	for i in mouth.size() - 1:
		var a := mouth[i]
		var b := mouth[i + 1]
		var e := (b - a).normalized()
		var n := Vector3(-e.y, e.x, 0.0)
		var ia := a + Vector2(n.x, n.y) * 0.004
		var ib := b + Vector2(n.x, n.y) * 0.004
		_fade(Vector3(ia.x, ia.y, FACE), Vector3(ib.x, ib.y, FACE), Vector3(ib.x, ib.y, -0.1), Vector3(ia.x, ia.y, -0.1), n, TUNNEL, 0.8, 0.35)
		_fade(Vector3(ia.x, ia.y, -0.1), Vector3(ib.x, ib.y, -0.1), Vector3(ib.x, ib.y, DEEP), Vector3(ia.x, ia.y, DEEP), n, TUNNEL, 0.35, 0.0)
	_cap(mouth, DEEP, Vector3.BACK, TUNNEL, 0.0)

	# Water runs from the floor edge through the grate and into the dark.
	_fade(Vector3(-RADIUS, LEVEL, FACE), Vector3(RADIUS, LEVEL, FACE), Vector3(RADIUS, LEVEL, -0.2), Vector3(-RADIUS, LEVEL, -0.2), Vector3.UP, FLOW, 1.0, 0.5)
	_fade(Vector3(-RADIUS, LEVEL, -0.2), Vector3(RADIUS, LEVEL, -0.2), Vector3(RADIUS, LEVEL, DEEP), Vector3(-RADIUS, LEVEL, DEEP), Vector3.UP, FLOW, 0.5, 0.0)
	# Channel banks between the floor edge and the culvert face.
	for s in [-1.0, 1.0]:
		var x: float = s * HALF
		_fade(Vector3(x, 0.12, FLOOR_EDGE), Vector3(x, 0.12, FACE), Vector3(x, FOOT, FACE), Vector3(x, FOOT, FLOOR_EDGE), Vector3(-s, 0, 0), CURB, 1.0, 0.5)

	# Arch stones.
	var count := 7
	var from := -SWEEP
	var to := PI + SWEEP
	for i in count:
		var t0 := lerpf(from, to, float(i) / count) + 0.01
		var t1 := lerpf(from, to, float(i + 1) / count) - 0.01
		var key := i == count / 2
		var outer := RADIUS + RING + (0.1 if key else rng.randf_range(-0.01, 0.01))
		var z1 := FACE + (0.1 if key else rng.randf_range(0.05, 0.07))
		var stone := _wedge(RADIUS - 0.01, outer, t0, t1)
		_prism(stone, FACE - 0.02, z1, BLOCK, 1.0 if key else rng.randf_range(0.92, 1.0), rng.randf(), true, false)
		_hull(_grow(stone, 0.01), FACE - 0.02, z1 + 0.006)
	# Legs of the arch run down into the water.
	var foot := _arc(RADIUS, -SWEEP)
	var outer_foot := _arc(RADIUS + RING, -SWEEP)
	for s in [-1.0, 1.0]:
		var xa: float = s * (foot.x - 0.01)
		var xb: float = s * (outer_foot.x + 0.02)
		_inked(minf(xa, xb), maxf(xa, xb), FOOT, outer_foot.y + 0.06, FACE - 0.02, FACE + 0.04, BLOCK, 0.95, rng.randf())

	# One capstone along the top.
	_inked(-1.01, 1.01, cap, TOP + 0.06, REAR - 0.03, FACE + 0.07, BLOCK, 0.95, 0.4)

	# Iron grate set back inside the mouth. Bars end under the water.
	var gz := FACE - 0.1
	for i in STEPS:
		var t0 := lerpf(from, to, float(i) / STEPS)
		var t1 := lerpf(from, to, float(i + 1) / STEPS)
		_prism(_wedge(RADIUS - 0.07, RADIUS + 0.01, t0, t1), gz - 0.04, gz + 0.04, IRON, 0.8)
	for s in [-1.0, 1.0]:
		var xa: float = s * (foot.x - 0.07)
		var xb: float = s * (foot.x + 0.01)
		_box(minf(xa, xb), maxf(xa, xb), FOOT, foot.y + 0.04, gz - 0.04, gz + 0.04, IRON, 0.8)
	var bars := 8
	for i in bars:
		var x := lerpf(-foot.x + 0.07, foot.x - 0.07, float(i + 1) / (bars + 1))
		var top := SPRING + sqrt(maxf(RADIUS * RADIUS - x * x, 0.0)) - 0.03
		_box(x - 0.03, x + 0.03, FOOT, top, gz - 0.03, gz + 0.03, IRON, 1.0)
	_box(-RADIUS + 0.03, RADIUS - 0.03, SPRING - 0.1, SPRING - 0.03, gz + 0.02, gz + 0.06, IRON, 0.95)
	return _end()
