extends RefCounted
## Lava tubes under the Forge floor. They run from wall to wall like Undercity channels and may cross
## or branch into one another. The vents over them are the only vents in the room and are safe to walk on.

const Lava := preload("res://scripts/render/env/env_lava.gd")
const DIRS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]
## Half widths of the casing over the tube and of the lava seen through its vents.
const CASING := 0.56
const FLOW := 0.34
const TURN_COST := 8.0
const LOOK := {"speed": 0.4, "scale": 1.5, "glow": 0.52, "crust": 0.58}
## How much of an opening each grate covers.
const COVER := 0.58
const STYLES := 8
## Set routes round the furniture and floor markings of the special rooms, as the corners each tube passes.
const ROUTES: Dictionary = {
	"shop": [[Vector2(-9, -2), Vector2(9, -2)]],
	"item": [[Vector2(-7, -9), Vector2(-7, 9)], [Vector2(7, -9), Vector2(7, 9)]],
	"challenge": [[Vector2(-7, -11), Vector2(-7, 11)], [Vector2(7, -11), Vector2(7, 11)]],
	"boss": [[Vector2(-13, -13), Vector2(-13, 9), Vector2(17, 9)], [Vector2(13, -13), Vector2(13, 13)]],
}

## Plans the tubes through `cells` (cell -> centre). Returns a list of {cells, into, out}.
## `into` and `out` are the ways the lava flows at either end. A zero end is capped or joins another tube.
static func plan(cells: Dictionary, outline: PackedVector2Array, doors: Array, spots: Dictionary, theme: String, rng: RandomNumberGenerator) -> Array:
	if ROUTES.has(theme):
		var routed := _routed(cells, ROUTES[theme])
		if not routed.is_empty():
			return routed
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
	var least := 5.5 if theme in EnvShapes.SPECIAL else 7.0
	var best: Array = []
	var best_score := -INF
	for i in mini(mouths.size(), 6):
		var start: Array = mouths[i]
		var tree := _search(start, cells, cost)
		for goal in mouths:
			var gap: float = (cells[start[0]] as Vector2).distance_to(cells[goal[0]])
			if gap < least or goal[1] == start[1]:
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
		var only := _capped(cells, cost, rng)
		return [] if only.is_empty() else [only]
	var tubes: Array = [{"cells": best, "into": best[1] - best[0], "out": best[-1] - best[-2]}]
	# The shop has one clear strip and the cache is too small for a second tube.
	var most := 1 if theme in ["shop", "cache"] else 2
	if theme == "fight" and cells.size() > 110 and rng.randf() < 0.4:
		most = 3
	for i in most - 1:
		var more := _another(tubes, cells, cost, mouths, theme, rng)
		if more.is_empty():
			break
		tubes.append(more)
	return tubes

## Lays tubes along set routes. Returns nothing when the floor does not hold them.
static func _routed(cells: Dictionary, routes: Array) -> Array:
	var at: Dictionary = {}
	for cell in cells:
		at[Vector2i((cells[cell] as Vector2).round())] = cell
	var tubes: Array = []
	for route: Array in routes:
		var run: Array = []
		for i in route.size() - 1:
			var a := Vector2i(route[i])
			var b := Vector2i(route[i + 1])
			var step := (b - a).sign() * 2
			var p := a if i == 0 else a + step
			while true:
				if not at.has(p):
					return []
				run.append(at[p])
				if p == b:
					break
				p += step
		tubes.append({"cells": run, "into": run[1] - run[0], "out": run[-1] - run[-2]})
	return tubes

## Axis of every straight cell inside a tube: 0 along x, 1 along y. Bends, ends and joints hold -1.
static func _axes(tubes: Array) -> Dictionary:
	var axes: Dictionary = {}
	for tube in tubes:
		var run: Array = tube.cells
		for i in run.size():
			var cell: Vector2i = run[i]
			var axis := -1
			if i > 0 and i < run.size() - 1 and not axes.has(cell) and run[i] - run[i - 1] == run[i + 1] - run[i]:
				axis = 0 if (run[i] - run[i - 1]).x != 0 else 1
			axes[cell] = axis
	return axes

