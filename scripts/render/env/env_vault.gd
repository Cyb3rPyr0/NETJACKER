extends RefCounted
## Plans the Server vault floor before any furniture goes down: a walkway two tiles wide from door
## to door, then pads of special tiles that the furniture stands on. Everything else is plain.

const TILE := 2.0
const WALK := 7
const VENT := 4
const MAT := 9
const WAYS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
const TURN := 6

## Corner of tile (0, 0) and the number of tiles.
static var origin := Vector2.ZERO
static var count := Vector2i.ZERO
## Tile -> kind of tile planned for it.
static var laid: Dictionary = {}
static var whole: Dictionary = {}

static func clear() -> void:
	laid = {}
	whole = {}
	count = Vector2i.ZERO

static func plan(outline: PackedVector2Array, doors: Array, middle: Vector2, walkway: bool) -> void:
	clear()
	var bounds := Rect2(outline[0], Vector2.ZERO)
	for p in outline:
		bounds = bounds.expand(p)
	origin = bounds.position
	count = Vector2i((bounds.size / TILE).round())
	# Slide the grid half a tile when that puts the doors on a seam, so the walkway meets them squarely.
	for axis in 2:
		var off := 0
		var on := 0
		for door in doors:
			if door.dir[axis] == 0:
				if posmod(roundi(door.position[axis] - origin[axis]), 2) == 1:
					off += 1
				else:
					on += 1
		if off > on:
			origin[axis] -= 1.0
			count[axis] += 1
	for x in count.x:
		for y in count.y:
			var c := centre(Vector2i(x, y))
			var inside := true
			for k in [Vector2(-0.9, -0.9), Vector2(0.9, -0.9), Vector2(0.9, 0.9), Vector2(-0.9, 0.9)]:
				if not Geometry2D.is_point_in_polygon(c + k, outline):
					inside = false
					break
			if inside:
				whole[Vector2i(x, y)] = true
	if walkway and not doors.is_empty():
		_walkway(outline, doors, middle)

static func centre(cell: Vector2i) -> Vector2:
	return origin + (Vector2(cell) + Vector2(0.5, 0.5)) * TILE

static func cell_at(p: Vector2) -> Vector2i:
	return Vector2i(((p - origin) / TILE).floor())

## The four tiles round a grid corner.
static func _around(node: Vector2i) -> Array[Vector2i]:
	return [node, node + Vector2i(-1, 0), node + Vector2i(0, -1), node + Vector2i(-1, -1)]

static func _walkway(outline: PackedVector2Array, doors: Array, middle: Vector2) -> void:
	var cost: Dictionary = {}
	for x in range(1, count.x):
		for y in range(1, count.y):
			var n := Vector2i(x, y)
			if _around(n).all(func(c: Vector2i) -> bool: return whole.has(c)):
				var wall := EnvShapes.wall_distance(outline, origin + Vector2(n) * TILE)
				cost[n] = 1 if wall > 3.5 else 3
	var starts: Array = []
	for door in doors:
		var inward: Vector2i = -door.dir
		# Start at or just outside the wall, so half tiles at the door are covered too.
		var n := Vector2i(((door.position - origin) / TILE + Vector2(door.dir) * 0.3).round())
		var lead: Array[Vector2i] = [n]
		for i in 4:
			n += inward
			lead.append(n)
			if cost.has(n):
				break
		cost[n] = cost.get(n, 1)
		starts.append({"lead": lead, "way": WAYS.find(inward)})
	# Gather where the doors line up, as near the middle as that allows.
	var want := Vector2i(((middle - origin) / TILE).round())
	var home := want
	for s in starts:
		var n: Vector2i = s.lead[-1]
		var axis := 0 if WAYS[s.way].x == 0 else 1
		if absi(n[axis] - home[axis]) <= 2 and (want[axis] == home[axis] or absi(n[axis] - home[axis]) < absi(want[axis] - home[axis])):
			want[axis] = n[axis]
	var hub := want
	var low := INF
	for n in cost:
		var d: float = Vector2(n - want).length() + cost[n]
		if d < low:
			low = d
			hub = n
	var net: Dictionary = {hub: []}
	# Doors in line with the hub go first, so the others branch off a straight run.
	starts.sort_custom(func(a, b): return _order(a.lead[-1] - hub) < _order(b.lead[-1] - hub))
	var ends: Dictionary = {}
	for s in starts:
		var route := _route(s.lead[-1], s.way, cost, net)
		var path: Array = s.lead + route.slice(1)
		ends[path[0]] = true
		for i in path.size():
			if not net.has(path[i]):
				net[path[i]] = []
			if i > 0 and not net[path[i]].has(path[i - 1]):
				net[path[i]].append(path[i - 1])
				net[path[i - 1]].append(path[i])
	if starts.size() > 1:
		var tip := hub
		while net.has(tip) and net[tip].size() == 1 and not ends.has(tip):
			var next: Vector2i = net[tip][0]
			net[next].erase(tip)
			net.erase(tip)
			tip = next
	for n in net:
		for c in _around(n):
			if c.x >= 0 and c.y >= 0 and c.x < count.x and c.y < count.y:
				laid[c] = WALK

