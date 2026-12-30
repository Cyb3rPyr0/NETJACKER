extends RefCounted
## A lava tube under the Forge floor. It runs from wall to wall like an Undercity channel,
## and the vents over it are the only vents in the room.

const Lava := preload("res://scripts/render/env/env_lava.gd")
const DIRS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]
## Half widths of the casing over the tube and of the lava seen through its vents.
const CASING := 0.56
const FLOW := 0.38
const TURN_COST := 8.0
const LOOK := {"speed": 0.4, "scale": 1.5, "glow": 0.55, "crust": 0.6}

## Plans a tube through `cells` (cell -> centre). Returns {cells, into, out}, or nothing when none fits.
## `into` and `out` are the ways the lava flows at either end. A zero end is capped.
static func plan(cells: Dictionary, outline: PackedVector2Array, doors: Array, spots: Dictionary, theme: String, rng: RandomNumberGenerator) -> Dictionary:
	var cost: Dictionary = {}
	for cell in cells:
		var at: Vector2 = cells[cell]
		var c := 1.0
		for d in DIRS:
			if not cells.has(cell + d):
				c += 2.5
		if doors.any(func(door: Dictionary) -> bool: return at.distance_to(door.position) < 3.0):
			c += 8.0
		if at.distance_to(spots.middle) < 2.5:
			c += 4.0
		if at.distance_to(spots.stash) < 1.8:
			c += 4.0
		c += _busy(at, theme)
		cost[cell] = c
	var mouths: Array = []
	var loose: Array = []
	for cell in cells:
		for k in 4:
			var d: Vector2i = DIRS[k]
			if cells.has(cell - d) or not cells.has(cell + d):
				continue
			var at: Vector2 = cells[cell]
			if Geometry2D.is_point_in_polygon(at - Vector2(d) * 1.3, outline):
				continue
			if doors.any(func(door: Dictionary) -> bool: return at.distance_to(door.position) < 3.2):
				continue
			loose.append([cell, k])
			if _busy(at, theme) > 0.0:
				continue
			mouths.append([cell, k])
	if mouths.size() < 6:
		mouths = loose
	mouths = EnvFloor._shuffled(mouths, rng)
	var bend: bool = rng.randf() < EnvFloor.BEND_CHANCE
	var best: Array = []
	var best_score := -INF
	for i in mini(mouths.size(), 6):
		var start: Array = mouths[i]
		var tree := _search(start, cells, cost)
		for goal in mouths:
			var gap: float = (cells[start[0]] as Vector2).distance_to(cells[goal[0]])
			if gap < (5.5 if theme in EnvShapes.SPECIAL else 7.0) or goal[1] == start[1]:
				continue
			var end := Vector3i(goal[0].x, goal[0].y, (goal[1] + 2) % 4)
			if not tree.has(end):
				continue
			var run := _trace(tree, end)
			if run.size() < 4:
				continue
			var turns := _turns(run)
			var extra: float = tree[end][0] - run.size() - turns * TURN_COST
			var score: float = minf(gap, 18.0) * 0.5 - extra * 1.5 - maxi(turns - 2, 0) * 8.0 + rng.randf() * 3.0
			score -= _stubs(run) * 7.0
			if bend == (turns > 0):
				score += 6.0
			if score > best_score:
				best_score = score
				best = run
	if best.is_empty():
		return _capped(cells, cost, rng)
	return {"cells": best, "into": best[1] - best[0], "out": best[-1] - best[-2]}

## Extra cost for crossing floor that special rooms keep for their furniture.
static func _busy(at: Vector2, theme: String) -> float:
	match theme:
		"shop":
			# The strip between the counter and the wares is the one clear crossing.
			if absf(at.y + 2.0) < 0.5:
				return 0.0
			return 12.0
		"item":
			if absf(at.x) < 3.6 and absf(at.y) < 1.5:
				return 14.0
			if at.distance_to(Vector2(signf(at.x), signf(at.y)) * EnvInterior.PYLON) < 1.5:
				return 10.0
		"boss":
			if at.distance_to(Vector2(signf(at.x), signf(at.y)) * EnvInterior.PILLAR) < 2.2:
				return 12.0
			if (absf(at.x) < 5.0 and absf(at.y) > 10.0) or (absf(at.y) < 5.0 and absf(at.x) > 14.0):
				return 12.0
	return 0.0