## One more tube, which usually crosses an earlier one or runs into it.
static func _another(tubes: Array, cells: Dictionary, cost: Dictionary, mouths: Array, theme: String, rng: RandomNumberGenerator) -> Dictionary:
	var axes := _axes(tubes)
	var dear: Dictionary = cost.duplicate()
	for cell in cells:
		if axes.has(cell):
			dear[cell] = 2.0
			continue
		for d in DIRS:
			if axes.has(cell + d):
				dear[cell] += 3.0
			elif axes.has(cell + d * 2):
				dear[cell] += 1.0
	var free: Array = []
	for mouth in mouths:
		var cell: Vector2i = mouth[0]
		var d: Vector2i = DIRS[mouth[1]]
		if not axes.has(cell) and not axes.has(cell + d) and not DIRS.any(func(o: Vector2i) -> bool: return axes.has(cell + o)):
			free.append(mouth)
	free = EnvFloor._shuffled(free, rng)
	var join: bool = rng.randf() < 0.8
	var best: Dictionary = {}
	var best_score := -INF
	for i in mini(free.size(), 5):
		var start: Array = free[i]
		var tree := _search(start, cells, dear, axes)
		var goals: Array = []
		for goal in free:
			if goal[1] != start[1]:
				goals.append([Vector3i(goal[0].x, goal[0].y, (goal[1] + 2) % 4), false])
		for cell in axes:
			if axes[cell] < 0:
				continue
			for k in 4:
				if k % 2 != axes[cell]:
					goals.append([Vector3i(cell.x, cell.y, k), true])
		for goal in goals:
			var end: Vector3i = goal[0]
			if not tree.has(end):
				continue
			var branch: bool = goal[1]
			var gap: float = (cells[start[0]] as Vector2).distance_to(cells[Vector2i(end.x, end.y)])
			if gap < (5.5 if branch or theme in EnvShapes.SPECIAL else 7.0):
				continue
			var run := _trace(tree, end)
			var crossed := 0
			var extra := 0.0
			for j in range(1, run.size() - 1):
				if axes.has(run[j]):
					crossed += 1
				else:
					extra += cost[run[j]] - 1.0
			if crossed > 2 or run.size() > maxi(12, cells.size() / 7) or extra > (24.0 if theme in EnvShapes.SPECIAL else 30.0):
				continue
			var turns := _turns(run)
			var score: float = minf(gap, 12.0) * 0.5 - maxi(run.size() - 10, 0) * 0.6 - extra * 1.5 - maxi(turns - 2, 0) * 8.0 + rng.randf() * 3.0
			score -= _stubs(run) * 7.0
			var meets := branch or crossed > 0
			if meets == join:
				score += 6.0
			if crossed == 1:
				score += 4.0
			elif crossed == 2:
				score -= 3.0
			if score > best_score:
				best_score = score
				best = {"cells": run, "into": run[1] - run[0], "out": Vector2i.ZERO if branch else run[-1] - run[-2]}
	return best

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
## Cells of earlier tubes in `axes` can only be crossed square on.
static func _search(start: Array, cells: Dictionary, cost: Dictionary, axes: Dictionary = {}) -> Dictionary:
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
			var over: bool = axes.has(cell)
			for turn in [0, 1, 3]:
				if turn != 0 and (here == first or over):
					continue
				var k: int = (here.z + turn) % 4
				var next: Vector2i = cell + DIRS[k]
				if not cells.has(next):
					continue
				if axes.has(next) and (over or axes[next] < 0 or axes[next] == k % 2):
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

