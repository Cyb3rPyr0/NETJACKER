class_name EnvFloor
extends RefCounted
## Lays grey floor tiles inside a room outline. Every tile covers whole 2 m cells, so edges always meet.
## The walkway between the doors stays quiet. Same seed lays the same floor.

const Tube := preload("res://scripts/render/env/env_tube.gd")
const PATH_HALF_WIDTH := 1.5
const PATH_TILE := "a"
const LAMP_TILE := "b"
## Tiles that have a long lamp, and where on the tile it is.
const LAMPS: Dictionary = {"lamp": Vector3(0.0, 0.0, 0.56), "b": Vector3(0.0, 0.0, 0.74), "4x4-a": Vector3(0.0, 0.0, 1.72), "2x4-b": Vector3(0.74, 0.0, 0.0)}
## Cells covered by each larger tile, before turning.
const LARGE: Dictionary = {
	"4x4-a": Vector2i(2, 2),
	"4x4-b": Vector2i(2, 2),
	"2x4-a": Vector2i(1, 2),
	"2x4-b": Vector2i(1, 2),
}
## Tiles used in each kind of room outside the Forge.
const THEMES: Dictionary = {
	"fight": {"small": ["a", "a", "b", "c", "e", "f", "g", "h", "i", "j"], "large": ["4x4-a", "4x4-b", "2x4-a", "2x4-b"]},
	"lounge": {"small": ["a", "a", "b", "c", "e", "f", "g", "h", "i", "j"], "large": ["4x4-a", "4x4-b", "2x4-a", "2x4-b"]},
	"shop": {"small": ["a", "c", "j"], "large": ["4x4-a", "2x4-b"]},
	"item": {"small": ["j"], "large": []},
	"boss": {"small": ["a", "b", "g"], "large": ["4x4-a", "4x4-b", "2x4-a"]},
	"challenge": {"small": ["a", "b", "e"], "large": []},
	"cache": {"small": ["c", "j"], "large": []},
	"malware": {"small": ["j"], "large": []},
	"undercity": {"small": ["a", "b", "c", "e"], "large": ["4x4-a", "2x4-b"]},
	"clinic": {"small": ["a", "b", "c"], "large": ["4x4-b"]},
	"vault": {"small": ["a", "b", "e"], "large": ["4x4-a", "4x4-b"]},
}
## Every Forge floor is laid from these detailed tiles. Repeats make a tile more common.
## Vents only run along the lava tubes.
const FORGE_TILES: Array[String] = [
	"plain-hatch", "plain-hatch", "plain-tread", "plain-tread", "plain-seam", "plain-seam", "plain-patch", "plain-patch",
	"plain-mark", "plain-handle", "plain-handle", "split-handle", "split-handle", "quad-bolts", "quad-bolts", "quad-hatch", "quad-hatch",
]
## Quieter tiles for the walkway between doors.
const FORGE_PATH: Array[String] = ["plain-tread", "plain-tread", "plain-seam", "plain-handle", "quad-bolts", "quad-bolts", "split-handle", "plain-hatch"]
const FORGE_LAMP := "lamp"
## One of each large tile for about this many cells.
const CELLS_PER_LARGE := 26.0

## Only characters that walk collide with this layer. Shots and flyers cross it.
const HOLE_LAYER := 8
const HOLE_HEIGHT := 1.2
## One floor lamp for about this many cells, at least this far apart.
const CELLS_PER_LAMP := 26.0
## Share of Undercity rooms that try a bending channel first.
const BEND_CHANCE := 0.75
const LAMP_GAP := 6.0
## Centres of sewage cells in the room just built.
static var wet_cells: Array[Vector2] = []
## Where each channel meets a wall, as {at, out}. `at` is on the floor outline.
static var drains: Array[Dictionary] = []
## Centres of the bridges over those channels.
static var bridges_at: Array[Vector2] = []
## Points along the walkways that join the doors over those bridges. Furniture stays off them.
static var walkways: Array[Vector2] = []

## Centres of the cells over the lava tubes of the Forge room just built.
static var tube_cells: Array[Vector2] = []
## Flooring kept for the crushers of the room just built, and where each crusher stands on it.
static var pad := Rect2()
static var crushers: Array[Vector2] = []
## Door-to-middle tile bands read as spokes and are off; clinic guides use env_tiles instead.
static var DOOR_WALK := false
## Cells across that flooring.
const PAD_WIDE := 3

static func in_water(at: Vector2) -> bool:
	for cell in wet_cells:
		if at.distance_to(cell) < 1.15:
			return true
	return false