## Cheapest way to every cell and heading, with few turns. Returns {state: [cost, previous state]}.
static func _search(start: Array, cells: Dictionary, cost: Dictionary) -> Dictionary:
	var first := Vector3i(start[0].x, start[0].y, start[1])
	var tree: Dictionary = {first: [0.0, first]}
	var done: Dictionary = {}
	# States wait in buckets by cost, which keeps the search cheap.
	var buckets: Dictionary = {0: [first]}
	var left := 1
	var b := 0
	while left > 0:
		var queue: Array = buckets.get(b, [])
		buckets.erase(b)
		b += 1
		left -= queue.size()
		for here: Vector3i in queue:
			if done.has(here):
				continue
			done[here] = true
			var cell := Vector2i(here.x, here.y)
			for turn in [0, 1, 3]:
				if turn != 0 and here == first:
					continue
				var k: int = (here.z + turn) % 4
				var next: Vector2i = cell + DIRS[k]
				if not cells.has(next):
					continue
				var state := Vector3i(next.x, next.y, k)
				var c: float = tree[here][0] + cost[next] + (TURN_COST if turn != 0 else 0.0)
				if not tree.has(state) or c < tree[state][0]:
					tree[state] = [c, here]
					var slot := maxi(int(c * 2.0), b)
					if not buckets.has(slot):
						buckets[slot] = []
					buckets[slot].append(state)
					left += 1
	return tree

static func _trace(tree: Dictionary, end: Vector3i) -> Array:
	var run: Array = [Vector2i(end.x, end.y)]
	var here := end
	while tree[here][1] != here:
		here = tree[here][1]
		run.push_front(Vector2i(here.x, here.y))
	return run

## Stretches between turns that are too short to look deliberate.
static func _stubs(run: Array) -> int:
	var n := 0
	var leg := 1
	for i in range(2, run.size()):
		if run[i] - run[i - 1] != run[i - 1] - run[i - 2]:
			if leg < 3:
				n += 1
			leg = 0
		leg += 1
	return n + (1 if leg < 3 else 0)

static func _turns(run: Array) -> int:
	var n := 0
	for i in range(2, run.size()):
		if run[i] - run[i - 1] != run[i - 1] - run[i - 2]:
			n += 1
	return n