## Draws the casing, the lava and the grates over every tube.
static func draw(root: Node3D, tubes: Array, cells: Dictionary, seed_value: int) -> void:
	var st := EnvPanels._start()
	var lava := Lava.new(seed_value + 77)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value + 78
	var y := EnvPanels.DETAIL_Y - EnvPanels.FLOOR_DROP
	var top := y + 0.006
	# Each cell gathers the arms of every tube through it: way out -> [reach, whether lava leaves that way].
	var nodes: Dictionary = {}
	for t in tubes.size():
		var run: Array = tubes[t].cells
		var n := run.size()
		var along := t * 37.0
		# Every tube leans on two styles of its own.
		var lean: Array = [rng.randi_range(0, STYLES - 1), rng.randi_range(0, STYLES - 1)]
		for i in n:
			var c: Vector2 = cells[run[i]]
			var a: Vector2i = run[i] - run[i - 1] if i > 0 else tubes[t].into
			var b: Vector2i = run[i + 1] - run[i] if i < n - 1 else tubes[t].out
			var reach_a: float = c.distance_to(cells[run[i - 1]]) * 0.5 if i > 0 else 1.0
			var reach_b: float = c.distance_to(cells[run[i + 1]]) * 0.5 if i < n - 1 else 1.0
			if not nodes.has(run[i]):
				nodes[run[i]] = {"at": c, "arms": {}, "flow": Vector2(b if b != Vector2i.ZERO else a), "along": along, "lean": lean}
			if a != Vector2i.ZERO:
				nodes[run[i]].arms[-a] = [reach_a, false]
			if b != Vector2i.ZERO:
				nodes[run[i]].arms[b] = [reach_b, true]
			along += reach_a + reach_b
	var last := -1
	for cell in nodes:
		var node: Dictionary = nodes[cell]
		var c: Vector2 = node.at
		var arms: Dictionary = node.arms
		var flow: Vector2 = node.flow
		var along: float = node.along
		# Casing, drawn in layers so neighbouring cells and crossing tubes join without seams.
		for layer in [[0.0, 0.0, EnvPanels.INK], [-0.02, 0.002, 4], [-0.07, 0.004, 0]]:
			var w: float = CASING + layer[0]
			EnvPanels._flat(st, c, Vector2(w, w), y + layer[1], layer[2])
			for arm in arms:
				_strip(st, c, Vector2(arm), 0.0, arms[arm][0], w, y + layer[1], layer[2])
		# Collars where one length of tube meets the next.
		for arm in arms:
			var way := Vector2(arm)
			var reach: float = arms[arm][0]
			_strip(st, c, way, reach - 0.07, reach, CASING - 0.02, top, 3)
			if not arms[arm][1]:
				for s in [-1.0, 1.0]:
					EnvPanels._flat(st, c + way * (reach - 0.035) + way.orthogonal() * s * 0.44, Vector2(0.022, 0.022), top + 0.002, 2)
		var straight: bool = arms.size() <= 2 and arms.keys().all(func(arm: Vector2i) -> bool: return absf(Vector2(arm).dot(flow)) > 0.5)
		if straight:
			var style: int = node.lean[rng.randi_range(0, 1)] if rng.randf() < 0.45 else rng.randi_range(0, STYLES - 1)
			if style == last:
				style = (style + rng.randi_range(1, STYLES - 1)) % STYLES
			last = style
			_vent(st, lava, style, c, flow, along, top, rng)
			if rng.randf() < 0.6:
				var p := c + flow * rng.randf_range(-0.5, 0.5) + flow.orthogonal() * rng.randf_range(-0.2, 0.2)
				lava.ember(Vector3(p.x, top + 0.01, p.y), rng.randf_range(0.5, 1.0), 0.022)
		else:
			_joint(st, lava, c, flow, along, top, arms.size() > 2, rng.randi_range(0, 2))
			var arm_style := rng.randi_range(0, 2)
			for arm in arms:
				var way := Vector2(arm) if arms[arm][1] else -Vector2(arm)
				var from := 0.56 if arms[arm][1] else -0.82
				var to := from + 0.26
				match arm_style:
					0:
						_grate(st, lava, c, way, from, to, FLOW - 0.06, along, top, "cross", 2)
					1:
						_grate(st, lava, c, way, from, to, FLOW - 0.06, along, top, "long", 4)
					2:
						for s in [-1.0, 1.0]:
							_grate(st, lava, c + way.orthogonal() * s * 0.17, way, from, to, 0.11, along, top, "cross", 2)
			lava.ember(Vector3(c.x, top + 0.01, c.y), 0.9, 0.022)
	var drawn := EnvPanels.single(st.commit(), Transform3D())
	drawn.material_override = EnvPanels.floor_material()
	drawn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(drawn)
	root.add_child(lava.finish("tube", LOOK))