## `spots` holds the room's middle and its stash corner. Returns every hole as {at, radius} and every lamp.
static func build(parent: Node3D, outline: PackedVector2Array, doors: Array, seed_value: int, theme: String, spots: Dictionary, biome: String = "forge") -> Dictionary:
	wet_cells.clear()
	drains.clear()
	bridges_at.clear()
	walkways.clear()
	crushers.clear()
	tube_cells.clear()
	pad = Rect2()
	var root := Node3D.new()
	root.name = "EnvFloor"
	parent.add_child(root)
	if EnvPanels.Later.has(biome):
		# Later floors are laid after their furniture, in env_theme.gd.
		var none: Array[Dictionary] = []
		var dark: Array[Dictionary] = []
		return {"holes": none, "lamps": dark}
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value + 91
	var bounds := Rect2(outline[0], Vector2.ZERO)
	for point in outline:
		bounds = bounds.expand(point)
	EnvPanels.set_grid(bounds.position)
	var count := Vector2i((bounds.size / EnvPanels.TILE).round())
	var step := Vector2(bounds.size.x / count.x, bounds.size.y / count.y)
	var places: Dictionary = {}
	var open: Dictionary = {}
	var walk: Dictionary = {}
	for x in count.x:
		for y in count.y:
			var at := bounds.position + Vector2((x + 0.5) * step.x, (y + 0.5) * step.y)
			var corners: int = 0
			for corner in [Vector2(-0.4, -0.4), Vector2(0.4, -0.4), Vector2(0.4, 0.4), Vector2(-0.4, 0.4)]:
				if Geometry2D.is_point_in_polygon(at + corner * step, outline):
					corners += 1
			if biome == "forge" and theme in EnvShapes.SPECIAL:
				# These outlines have inward corners, which one straight cut cannot follow.
				var half := step * 0.5
				var square := PackedVector2Array([at - half, at + Vector2(half.x, -half.y), at + half, at + Vector2(-half.x, half.y)])
				var inside := Geometry2D.intersect_polygons(square, outline)
				var covered := 0.0
				for piece in inside:
					for i in piece.size():
						covered += piece[i].cross(piece[(i + 1) % piece.size()]) * 0.5
				if inside.is_empty() or absf(covered) < 0.01:
					continue
				if absf(covered) < step.x * step.y - 0.01:
					var edge := EnvPanels.single(EnvPanels.clipped("plain-tread", _place(at, 0, step), inside), Transform3D())
					edge.material_override = EnvPanels.floor_material()
					root.add_child(edge)
					continue
				corners = 4
			if corners == 0:
				continue
			if corners < 4:
				if biome in ["clinic", "vault"]:
					continue
				_cut_tile(root, _place(at, rng.randi_range(0, 3), step), at, outline)
			elif DOOR_WALK and theme not in EnvShapes.SPECIAL and on_path(at, doors, spots.middle):
				_lay(places, PATH_TILE, _place(at, rng.randi_range(0, 3), step))
				walk[Vector2i(x, y)] = true
			else:
				open[Vector2i(x, y)] = true
	if biome == "forge" and theme == "fight":
		_plan_crushers(root, open, walk, bounds, step, doors, spots, seed_value)
	var broken: Array[Dictionary] = []
	var area: int = open.size()
	if biome == "forge":
		return {"holes": broken, "lamps": _forge(root, open, walk, bounds, step, seed_value, theme, outline, doors, spots)}
	var tiles: Dictionary = THEMES[theme]
	if not (biome == "undercity" and theme == "undercity"):
		for id in tiles.large:
			for i in maxi(1, roundi(area / CELLS_PER_LARGE)):
				_fit(places, open, id, LARGE[id], bounds, step, rng)
	var lamps: Array[Dictionary] = []
	var lit: Dictionary = {}
	var most: int = 0 if biome in ["undercity", "vault"] else roundi(area / CELLS_PER_LAMP)
	for id in ["4x4-a", "2x4-b"]:
		for place in places.get(id, []).duplicate():
			if lamps.size() * 2 < most and _light(lit, lamps, id, place):
				places[id].erase(place)
	for cell in _shuffled(open.keys(), rng):
		var at: Vector2 = _middle(cell, Vector2i.ONE, bounds, step)
		var quarter: int = rng.randi_range(0, 3)
		var place := _place(at, quarter, step)
		if lamps.size() >= most or not _light(lit, lamps, LAMP_TILE, place):
			_lay(places, tiles.small[rng.randi_range(0, tiles.small.size() - 1)], place)
	if biome == "undercity" and theme == "undercity":
		broken.append_array(_lakes(root, places, lit, open, bounds, step, outline, doors, spots, rng))
	# The Clinic and the vault draw their own floor in env_tiles.gd.
	if not biome in ["clinic", "vault"]:
		_draw(root, places, false)
		_draw(root, lit, true)
	for hole in broken:
		_block_hole(root, hole)
	return {"holes": broken, "lamps": lamps}

