extends RefCounted
## Plans the guide line on a Clinic floor. The line leaves the middle of every doorway and meets
## the lines from the other doors, going round furniture where it can. It runs on a 1 m grid,
## because most doors sit on the seam between two tiles.

const WAYS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
const TURN := 10
const LEAD := 2
const RING := 256

## Grid point -> bit mask of the ways the line leaves it, for the room just built.
static var links: Dictionary = {}
static var origin := Vector2i.ZERO
static var size := Vector2i.ONE
## Where a lone door's line ends. Only meaningful with `lone`.
static var stop := Vector2i.ZERO
static var lone := false
## Half width of a walkway planned along these lines. Zero plans the Clinic's thin line.
static var wide := 0.0
## Where the lines were meant to gather.
static var hub_at := Vector2i.ZERO

static var _cost := PackedInt32Array()
static var _mouth := PackedByteArray()

static func clear() -> void:
	links = {}
	lone = false

static func plan(outline: PackedVector2Array, doors: Array, middle: Vector2, fittings: Array, props: Array, rng: RandomNumberGenerator) -> void:
	clear()
	if doors.is_empty():
		return
	_measure(outline, fittings, props)
	var mouths: Array = []
	for door in doors:
		var at := Vector2i((door.position as Vector2).round())
		var way: int = WAYS.find(-door.dir)
		var lead: Array[Vector2i] = [at]
		for i in (LEAD + 3 if wide > 0.0 else LEAD):
			var next: Vector2i = lead[-1] + WAYS[way]
			if i >= LEAD and _cost[_at(lead[-1])] >= 0:
				break
			if _at(next) < 0 or not Geometry2D.is_point_in_polygon(Vector2(next), outline):
				break
			lead.append(next)
			_mouth[_at(next)] = 1
		if _at(lead[-1]) >= 0 and _cost[_at(lead[-1])] < 0:
			_cost[_at(lead[-1])] = 1
		mouths.append({"lead": lead, "way": way})
	lone = mouths.size() == 1
	var hub := _hub(mouths, middle, rng)
	hub_at = hub
	links[hub] = 0
	mouths.sort_custom(func(a, b): return (a.lead[-1] - hub).length_squared() > (b.lead[-1] - hub).length_squared())
	for m in mouths:
		var lead: Array[Vector2i] = m.lead
		var route := _route(lead[-1], m.way)
		for i in range(1, lead.size()):
			_join(lead[i - 1], lead[i])
		for i in range(1, route.size()):
			_join(route[i - 1], route[i])
	if lone:
		stop = hub
	else:
		# Trim the stub left when every line met before the hub.
		var tip := hub
		while WAYS.has(_only(tip)):
			var way: Vector2i = _only(tip)
			links.erase(tip)
			tip += way
			links[tip] = int(links[tip]) & ~(1 << WAYS.find(-way))

## Stops a lone line at the edge of the tile it ends on.
static func trim_end() -> void:
	var way := _only(stop)
	if way != Vector2i.ZERO:
		links.erase(stop)
		links[stop + way] = int(links[stop + way]) & ~(1 << WAYS.find(-way))

static func _only(p: Vector2i) -> Vector2i:
	var i := [1, 2, 4, 8].find(int(links.get(p, 0)))
	return WAYS[i] if i >= 0 else Vector2i.ZERO

static func _at(p: Vector2i) -> int:
	var q := p - origin
	if q.x < 0 or q.y < 0 or q.x >= size.x or q.y >= size.y:
		return -1
	return q.y * size.x + q.x

static func _measure(outline: PackedVector2Array, fittings: Array, props: Array) -> void:
	var bounds := Rect2(outline[0], Vector2.ZERO)
	for p in outline:
		bounds = bounds.expand(p)
	origin = Vector2i(bounds.position.floor())
	size = Vector2i(bounds.end.ceil()) - origin + Vector2i.ONE
	_cost = PackedInt32Array()
	_cost.resize(size.x * size.y)
	_mouth = PackedByteArray()
	_mouth.resize(_cost.size())
	for y in size.y:
		for x in size.x:
			var p := Vector2(origin + Vector2i(x, y))
			var i := y * size.x + x
			var wall := EnvShapes.wall_distance(outline, p)
			if wall < 0.9 or not Geometry2D.is_point_in_polygon(p, outline):
				_cost[i] = -1
				continue
			var c := 1
			if wide > 0.0:
				if wall < wide + 0.3:
					_cost[i] = -1
					continue
				if wall < wide + 1.8:
					c += 5 if wall < wide + 1.0 else 2
			elif wall < 2.5:
				c += 4 if wall < 1.9 else 2
			for f in fittings:
				var off: Vector2 = (p - f.at).rotated(f.turn).abs() - f.size * 0.5
				var gap: float = maxf(off.x, off.y)
				if gap < 0.7:
					c += 40
				elif gap < (2.4 if f.kind == "surgery" else 1.5):
					c += 2
			for prop in props:
				var gap := p.distance_to(Vector2(prop.at.x, prop.at.z))
				if gap < 1.0:
					c += 20
			_cost[i] = mini(c, 200)