## One length of straight tube.
static func _vent(st: SurfaceTool, lava: Lava, style: int, c: Vector2, flow: Vector2, along: float, y: float, rng: RandomNumberGenerator) -> void:
	var side := flow.orthogonal()
	match style:
		0:
			_grate(st, lava, c, flow, -0.74, 0.74, FLOW, along, y, "cross", 10, 1)
		1:
			# Bars along the flow, tied across.
			_grate(st, lava, c, flow, -0.74, 0.74, FLOW, along, y, "long", 5, 2)
		2:
			# Two shorter grates with a bolted plate between.
			for s in [-1.0, 1.0]:
				_grate(st, lava, c, flow, s * 0.46 - 0.28, s * 0.46 + 0.28, FLOW, along, y, "cross", 4)
				EnvPanels._flat(st, c + side * s * 0.25, Vector2(0.03, 0.03), y, 2)
		3:
			_grate(st, lava, c, flow, -0.74, 0.74, FLOW, along, y, "mesh", 9, 4)
		4:
			# Twin channels side by side.
			for s in [-1.0, 1.0]:
				_grate(st, lava, c + side * s * 0.2, flow, -0.72, 0.72, 0.13, along + s * 5.0, y, "cross", 11)
		5:
			_grate(st, lava, c, flow, -0.74, 0.74, FLOW, along, y, "slant", 8)
		6:
			# A round grate between two short ones.
			_round(st, lava, c, flow, 0.3, along, y, 0)
			for s in [-1.0, 1.0]:
				_grate(st, lava, c, flow, s * 0.63 - 0.14, s * 0.63 + 0.14, FLOW - 0.04, along, y, "cross", 2)
		7:
			# Three bays, or a service plate beside one grate.
			if rng.randf() < 0.5:
				for i in 3:
					var m := (i - 1) * 0.54
					_grate(st, lava, c, flow, m - 0.19, m + 0.19, FLOW, along, y, "long" if i == 1 else "cross", 4 if i == 1 else 3)
			else:
				_grate(st, lava, c, flow, -0.74, 0.2, FLOW, along, y, "slant", 5)
				_strip(st, c, flow, 0.34, 0.78, FLOW + 0.04, y, EnvPanels.INK)
				_strip(st, c, flow, 0.36, 0.76, FLOW + 0.02, y + 0.002, 3)
				_strip(st, c, flow, 0.6, 0.66, 0.12, y + 0.004, EnvPanels.INK)
				for s in [-1.0, 1.0]:
					for t in [0.42, 0.7]:
						EnvPanels._flat(st, c + flow * t + side * s * 0.28, Vector2(0.025, 0.025), y + 0.004, 2)

## The grate where a tube bends or meets another.
static func _joint(st: SurfaceTool, lava: Lava, c: Vector2, flow: Vector2, along: float, y: float, meets: bool, style: int) -> void:
	if meets:
		_round(st, lava, c, flow, 0.38, along, y, style % 2 + 1)
		return
	match style:
		0:
			_grate(st, lava, c, flow, -FLOW, FLOW, FLOW, along, y, "cross", 5, 1)
		1:
			_grate(st, lava, c, flow, -FLOW, FLOW, FLOW, along, y, "mesh", 4, 4)
		2:
			_round(st, lava, c, flow, 0.36, along, y, 1)

static func _rect(c: Vector2, flow: Vector2, from: float, to: float, w: float) -> Array:
	var mid := c + flow * (from + to) * 0.5
	var half := (flow * (to - from) * 0.5 + flow.orthogonal() * w).abs()
	return [mid, half]