## For rooms too cramped to cross: the longest cheap straight run, capped at both ends.
static func _capped(cells: Dictionary, cost: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var best: Array = []
	var best_score := -INF
	for cell in EnvFloor._shuffled(cells.keys(), rng):
		for d in [Vector2i(1, 0), Vector2i(0, 1)]:
			if cells.has(cell - d):
				continue
			var run: Array = []
			var walk: Vector2i = cell
			var score := 0.0
			while cells.has(walk):
				run.append(walk)
				score += 2.0 - cost[walk]
				walk += d
			if run.size() >= 2 and score > best_score:
				best_score = score
				best = run
	if best.is_empty():
		return {}
	return {"cells": best, "into": Vector2i.ZERO, "out": Vector2i.ZERO}

## Draws the casing, the lava and the grates over it. `centres` are the middles of the tube's cells.
static func draw(root: Node3D, centres: Array[Vector2], into: Vector2i, out: Vector2i, seed_value: int) -> void:
	var st := EnvPanels._start()
	var lava := Lava.new(seed_value + 77)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value + 78
	var y := EnvPanels.DETAIL_Y - EnvPanels.FLOOR_DROP
	var along := 0.0
	var n := centres.size()
	for i in n:
		var c: Vector2 = centres[i]
		var a := Vector2(centres[i] - centres[i - 1]).normalized() if i > 0 else Vector2(into)
		var b := Vector2(centres[i + 1] - centres[i]).normalized() if i < n - 1 else Vector2(out)
		var reach_a: float = c.distance_to(centres[i - 1]) * 0.5 if i > 0 else 1.0
		var reach_b: float = c.distance_to(centres[i + 1]) * 0.5 if i < n - 1 else 1.0
		var back: float = reach_a if a != Vector2.ZERO else 0.0
		var ahead: float = reach_b if b != Vector2.ZERO else 0.0
		var flow: Vector2 = b if b != Vector2.ZERO else a
		var way_in: Vector2 = a if a != Vector2.ZERO else b
		var straight: bool = way_in.is_equal_approx(flow)
		# Casing, drawn in layers so neighbouring cells join without seams.
		for layer in [[0.0, 0.0, EnvPanels.INK], [-0.02, 0.002, 4], [-0.07, 0.004, 0]]:
			var w: float = CASING + layer[0]
			var from: float = back if back > 0.0 else w
			var to: float = ahead if ahead > 0.0 else w
			if straight:
				_strip(st, c, flow, -from, to, w, y + layer[1], layer[2])
			else:
				_strip(st, c, way_in, -from, w, w, y + layer[1], layer[2])
				_strip(st, c, flow, -w, to, w, y + layer[1], layer[2])
		var top := y + 0.006
		if straight:
			var lo: float = -0.74
			var hi: float = 0.74
			var style := rng.randi_range(0, 3)
			if style == 3:
				# Two shorter grates with a bolted plate between.
				for s in [-1.0, 1.0]:
					_grate(st, lava, c, flow, s * 0.45 - 0.3, s * 0.45 + 0.3, FLOW, along, top, 3)
				for s in [-1.0, 1.0]:
					EnvPanels._flat(st, c + flow.orthogonal() * s * 0.25, Vector2(0.03, 0.03), top, 2)
			else:
				_grate(st, lava, c, flow, lo, hi, FLOW if style != 2 else FLOW - 0.08, along, top, 8 if style != 1 else 6)
			# Collars where one length of tube meets the next.
			if ahead > 0.0:
				_strip(st, c, flow, ahead - 0.07, ahead, CASING - 0.02, top, 3)
			if back > 0.0:
				_strip(st, c, flow, -back, -back + 0.07, CASING - 0.02, top, 3)
				for s in [-1.0, 1.0]:
					EnvPanels._flat(st, c - flow * (back - 0.035) + flow.orthogonal() * s * 0.44, Vector2(0.022, 0.022), top + 0.002, 2)
			var p := c + flow * rng.randf_range(-0.5, 0.5) + flow.orthogonal() * rng.randf_range(-0.2, 0.2)
			lava.ember(Vector3(p.x, top + 0.01, p.y), rng.randf_range(0.5, 1.0), 0.022)
		else:
			# Elbow: a square grille at the bend and a short one on each arm.
			_grate(st, lava, c, flow, -FLOW, FLOW, FLOW, along, top, 4)
			_grate(st, lava, c, way_in, -0.8, -0.52, FLOW - 0.06, along, top, 2)
			_grate(st, lava, c, flow, 0.52, 0.8, FLOW - 0.06, along, top, 2)
			_strip(st, c, flow, ahead - 0.07, ahead, CASING - 0.02, top, 3)
			_strip(st, c, way_in, -back, -back + 0.07, CASING - 0.02, top, 3)
			lava.ember(Vector3(c.x, top + 0.01, c.y), 0.9, 0.022)
		along += reach_a + reach_b
	var drawn := EnvPanels.single(st.commit(), Transform3D())
	drawn.material_override = EnvPanels.floor_material()
	drawn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(drawn)
	root.add_child(lava.finish("tube", LOOK))

static func _rect(c: Vector2, flow: Vector2, from: float, to: float, w: float) -> Array:
	var mid := c + flow * (from + to) * 0.5
	var half := (flow * (to - from) * 0.5 + flow.orthogonal() * w).abs()
	return [mid, half]

static func _strip(st: SurfaceTool, c: Vector2, flow: Vector2, from: float, to: float, w: float, y: float, paint: int) -> void:
	var r := _rect(c, flow, from, to, w)
	EnvPanels._flat(st, r[0], r[1], y, paint)

## An opening onto the lava from `from` to `to` along the flow, crossed by `slats` bars.
static func _grate(st: SurfaceTool, lava: Lava, c: Vector2, flow: Vector2, from: float, to: float, w: float, along: float, y: float, slats: int) -> void:
	_strip(st, c, flow, from - 0.05, to + 0.05, w + 0.05, y, EnvPanels.INK)
	_strip(st, c, flow, from - 0.035, to + 0.035, w + 0.035, y + 0.002, 3)
	var side := flow.orthogonal()
	var rows: Array[float] = [-1.0, -0.5, 0.0, 0.5, 1.0]
	var heats: Array[float] = [0.25, 0.8, 1.0, 0.8, 0.25]
	for r in 4:
		for k in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
			var t: float = to if k.x == 1 else from
			var s: float = rows[r + k.y] * w
			var p := c + flow * t + side * s
			lava.corner(Vector3(p.x, y + 0.004, p.y), Vector2(along + t, s), heats[r + k.y])
	var pitch := (to - from) / slats
	for i in slats:
		var t := from + (i + 0.5) * pitch
		_strip(st, c, flow, t - pitch * 0.22, t + pitch * 0.22, w, y + 0.006, 1)
		_strip(st, c, flow, t - pitch * 0.2, t - pitch * 0.06, w, y + 0.008, 2)
	_strip(st, c, flow, from, to, 0.02, y + 0.01, 3)