## Where the lines gather. Lined up with a door when one is close, and sometimes shifted for variety.
static func _hub(mouths: Array, middle: Vector2, rng: RandomNumberGenerator) -> Vector2i:
	var want := Vector2i(middle.round())
	if lone and wide > 0.0:
		# A lone walkway runs straight in and ends near the middle.
		var at: Vector2i = mouths[0].lead[0]
		var way: Vector2i = WAYS[mouths[0].way]
		var reach: int = maxi(roundi(Vector2(want - at).dot(Vector2(way))), 5)
		for k in [0, -1, 1, -2, 2, -3, 3]:
			var p: Vector2i = at + way * (reach + k)
			if _at(p) >= 0 and _cost[_at(p)] == 1:
				return p
	elif lone:
		# End on the middle of a tile, where the cross is laid.
		var best := want
		var score := INF
		for i in _cost.size():
			var p := origin + Vector2i(i % size.x, i / size.x)
			if _cost[i] < 0 or posmod(p.x - origin.x, 2) != 1 or posmod(p.y - origin.y, 2) != 1:
				continue
			if (p - mouths[0].lead[-1]).length() < 3.0:
				continue
			var s: float = Vector2(p).distance_to(middle) + _cost[i] * 0.5
			if s < score:
				score = s
				best = p
		return best
	for m in mouths:
		var at: Vector2i = m.lead[0]
		if WAYS[m.way].x == 0 and absi(at.x - want.x) <= 3:
			want.x = at.x
		elif WAYS[m.way].y == 0 and absi(at.y - want.y) <= 3:
			want.y = at.y
	if rng.randf() < (0.25 if wide > 0.0 else 0.5):
		var shift: Vector2i = WAYS[rng.randi_range(0, 3)] * rng.randi_range(3, 5)
		var i := _at(want + shift)
		if i >= 0 and _cost[i] == 1 and mouths.all(func(m): return (m.lead[-1] - (want + shift)).length() > 4.0):
			want += shift
	var pick := want
	var low := INF
	for i in _cost.size():
		if _cost[i] < 0:
			continue
		var p := origin + Vector2i(i % size.x, i / size.x)
		var s: float = Vector2(p - want).length() + _cost[i] * 0.5 + (20.0 if _mouth[i] else 0.0)
		if s < low:
			low = s
			pick = p
	return pick

static func _join(a: Vector2i, b: Vector2i) -> void:
	var way := WAYS.find(b - a)
	links[a] = int(links.get(a, 0)) | (1 << way)
	links[b] = int(links.get(b, 0)) | (1 << (way ^ 1))

## Cheapest way from `from` to the line already laid, counting each turn.
static func _route(from: Vector2i, heading: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if links.has(from):
		return out
	var goal := PackedByteArray()
	goal.resize(_cost.size())
	for p in links:
		var i := _at(p)
		if i >= 0 and _cost[i] >= 0:
			goal[i] = 1
	var crowd := PackedByteArray()
	crowd.resize(_cost.size())
	if wide > 0.0:
		# Join head on. Running alongside would widen the walkway.
		var r := ceili(wide * 2.0)
		for p in links:
			for dx in range(-r, r + 1):
				for dy in range(-r, r + 1):
					var j := _at(p + Vector2i(dx, dy))
					if j >= 0 and not goal[j]:
						crowd[j] = 6
	var best := PackedInt32Array()
	best.resize(_cost.size() * 4)
	best.fill(1 << 30)
	var back := PackedInt32Array()
	back.resize(best.size())
	var ring: Array = []
	for i in RING:
		ring.append([])
	var start := _at(from) * 4 + heading
	best[start] = 0
	back[start] = -1
	ring[0].append(start)
	var waiting := 1
	var now := 0
	var found := -1
	var stride := [1, -1, size.x, -size.x]
	while waiting > 0 and found < 0:
		var bucket: Array = ring[now % RING]
		while not bucket.is_empty():
			var s: int = bucket.pop_back()
			waiting -= 1
			if best[s] != now:
				continue
			var cell := s >> 2
			if goal[cell]:
				found = s
				break
			var was := s & 3
			for way in 4:
				if way == (was ^ 1):
					continue
				var x := cell % size.x + WAYS[way].x
				var next: int = cell + stride[way]
				if x < 0 or x >= size.x or next < 0 or next >= _cost.size() or _cost[next] < 0:
					continue
				var c: int = now + _cost[next] + crowd[next] + (TURN if way != was else 0)
				if _mouth[next]:
					c += 30
				var n := next * 4 + way
				if c < best[n]:
					best[n] = c
					back[n] = s
					ring[c % RING].append(n)
					waiting += 1
		now += 1
	while found >= 0:
		var cell := found >> 2
		out.push_front(origin + Vector2i(cell % size.x, cell / size.x))
		found = back[found]
	return out

## One texel per grid point, one channel per way out of it.
static func mask() -> ImageTexture:
	var img := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	for p in links:
		var bits: int = links[p]
		var q: Vector2i = p - origin
		img.set_pixelv(q, Color(bits & 1, (bits >> 1) & 1, (bits >> 2) & 1, (bits >> 3) & 1))
	return ImageTexture.create_from_image(img)

## True when the line crosses or borders the square of half-size `half` round `c`.
static func touches(c: Vector2, half: Vector2) -> bool:
	var box := Rect2(c - half, half * 2.0).grow(0.2)
	for x in range(ceili(box.position.x), floori(box.end.x) + 1):
		for y in range(ceili(box.position.y), floori(box.end.y) + 1):
			if links.has(Vector2i(x, y)):
				return true
	return false