static func _strip(st: SurfaceTool, c: Vector2, flow: Vector2, from: float, to: float, w: float, y: float, paint: int) -> void:
	var r := _rect(c, flow, from, to, w)
	EnvPanels._flat(st, r[0], r[1], y, paint)

## An opening onto the lava from `from` to `to` along the flow, under a grate.
## `kind` is "cross", "long", "mesh" or "slant". `count` bars fill it and `ties` hold them.
static func _grate(st: SurfaceTool, lava: Lava, c: Vector2, flow: Vector2, from: float, to: float, w: float, along: float, y: float, kind: String, count: int, ties: int = 0) -> void:
	_strip(st, c, flow, from - 0.05, to + 0.05, w + 0.05, y, EnvPanels.INK)
	_strip(st, c, flow, from - 0.035, to + 0.035, w + 0.035, y + 0.002, 3)
	var side := flow.orthogonal()
	var rows: Array[float] = [-1.0, -0.5, 0.0, 0.5, 1.0]
	var heats: Array[float] = [0.3, 0.8, 1.0, 0.8, 0.3]
	for r in 4:
		for k in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
			var t: float = to if k.x == 1 else from
			var s: float = rows[r + k.y] * w
			var p := c + flow * t + side * s
			lava.corner(Vector3(p.x, y + 0.004, p.y), Vector2(along + t, s), heats[r + k.y])
	var bar := y + 0.006
	var length := to - from
	match kind:
		"cross", "mesh":
			var cover := COVER if kind == "cross" else 0.4
			var pitch := length / count
			for i in count:
				var t := from + (i + 0.5) * pitch
				_strip(st, c, flow, t - pitch * cover * 0.5, t + pitch * cover * 0.5, w, bar, 1)
				_strip(st, c, flow, t - pitch * cover * 0.45, t - pitch * cover * 0.15, w, bar + 0.002, 2)
			if kind == "mesh":
				var gap := w * 2.0 / ties
				for i in ties:
					_strip(st, c + side * (-w + (i + 0.5) * gap), flow, from, to, gap * 0.17, bar + 0.004, 3)
			else:
				for i in ties:
					_strip(st, c + side * (-w + (i + 1) * w * 2.0 / (ties + 1)), flow, from, to, 0.03, bar + 0.004, 3)
		"long":
			var gap := w * 2.0 / count
			for i in count:
				var m := c + side * (-w + (i + 0.5) * gap)
				_strip(st, m, flow, from, to, gap * COVER * 0.5, bar, 1)
				_strip(st, m - side * gap * 0.15, flow, from, to, gap * 0.08, bar + 0.002, 2)
			for i in ties:
				var t := from + (i + 1) * length / (ties + 1)
				_strip(st, c, flow, t - 0.03, t + 0.03, w, bar + 0.004, 3)
		"slant":
			var pitch := length / count
			var lean := minf(w * 0.7, length * 0.3)
			var box := PackedVector2Array([Vector2(from, -w), Vector2(to, -w), Vector2(to, w), Vector2(from, w)])
			var t := from - lean
			while t < to + lean:
				for layer in [[-0.5, 0.5, 0.0, 1], [-0.45, -0.15, 0.002, 2]]:
					var l: float = t + pitch * COVER * layer[0]
					var r: float = t + pitch * COVER * layer[1]
					var shape := PackedVector2Array([Vector2(l - lean, -w), Vector2(r - lean, -w), Vector2(r + lean, w), Vector2(l + lean, w)])
					for piece in Geometry2D.intersect_polygons(shape, box):
						_poly(st, c, flow, piece, bar + layer[2], layer[3])
				t += pitch