## Three to six crushers in one line, centred on flooring of their own. Planned before the rest of the
## floor, so lamps stay off it. The gap between crushers is too small to walk through.
static func _plan_crushers(root: Node3D, open: Dictionary, walk: Dictionary, bounds: Rect2, step: Vector2, doors: Array, spots: Dictionary, seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value + 404
	var middle: Vector2 = spots.middle
	var most: int = rng.randi_range(3, 6)
	var cells: Array = _shuffled(open.keys() + walk.keys(), rng)
	# Spots with a cell of floor all round come first.
	var tries: Array = []
	for ring in [1, 0]:
		for count in range(most, 2, -1):
			tries.append([count, ring])
	for attempt in tries:
		var count: int = attempt[0]
		var ring: int = attempt[1]
		var span := Vector2i(PAD_WIDE, count + 1)
		for start in cells:
			var size := Vector2(span) * step
			var area := Rect2(bounds.position + Vector2(start) * step, size)
			var c := area.get_center()
			if absf(c.x - middle.x) > 8.0 or absf(c.y - middle.y) > 6.0 or area.grow(0.5).has_point(spots.stash):
				continue
			var fits := true
			for x in range(-ring, span.x + ring):
				for y in range(-ring, span.y + ring):
					var cell: Vector2i = start + Vector2i(x, y)
					if not (open.has(cell) or walk.has(cell)):
						fits = false
			if not fits:
				continue
			var line: Array[Vector2] = []
			for i in count:
				var at := c + Vector2(0.0, (i - (count - 1) * 0.5) * step.y)
				if at.distance_to(middle) < 3.4 or doors.any(func(door: Dictionary) -> bool: return at.distance_to(door.position) < 4.2):
					fits = false
					break
				line.append(at)
			if not fits:
				continue
			for x in span.x:
				for y in span.y:
					var cell: Vector2i = start + Vector2i(x, y)
					open.erase(cell)
					walk.erase(cell)
			pad = area
			crushers = line
			var drawn := EnvPanels.single(EnvPanels.crusher_pad(count), _place(c, 0, step))
			drawn.material_override = EnvPanels.pad_material()
			root.add_child(drawn)
			return

## Lays the Forge's detailed tiles, never the same one twice side by side. Returns its floor lamps.
## Special rooms are lit by their own fittings.
static func _forge(root: Node3D, open: Dictionary, walk: Dictionary, bounds: Rect2, step: Vector2, seed_value: int, theme: String, outline: PackedVector2Array, doors: Array, spots: Dictionary) -> Array[Dictionary]:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 13 + 611
	var places: Dictionary = {}
	var lamps: Array[Dictionary] = []
	var picked: Dictionary = {}
	var most: int = 0 if theme in EnvShapes.SPECIAL or theme == "lounge" else roundi(open.size() / CELLS_PER_LAMP)
	var cells: Dictionary = {}
	for cell in open.keys() + walk.keys():
		cells[cell] = _middle(cell, Vector2i.ONE, bounds, step)
	var tubes: Array = [] if theme == "lounge" else Tube.plan(cells, outline, doors, spots, theme, rng)
	for tube in tubes:
		for cell in tube.cells:
			if tube_cells.has(cells[cell]):
				continue
			tube_cells.append(cells[cell])
			_lay(places, "plain", _place(cells[cell], 0, step))
			open.erase(cell)
			walk.erase(cell)
	if not tubes.is_empty():
		Tube.draw(root, tubes, cells, seed_value)
	for cell in _shuffled(open.keys(), rng) + walk.keys():
		var at := _middle(cell, Vector2i.ONE, bounds, step)
		var place := _place(at, rng.randi_range(0, 3), step)
		if lamps.size() < most and open.has(cell) and _light(places, lamps, FORGE_LAMP, place):
			continue
		var mix: Array[String] = FORGE_PATH if walk.has(cell) else FORGE_TILES
		var pick: String = mix[rng.randi_range(0, mix.size() - 1)]
		for i in 6:
			if not [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN].any(func(d: Vector2i) -> bool: return picked.get(cell + d, "") == pick):
				break
			pick = mix[rng.randi_range(0, mix.size() - 1)]
		picked[cell] = pick
		_lay(places, pick, place)
	_draw(root, places, false)
	return lamps

static func _draw(root: Node3D, places: Dictionary, lit: bool) -> void:
	for id in places:
		var laid: Array[Transform3D] = []
		laid.assign(places[id])
		EnvPanels.scatter(root, EnvPanels.floor_mesh(id, lit), laid, EnvPanels.floor_material())

## Lays a tile with its lamp on, unless another floor lamp is too close.
static func _light(lit: Dictionary, lamps: Array[Dictionary], id: String, place: Transform3D) -> bool:
	var at: Vector3 = place * (LAMPS[id] as Vector3)
	at.y = 0.7
	if lamps.any(func(lamp: Dictionary) -> bool: return lamp.at.distance_to(at) < LAMP_GAP):
		return false
	_lay(lit, id, place)
	lamps.append({"at": at, "kind": EnvLights.FLOOR})
	return true

## Puts one tile on free cells picked at random. Skips it when nothing fits.
static func _fit(places: Dictionary, open: Dictionary, id: String, size: Vector2i, bounds: Rect2, step: Vector2, rng: RandomNumberGenerator) -> void:
	for start in _shuffled(open.keys(), rng):
		var turn: int = rng.randi_range(0, 3)
		for swap in ([0, 1] if size.x != size.y else [0]):
			var quarter: int = (turn + swap) % 4
			var span: Vector2i = size if quarter % 2 == 0 else Vector2i(size.y, size.x)
			var cells: Array[Vector2i] = []
			for x in span.x:
				for y in span.y:
					if open.has(start + Vector2i(x, y)):
						cells.append(start + Vector2i(x, y))
			if cells.size() < span.x * span.y:
				continue
			var place := _place(_middle(start, span, bounds, step), quarter, step)
			for cell in cells:
				open.erase(cell)
			_lay(places, id, place)
			return

static func _lay(places: Dictionary, id: String, place: Transform3D) -> void:
	if not places.has(id):
		places[id] = []
	places[id].append(place)

static func _middle(cell: Vector2i, span: Vector2i, bounds: Rect2, step: Vector2) -> Vector2:
	return bounds.position + (Vector2(cell) + Vector2(span) * 0.5) * step

static func _place(at: Vector2, quarter: int, step: Vector2) -> Transform3D:
	var stretch := Vector3(step.x / EnvPanels.TILE, 1.0, step.y / EnvPanels.TILE)
	return Transform3D(Basis(Vector3.UP, quarter * PI * 0.5).scaled(stretch), Vector3(at.x, -EnvPanels.FLOOR_DROP, at.y))

static func _shuffled(list: Array, rng: RandomNumberGenerator) -> Array:
	var mixed: Array = list.duplicate()
	for i in range(mixed.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var held: Variant = mixed[i]
		mixed[i] = mixed[j]
		mixed[j] = held
	return mixed

## True on the straight walk from any door to the middle of the room.
static func on_path(at: Vector2, doors: Array, middle: Vector2, spare: float = 0.0) -> bool:
	for door in doors:
		var near: Vector2 = Geometry2D.get_closest_point_to_segment(at, door.position, middle)
		if at.distance_to(near) < PATH_HALF_WIDTH + spare:
			return true
	return at.distance_to(middle) < PATH_HALF_WIDTH + spare

## Cuts sewage channels out of an Undercity floor. Each channel runs wall to wall.
static func _lakes(root: Node3D, places: Dictionary, lit: Dictionary, open: Dictionary, bounds: Rect2, step: Vector2, outline: PackedVector2Array, doors: Array, spots: Dictionary, rng: RandomNumberGenerator) -> Array[Dictionary]:
	var floor_cells: Dictionary = {}
	var owner: Dictionary = {}
	for lit_bucket in [false, true]:
		var bucket: Dictionary = lit if lit_bucket else places
		for id in bucket:
			for place in bucket[id]:
				for cell in _cover(id, place, bounds, step):
					floor_cells[cell] = _middle(cell, Vector2i.ONE, bounds, step)
					owner[cell] = {"id": id, "place": place, "lit": lit_bucket}
	wet_cells.clear()
	var wet: Dictionary = {}
	var lakes: Array[Dictionary] = []
	var lines: Array = _channel_lines(floor_cells, doors, outline)
	var bridges: Array = []
	var picked: Array = []
	var want: int = 2 if lines.size() > 2 and rng.randf() < 0.7 else 1
	var order: Array = _channel_order(lines, rng)
	# Most rooms get a channel that bends. Straight ones stay as the fallback.
	var bends: Array = _channel_bends(floor_cells, doors, outline, rng)
	if rng.randf() < BEND_CHANCE:
		order = bends + order
	else:
		order = order.slice(0, 1) + bends + order.slice(1)
	for line in order:
		if picked.size() >= want:
			break
		if not _channels_clear(picked, line):
			continue
		var bridge: Array = _bridge_on(line, floor_cells, wet, spots)
		if bridge.is_empty():
			continue
		var trial: Dictionary = wet.duplicate()
		for cell in line:
			if cell != bridge[0]:
				trial[cell] = true
		if not _still_open(floor_cells, trial, doors, spots):
			continue
		wet = trial
		picked.append(line)
		bridges.append(bridge)
	if wet.is_empty():
		return lakes
	_strip_tiles(places, lit, owner, wet, floor_cells, bounds, step)
	var flows: Array = []
	for line in picked:
		var into := Vector2(line[1] - line[0])
		var out := Vector2(line[-1] - line[-2])
		var half: float = EnvPanels.TILE * 0.5
		drains.append({"at": (floor_cells[line[0]] as Vector2) - into * half, "out": -into})
		drains.append({"at": (floor_cells[line[-1]] as Vector2) + out * half, "out": out})
		var flow := PackedVector2Array()
		for cell in line:
			flow.append(floor_cells[cell])
		flows.append(flow)
	var water := EnvPanels.single(EnvBiome.Culvert.stream(flows), Transform3D(Basis.IDENTITY, Vector3(0.0, -EnvPanels.FLOOR_DROP, 0.0)))
	root.add_child(water)
	for cell in wet:
		var at: Vector2 = floor_cells[cell]
		wet_cells.append(at)
		lakes.append({"at": Vector3(at.x, 0.0, at.y), "radius": 1.05})
	for cell in floor_cells:
		if wet.has(cell):
			continue
		var on_bridge := false
		for bridge in bridges:
			if cell == bridge[0]:
				on_bridge = true
		if on_bridge:
			continue
		var mask: int = _wet_mask(cell, wet)
		if mask == 0:
			continue
		var rim: Array = _rim_turn(mask)
		var at: Vector2 = floor_cells[cell]
		_drop_cell(places, lit, cell, owner)
		_lay(places, rim[0], _place(at, rim[1], step))
	for bridge in bridges:
		var cell: Vector2i = bridge[0]
		var at: Vector2 = floor_cells[cell]
		_drop_cell(places, lit, cell, owner)
		_lay(places, "bridge", _place(at, bridge[1], step))
		bridges_at.append(at)
	_plan_walkways(floor_cells, wet, doors, spots)
	return lakes

## Keeps the way from every door and bridge to the middle free, since water bends it off the straight line.
static func _plan_walkways(floor_cells: Dictionary, wet: Dictionary, doors: Array, spots: Dictionary) -> void:
	var hub := Vector2i.ZERO
	var best := INF
	for cell in floor_cells:
		var gap: float = (floor_cells[cell] as Vector2).distance_to(spots.middle)
		if not wet.has(cell) and gap < best:
			best = gap
			hub = cell
	var dirs: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	# Cells away from walls and water go first, so wall pipes keep their place where there is room.
	var cost: Dictionary = {hub: 0}
	var back: Dictionary = {}
	var queue: Array[Vector2i] = [hub]
	while not queue.is_empty():
		var pick := 0
		for i in queue.size():
			if cost[queue[i]] < cost[queue[pick]]:
				pick = i
		var cell: Vector2i = queue.pop_at(pick)
		for dir in dirs:
			var next: Vector2i = cell + dir
			if wet.has(next) or not floor_cells.has(next):
				continue
			var price: int = cost[cell] + 2
			for side in dirs:
				if not floor_cells.has(next + side) or wet.has(next + side):
					price += 2
					break
			if price < int(cost.get(next, 1 << 30)):
				cost[next] = price
				back[next] = cell
				if not queue.has(next):
					queue.append(next)
	var ends: Array[Vector2i] = []
	var goals: Array[Vector2] = [spots.stash]
	for door in doors:
		goals.append(door.position)
	goals.append_array(bridges_at)
	for goal in goals:
		var end: Vector2i = hub
		best = INF
		for cell in cost:
			var gap: float = (floor_cells[cell] as Vector2).distance_to(goal)
			if gap < best:
				best = gap
				end = cell
		ends.append(end)
		if goal != spots.stash:
			walkways.append(((floor_cells[end] as Vector2) + goal) * 0.5)
	var kept: Dictionary = {hub: true}
	walkways.append(floor_cells[hub])
	walkways.append(((floor_cells[hub] as Vector2) + (spots.middle as Vector2)) * 0.5)
	for end in ends:
		var cell: Vector2i = end
		while not kept.has(cell):
			kept[cell] = true
			walkways.append(floor_cells[cell])
			walkways.append(((floor_cells[cell] as Vector2) + (floor_cells[back[cell]] as Vector2)) * 0.5)
			cell = back[cell]

## Straight runs that touch a wall at both ends and stay off the doors.
static func _channel_lines(floor_cells: Dictionary, doors: Array, outline: PackedVector2Array) -> Array:
	var lines: Array = []
	var seen: Dictionary = {}
	for cell in floor_cells:
		for dir in [Vector2i(1, 0), Vector2i(0, 1)]:
			if floor_cells.has(cell - dir):
				continue
			var run: Array[Vector2i] = []
			var walk: Vector2i = cell
			var clear := true
			var side := Vector2i(dir.y, dir.x)
			while floor_cells.has(walk):
				run.append(walk)
				if not floor_cells.has(walk + side) or not floor_cells.has(walk - side):
					clear = false
				var at: Vector2 = floor_cells[walk]
				for door in doors:
					if at.distance_to(door.position) < 2.8:
						clear = false
				walk += dir
			if clear and run.size() >= 4 and _on_wall(floor_cells[run[0]], -Vector2(dir), outline) and _on_wall(floor_cells[run[-1]], Vector2(dir), outline):
				var key := str(run[0]) + str(dir)
				if not seen.has(key):
					seen[key] = true
					lines.append(run)
	return lines

## Channels that turn a right angle once (an L) or twice (a Z), each running from wall to wall.
static func _channel_bends(floor_cells: Dictionary, doors: Array, outline: PackedVector2Array, rng: RandomNumberGenerator) -> Array:
	var dirs: Array[Vector2i] = [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]
	# Cells with floor on every side, so a bank always stands between the water and the walls.
	var inner: Dictionary = {}
	for cell in floor_cells:
		var ok := true
		for door in doors:
			if (floor_cells[cell] as Vector2).distance_to(door.position) < 2.8:
				ok = false
		for dx in [-1, 0, 1]:
			for dy in [-1, 0, 1]:
				if not floor_cells.has(cell + Vector2i(dx, dy)):
					ok = false
		if ok:
			inner[cell] = true
	# Where a channel may enter from a wall, as [cell, way in].
	var mouths: Dictionary = {}
	for cell in floor_cells:
		for dir in dirs:
			if floor_cells.has(cell - dir) or not inner.has(cell + dir):
				continue
			var side := Vector2i(dir.y, dir.x)
			if not floor_cells.has(cell + side) or not floor_cells.has(cell - side):
				continue
			var at: Vector2 = floor_cells[cell]
			if doors.any(func(door: Dictionary) -> bool: return at.distance_to(door.position) < 2.8):
				continue
			if _on_wall(at, -Vector2(dir), outline):
				mouths[[cell, dir]] = true
	var found: Array = []
	var starts: Array = _shuffled(mouths.keys(), rng)
	for attempt in 160:
		if starts.is_empty() or found.size() >= 12:
			break
		var start: Array = starts[attempt % starts.size()]
		var walk: Vector2i = start[0]
		var dir: Vector2i = start[1]
		var run: Array[Vector2i] = [walk]
		var ok := true
		var turns: int = 1 if rng.randf() < 0.55 else 2
		var hand: int = 1 if rng.randf() < 0.5 else -1
		for t in turns:
			var leg: int = rng.randi_range(3, 6)
			for i in leg:
				walk += dir
				if not inner.has(walk):
					ok = false
					break
				run.append(walk)
			if not ok:
				break
			dir = Vector2i(-dir.y * hand, dir.x * hand)
			hand = -hand
		if not ok:
			continue
		var last := 0
		while ok:
			walk += dir
			last += 1
			run.append(walk)
			if mouths.has([walk, -dir]):
				ok = last >= 3
				break
			ok = inner.has(walk)
		if ok and run.size() >= 7 and run.size() <= 22:
			found.append(run)
	# Lead with a channel that meets the north wall, where the camera sees the grate.
	for i in found.size():
		var run: Array = found[i]
		if run[1] - run[0] == Vector2i(0, 1) or run[-2] - run[-1] == Vector2i(0, 1):
			found.push_front(found.pop_at(i))
			break
	return found

## True when the whole end of a channel sits on one straight wall, so a culvert tile fits there.
static func _on_wall(cell: Vector2, out: Vector2, outline: PackedVector2Array) -> bool:
	var end: Vector2 = cell + out * EnvPanels.TILE * 0.5
	var side := Vector2(out.y, out.x) * (EnvPanels.TILE * 0.5 + 0.5)
	for i in outline.size():
		var a: Vector2 = outline[i]
		var b: Vector2 = outline[(i + 1) % outline.size()]
		if absf((b - a).normalized().dot(out)) > 0.01:
			continue
		if end.distance_to(Geometry2D.get_closest_point_to_segment(end, a, b)) > 0.05:
			continue
		var left: Vector2 = end - side
		var right: Vector2 = end + side
		return left.distance_to(Geometry2D.get_closest_point_to_segment(left, a, b)) < 0.05 and right.distance_to(Geometry2D.get_closest_point_to_segment(right, a, b)) < 0.05
	return false

static func _channel_order(lines: Array, rng: RandomNumberGenerator) -> Array:
	var order: Array = _shuffled(lines, rng)
	# The camera looks north and barely sees grates in side walls, so lead with a channel that faces it.
	for i in order.size():
		if order[i][0].x == order[i][1].x:
			order.push_front(order.pop_at(i))
			break
	return order

static func _channels_clear(picked: Array, line: Array) -> bool:
	for other in picked:
		for cell in line:
			for held in other:
				if cell == held or cell.distance_to(held) < 2.1:
					return false
	return true

## Bridge cell on a channel, turned so the walk crosses the water. Local +Z is the crossing.
static func _bridge_on(line: Array, floor_cells: Dictionary, wet: Dictionary, spots: Dictionary) -> Array:
	var best: Array = []
	var best_gap := INF
	for i in range(1, line.size() - 1):
		var cell: Vector2i = line[i]
		var along: Vector2i = line[i] - line[i - 1]
		# Bridges only cross a straight stretch, clear of any bend.
		if line[i + 1] - cell != along:
			continue
		if (i > 1 and line[i - 1] - line[i - 2] != along) or (i < line.size() - 2 and line[i + 2] - line[i + 1] != along):
			continue
		var side := Vector2i(along.y, along.x)
		if not floor_cells.has(cell + side) or not floor_cells.has(cell - side):
			continue
		if wet.has(cell + side) or wet.has(cell - side):
			continue
		var gap: float = (floor_cells[cell] as Vector2).distance_to(spots.middle)
		if gap < best_gap:
			best_gap = gap
			# Channel along X is crossed by walking Z, quarter 0. Channel along Z is crossed by walking X, quarter 1.
			best = [cell, 0 if along.x != 0 else 1]
	return best

static func _cover(id: String, place: Transform3D, bounds: Rect2, step: Vector2) -> Array[Vector2i]:
	var span: Vector2i = LARGE.get(id, Vector2i.ONE)
	var axis: Vector3 = place.basis.z
	var quarter: int = posmod(roundi(atan2(axis.x, axis.z) / (PI * 0.5)), 4)
	if quarter % 2 == 1:
		span = Vector2i(span.y, span.x)
	var centre := Vector2(place.origin.x, place.origin.z)
	var start := Vector2i(((centre - bounds.position) / step - Vector2(span) * 0.5).round())
	var cells: Array[Vector2i] = []
	for x in span.x:
		for y in span.y:
			cells.append(start + Vector2i(x, y))
	return cells

static func _lake_blocked(at: Vector2, doors: Array, spots: Dictionary) -> bool:
	if on_path(at, doors, spots.middle, 0.4):
		return true
	if at.distance_to(spots.middle) < 3.4 or at.distance_to(spots.stash) < 2.2:
		return true
	for door in doors:
		if at.distance_to(door.position) < 3.4:
			return true
	return false

static func _still_open(floor_cells: Dictionary, wet: Dictionary, doors: Array, spots: Dictionary) -> bool:
	var start := Vector2i(-999, -999)
	var best: float = INF
	for cell in floor_cells:
		if wet.has(cell):
			continue
		var gap: float = (floor_cells[cell] as Vector2).distance_to(spots.middle)
		if gap < best:
			best = gap
			start = cell
	if start.x < -100:
		return false
	var seen: Dictionary = {start: true}
	var queue: Array[Vector2i] = [start]
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_front()
		for dir in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var next: Vector2i = cell + dir
			if seen.has(next) or wet.has(next) or not floor_cells.has(next):
				continue
			seen[next] = true
			queue.append(next)
	# Every dry cell has to join up, or water could wall off a door or a corner.
	if seen.size() < floor_cells.size() - wet.size():
		return false
	for cell in wet:
		if (floor_cells[cell] as Vector2).distance_to(spots.stash) < 1.6:
			return false
	return true

static func _strip_tiles(places: Dictionary, lit: Dictionary, owner: Dictionary, wet: Dictionary, floor_cells: Dictionary, bounds: Rect2, step: Vector2) -> void:
	var drop: Dictionary = {}
	for cell in wet:
		drop[cell] = true
		for dir in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var next: Vector2i = cell + dir
			if floor_cells.has(next) and not wet.has(next):
				drop[next] = true
	var seen: Dictionary = {}
	for cell in drop:
		if not owner.has(cell):
			continue
		var tile: Dictionary = owner[cell]
		var key: String = str(tile.place)
		if seen.has(key):
			continue
		seen[key] = true
		var bucket: Dictionary = lit if tile.lit else places
		var id: String = tile.id
		if bucket.has(id):
			bucket[id].erase(tile.place)
		for other in _cover(id, tile.place, bounds, step):
			if wet.has(other) or not floor_cells.has(other):
				continue
			if drop.has(other):
				continue
			var at := _middle(other, Vector2i.ONE, bounds, step)
			_lay(places, "a", _place(at, 0, step))
			owner[other] = {"id": "a", "place": _place(at, 0, step), "lit": false}

static func _drop_cell(places: Dictionary, lit: Dictionary, cell: Vector2i, owner: Dictionary) -> void:
	if not owner.has(cell):
		return
	var tile: Dictionary = owner[cell]
	var bucket: Dictionary = lit if tile.lit else places
	if bucket.has(tile.id):
		bucket[tile.id].erase(tile.place)

static func _wet_mask(cell: Vector2i, wet: Dictionary) -> int:
	var mask: int = 0
	if wet.has(cell + Vector2i(0, 1)):
		mask |= 1
	if wet.has(cell + Vector2i(1, 0)):
		mask |= 2
	if wet.has(cell + Vector2i(0, -1)):
		mask |= 4
	if wet.has(cell + Vector2i(-1, 0)):
		mask |= 8
	return mask

## Turns a wet-side mask into a rim id and a quarter turn. Local rim-1 drops on +Z.
static func _rim_turn(mask: int) -> Array:
	var canon: Dictionary = {1: "rim-1", 3: "rim-c", 5: "rim-2", 7: "rim-3", 15: "rim-4"}
	for quarter in 4:
		var turned: int = mask
		for _i in quarter:
			turned = ((turned & 1) << 1) | ((turned & 2) << 1) | ((turned & 4) << 1) | ((turned & 8) >> 3)
		if canon.has(turned):
			# Godot turns the other way from this mask, so the lip would face away from the water.
			return [canon[turned], (4 - quarter) % 4]
	return ["rim-4", 0]

## Round, so a walker that runs into a hole slides past it.
static func _block_hole(root: Node3D, hole: Dictionary) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = HOLE_LAYER
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var post := CylinderShape3D.new()
	post.radius = hole.radius
	post.height = HOLE_HEIGHT
	shape.shape = post
	body.add_child(shape)
	body.position = hole.at + Vector3(0.0, HOLE_HEIGHT * 0.5, 0.0)
	root.add_child(body)

## A tile under a slanted wall. Only the half inside the room is drawn.
static func _cut_tile(root: Node3D, place: Transform3D, at: Vector2, outline: PackedVector2Array) -> void:
	var tile: MeshInstance3D = EnvPanels.single(EnvPanels.floor_mesh("plain-tread" if EnvPanels.biome == "forge" else "a"), place)
	tile.material_override = EnvPanels.floor_material()
	var best: float = INF
	for i in outline.size():
		var a: Vector2 = outline[i]
		var b: Vector2 = outline[(i + 1) % outline.size()]
		var away: float = at.distance_to(Geometry2D.get_closest_point_to_segment(at, a, b))
		if away >= best:
			continue
		best = away
		var inward: Vector2 = EnvWalls.inward_of(a, b, outline)
		var paint: ShaderMaterial = EnvPanels.floor_material().duplicate() as ShaderMaterial
		paint.set_shader_parameter("cut", Vector3(inward.x, inward.y, inward.dot(a)))
		tile.material_override = paint
	root.add_child(tile)