static func _order(off: Vector2i) -> int:
	return (0 if off.x == 0 or off.y == 0 else 10000) - off.length_squared()

static func _route(from: Vector2i, heading: int, cost: Dictionary, net: Dictionary) -> Array:
	if net.has(from):
		return [from]
	var best: Dictionary = {Vector3i(from.x, from.y, heading): 0}
	var back: Dictionary = {}
	var buckets: Dictionary = {0: [Vector3i(from.x, from.y, heading)]}
	var now := 0
	var found := Vector3i(-1, -1, -1)
	while not buckets.is_empty() and found.z < 0:
		if not buckets.has(now):
			now += 1
			continue
		var s: Vector3i = buckets[now].pop_back()
		if buckets[now].is_empty():
			buckets.erase(now)
		if best[s] != now:
			continue
		var at := Vector2i(s.x, s.y)
		if net.has(at):
			found = s
			break
		for way in 4:
			var next: Vector2i = at + WAYS[way]
			if way == (s.z ^ 1) or not cost.has(next):
				continue
			var c: int = now + cost[next] + (TURN if way != s.z else 0)
			# Join the walkway head on. Running alongside it would make it wider than two tiles.
			if not net.has(next):
				for w in WAYS:
					if net.has(next + w):
						c += TURN * 2
						break
			var key := Vector3i(next.x, next.y, way)
			if c < best.get(key, 1 << 30):
				best[key] = c
				back[key] = s
				if not buckets.has(c):
					buckets[c] = []
				buckets[c].append(key)
	var out: Array = []
	if found.z < 0:
		return [from]
	while true:
		out.push_front(Vector2i(found.x, found.y))
		if not back.has(found):
			break
		found = back[found]
	return out

## True when every tile in `area` is whole and unplanned, with `gap` tiles of plain floor round it.
static func is_open(area: Rect2i, gap: int = 0) -> bool:
	var grown := area.grow(gap)
	for x in range(grown.position.x, grown.end.x):
		for y in range(grown.position.y, grown.end.y):
			var c := Vector2i(x, y)
			if laid.has(c) or (area.has_point(c) and not whole.has(c)):
				return false
	return true

## True when a tile of that kind lies right beside `area`.
static func touches(area: Rect2i, tile: int) -> bool:
	var grown := area.grow(1)
	for x in range(grown.position.x, grown.end.x):
		for y in range(grown.position.y, grown.end.y):
			if laid.get(Vector2i(x, y), -1) == tile:
				return true
	return false

static func claim(area: Rect2i, tile: int) -> void:
	for x in range(area.position.x, area.end.x):
		for y in range(area.position.y, area.end.y):
			laid[Vector2i(x, y)] = tile

static func rect(area: Rect2i) -> Rect2:
	return Rect2(origin + Vector2(area.position) * TILE, Vector2(area.size) * TILE)

## The tiles a `wide` by `deep` pad covers when it faces `yaw` from the corner nearest `at`.
static func pad_near(at: Vector2, yaw: float, wide: int, deep: int) -> Rect2i:
	var span := Vector2i(deep, wide) if absf(sin(yaw)) > 0.7 else Vector2i(wide, deep)
	return Rect2i(((at - origin) / TILE - Vector2(span) * 0.5).round(), span)