## Fills a flat shape given as (along, across) points.
static func _poly(st: SurfaceTool, c: Vector2, flow: Vector2, shape: PackedVector2Array, y: float, paint: int) -> void:
	var side := flow.orthogonal()
	var pts := PackedVector2Array()
	for p in shape:
		pts.append(c + flow * p.x + side * p.y)
	var area := 0.0
	for i in pts.size():
		area += pts[i].cross(pts[(i + 1) % pts.size()])
	if area < 0.0:
		pts.reverse()
	for i in range(1, pts.size() - 1):
		for p in [pts[0], pts[i], pts[i + 1]]:
			EnvPanels._vertex(st, Vector3(p.x, y, p.y), Vector3.UP, paint)

static func _disc(st: SurfaceTool, c: Vector2, r: float, y: float, paint: int, n: int = 20) -> void:
	for i in n:
		for p in [c, c + Vector2.from_angle(TAU * i / n) * r, c + Vector2.from_angle(TAU * (i + 1) / n) * r]:
			EnvPanels._vertex(st, Vector3(p.x, y, p.y), Vector3.UP, paint)

static func _hoop(st: SurfaceTool, c: Vector2, r0: float, r1: float, y: float, paint: int, n: int = 20) -> void:
	for i in n:
		var a := Vector2.from_angle(TAU * i / n)
		var b := Vector2.from_angle(TAU * (i + 1) / n)
		EnvPanels._face(st, PackedVector2Array([c + a * r0, c + a * r1, c + b * r1, c + b * r0]), y, paint)

## A round grate: 0 barred, 1 spoked, 2 ringed.
static func _round(st: SurfaceTool, lava: Lava, c: Vector2, flow: Vector2, r: float, along: float, y: float, style: int) -> void:
	_disc(st, c, r + 0.06, y, EnvPanels.INK)
	_disc(st, c, r + 0.045, y + 0.002, 3)
	var side := flow.orthogonal()
	var at := Vector3(c.x, y + 0.004, c.y)
	for i in 20:
		lava.corner(at, Vector2(along, 0), 1.0)
		for j in [i, i + 1]:
			var p := Vector2.from_angle(TAU * j / 20) * r
			lava.corner(at + Vector3(p.x, 0, p.y), Vector2(along + p.dot(flow), p.dot(side)), 0.4)
	var bar := y + 0.006
	for i in 8:
		EnvPanels._bar(st, c + Vector2.from_angle(TAU * (i + 0.5) / 8) * (r + 0.024), 0.012, 0.012, 0.0, bar, 2)
	match style:
		0:
			var pitch := r * 2.0 / 5.0
			for i in 5:
				var t := -r + (i + 0.5) * pitch
				var half := sqrt(maxf(r * r - t * t, 0.0)) + 0.01
				_strip(st, c, flow, t - pitch * COVER * 0.5, t + pitch * COVER * 0.5, half, bar, 1)
				_strip(st, c, flow, t - pitch * 0.25, t - pitch * 0.08, half, bar + 0.002, 2)
			_strip(st, c, flow, -r, r, 0.03, bar + 0.004, 3)
		1:
			_hoop(st, c, r * 0.55, r * 0.7, bar, 1)
			for i in 8:
				var a := TAU * i / 8
				var way := Vector2.from_angle(a)
				var across := way.orthogonal()
				_poly(st, c, Vector2.RIGHT, PackedVector2Array([way * r * 0.2 - across * r * 0.07, way * r * 1.02 - across * r * 0.2, way * r * 1.02 + across * r * 0.2, way * r * 0.2 + across * r * 0.07]), bar + 0.002, 1)
			_disc(st, c, r * 0.3, bar + 0.004, 3, 12)
			_disc(st, c, r * 0.12, bar + 0.006, 2, 8)
		2:
			_hoop(st, c, r * 0.4, r * 0.56, bar, 1)
			_hoop(st, c, r * 0.74, r * 0.9, bar, 1)
			_hoop(st, c, r * 0.9, r * 1.02, bar, 1)
			for i in 2:
				EnvPanels._bar(st, c, r, r * 0.09, PI * 0.25 + i * PI * 0.5, bar + 0.002, 3)
			_disc(st, c, r * 0.24, bar + 0.004, 3, 12)
