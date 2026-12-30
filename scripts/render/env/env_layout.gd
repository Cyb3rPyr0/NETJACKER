extends RefCounted
## Arranges room props in planned groups: rows against walls,
## mirrored sets on the open floor, and small props tucked beside the furniture they belong to.

const Props := preload("res://scripts/render/test_prop_models.gd")
const SCALE := 1.15
const WALL_GAP := 0.12

## Breakable props planned for the current room, as {kind, at, turn}.
static var props: Array[Dictionary] = []
## Spots kept for hazards such as oxygen and acid, used only in fights.
static var hazards: Array[Dictionary] = []
## Holes in the floor of the room being built, as {at, radius}.
static var holes: Array = []

static var _root: Node3D
static var _biome: String
static var _outline: PackedVector2Array
static var _doors: Array
static var _middle: Vector2
static var _stash: Vector2
static var _solid: Array[Dictionary]
static var _taken: Array[Dictionary] = []
static var _rng := RandomNumberGenerator.new()
static var _small := false
static var _arena := false
static var _loose := false
static var _avoid: Array = []
static var _large := false
## The first mirrored set on the open floor, so a second rank lines up with it.
static var _rank: Dictionary = {}

static func clear() -> void:
	props.clear()
	hazards.clear()

static func has(biome: String) -> bool:
	return biome in ["forge", "clinic", "vault", "undercity"]

static func build(root: Node3D, biome: String, outline: PackedVector2Array, doors: Array, solid: Array[Dictionary], seed_value: int, arena: bool = false) -> void:
	_root = root
	_biome = biome
	_outline = outline
	_doors = doors
	_solid = solid
	_middle = EnvShapes.middle(outline)
	_stash = EnvShapes.stash(outline, doors, _middle)
	_taken = []
	_arena = arena
	_avoid = holes + solid
	_rank = {}
	_rng.seed = seed_value * 7919 + roundi(outline[0].x * 31.0 + outline.size() * 101.0) + 517
	var area := 0.0
	for i in outline.size():
		area += outline[i].cross(outline[(i + 1) % outline.size()]) * 0.5
	area = absf(area)
	_large = area > 500.0
	var walls: Array = []
	var open: Array = []
	var store: Callable = {"forge": _forge_store, "vault": _vault_store, "clinic": _clinic_store, "undercity": _crate_pile}[biome]
	if arena:
		# Boss arenas keep their floor open, with supplies along the walls.
		if biome == "undercity":
			_place_group(_barrel_pile)
		for i in 3:
			_place_group(store)
		_fill_hazards()
		_finish()
		return
	match biome:
		"forge":
			walls = [_forge_store, _drum_store, _forge_store, _drum_store]
		"vault":
			walls = [_rack_bank, _rack_bank, _cooling_bay, _workstation, _vault_store]
			open = [_rack_aisle]
		"clinic":
			walls = [_ward, _pharmacy, _pod_bay, _clinic_store, _equip_bay, _locker_row]
			open = [_theatre]
		"undercity":
			walls = [_pipe_run]
			open = [_manhole]
	var budget: int = clampi(roundi(area / 100.0), 3, 6)
	# The signature group always gets the best wall.
	var lead: Callable = walls.pop_front()
	var order: Array = EnvFloor._shuffled(walls, _rng)
	if biome == "undercity":
		_fill_sewer(area)
		_fill_hazards()
		_finish()
		return
	var placed: int = 1 if _place_group(lead) else 0
	if area > 300.0 and not open.is_empty() and _place_open(open[0], area > 420.0 and biome == "vault"):
		if budget > 3 and biome != "undercity":
			budget -= 1
		# The biggest vaults get a second rank of aisles.
		if _large and biome == "vault" and not _rank.is_empty():
			var off: Vector2 = _rank.off
			var box := _extent(_rank.items)
			var twin := _mirrored(_rank.items)
			var twin_box := _extent(twin)
			var a: Vector2 = _middle + Vector2(off.x, -off.y) - box.get_center()
			var b: Vector2 = _middle + Vector2(-off.x, -off.y) - twin_box.get_center()
			if absf(off.y) > 3.0 and _clear_spot(a, 0.0, box, 2.4, 2.4) and _clear_spot(b, 0.0, twin_box, 2.4, 2.4):
				_commit(_rank.items, a, 0.0, box)
				_commit(twin, b, 0.0, twin_box)
				budget -= 1
	for make in order:
		if placed >= budget:
			break
		if _place_group(make):
			placed += 1
	if biome == "clinic":
		if area > 340.0:
			_place_open(_supply_island, false)
		# Storage lines the walls that are left.
		var more: int = clampi(roundi(area / 120.0), 3, 6)
		for make in EnvFloor._shuffled([_pharmacy, _equip_bay, _cold_store, _prep_counter, _pharmacy, _equip_bay], _rng):
			if more <= 0:
				break
			if _place_group(make):
				more -= 1
		_small = true
		for make in [_prep_counter, _cold_store, _equip_bay]:
			if more <= 0:
				break
			if _place_wall(make.call()):
				more -= 1
		_small = false
	# Rooms short of breakables get a stack of supplies.
	if props.size() < 4 and not _place_group(store):
		_small = true
		_place_wall(store.call(), true)
	_small = false
	_fill_hazards()
	_finish()

## Makes sure a fight has somewhere for its hazards.
static func _fill_hazards() -> void:
	var tries := 0
	while hazards.size() < (1 if _biome == "undercity" else 2) and tries < 4:
		tries += 1
		if not _place_wall(_hazard_post()) and not _place_wall(_hazard_post(), true):
			break

static func _finish() -> void:
	if _biome == "vault":
		_wall_mounts()
	_root = null
	_solid = []
	_avoid = []

## The sewer is crowded with pipes along the walls and clusters of crates anywhere on the floor.
static func _fill_sewer(area: float) -> void:
	var pipes: int = clampi(roundi(area / 110.0), 3, 6)
	var crates: int = clampi(roundi(area / 35.0), 9, 16)
	var laid := 0
	if _place_group(_pipe_run):
		laid += 1
	# Every barrel has crates beside it.
	_scatter(_barrel_pile)
	var held := _solid.size()
	if _place_group(_pipe_pair):
		laid += maxi(1, (_solid.size() - held) / 4)
	_scatter(_crate_pile)
	if area > 300.0:
		_place_open(_manhole, false)
	var no_pipe := false
	var no_crate := false
	for i in 12:
		var want_pipe: bool = laid < pipes and not no_pipe
		var want_crate: bool = props.size() < crates and not no_crate
		if not want_pipe and not want_crate:
			break
		if want_pipe and (not want_crate or float(laid) / pipes < float(props.size()) / crates + 0.25):
			var before := _solid.size()
			if _place_group(_pipe_pair if pipes - laid > 1 else _pipe_single):
				laid += maxi(1, (_solid.size() - before) / 4)
			else:
				no_pipe = true
		elif not _scatter(_crate_pile):
			no_crate = true
	if _rng.randf() < 0.6:
		_place_wall(_line(["valve"]))
	_small = false

## Drops a cluster at any free spot in the room, now and then against a wall.
static func _scatter(make: Callable) -> bool:
	var bounds := Rect2(_outline[0], Vector2.ZERO)
	for p in _outline:
		bounds = bounds.expand(p)
	var spots: Array = []
	for x in range(ceili(bounds.position.x), floori(bounds.end.x) + 1):
		for y in range(ceili(bounds.position.y), floori(bounds.end.y) + 1):
			if Geometry2D.is_point_in_polygon(Vector2(x, y), _outline):
				spots.append(Vector2(x, y))
	spots = EnvFloor._shuffled(spots, _rng)
	for small in [false, true]:
		_small = small
		var items: Array = make.call()
		if not small and _rng.randf() < 0.3 and _place_wall(items):
			return true
		var box := _extent(items)
		var yaw: float = _rng.randf_range(-PI, PI)
		_loose = true
		for at in spots:
			var origin: Vector2 = at - _world(Vector2.ZERO, yaw, box.get_center())
			# Keep clear of the south wall, which would hide them.
			if not Geometry2D.is_point_in_polygon(at + Vector2(0.0, 2.6), _outline):
				continue
			if _clear_spot(origin, yaw, box, 0.1, 1.0 if small else 1.6):
				_commit(items, origin, yaw, box)
				_loose = false
				_small = false
				return true
		_loose = false
	var last: Array = make.call()
	_small = false
	return _place_wall(last)

## Tries a smaller version of the group when the full one has no room.
static func _place_group(make: Callable) -> bool:
	for small in [false, true]:
		_small = small
		if _place_wall(make.call()):
			_small = false
			return true
	_small = false
	return false

## Whole groups of breakables, up to about `most`.
static func pick(most: int) -> Array[Dictionary]:
	var chosen: Array[Dictionary] = []
	var groups: Dictionary = {}
	for prop in props:
		if not groups.has(prop.group):
			groups[prop.group] = []
		groups[prop.group].append(prop)
	for group in groups.values():
		if chosen.is_empty() or chosen.size() + group.size() <= most:
			for prop in group:
				chosen.append(prop.duplicate())
	return chosen

# Group building. Local x runs along the group, local z points out of its front, z 0 is its back.

static func _size(kind: String) -> Vector2:
	var s: Vector3 = EnvBiome.FITTINGS[kind] if EnvBiome.FITTINGS.has(kind) else Props.PROPS[kind]["solid"]
	return Vector2(s.x, s.z) * SCALE

static func _item(kind: String, x: float, z: float, yaw: float = 0.0, extra: Dictionary = {}) -> Dictionary:
	var item := {"kind": kind, "at": Vector2(x, z), "yaw": yaw}
	item.merge(extra)
	return item

## Stands items side by side with their backs in line. A number leaves a gap.
static func _line(kinds: Array, gap: float = 0.15, back: float = 0.0) -> Array:
	var items: Array = []
	var x := 0.0
	for entry in kinds:
		if entry is float:
			x += entry
			continue
		var kind: String = entry[0] if entry is Array else entry
		var yaw: float = entry[1] if entry is Array else 0.0
		var s := _size(kind)
		if absf(sin(yaw)) > 0.7:
			s = Vector2(s.y, s.x)
		items.append(_item(kind, x + s.x * 0.5, back + s.y * 0.5, yaw))
		x += s.x + gap
	var width: float = x - gap
	for item in items:
		item.at.x -= width * 0.5
	return items

static func _flip(items: Array) -> Array:
	if _rng.randf() < 0.5:
		for item in items:
			item.at.x = -item.at.x
			item.yaw = -item.yaw
	return items

static func _pick(list: Array) -> String:
	return list[_rng.randi_range(0, list.size() - 1)]

static func _racks(count: int) -> Array:
	var list: Array = []
	while count >= 3:
		list.append("row")
		count -= 3
	for i in count:
		list.append("server")
	return list

static func _rack_bank() -> Array:
	var racks := _racks(2 if _small else (_rng.randi_range(5, 8) if _large else _rng.randi_range(3, 6)))
	var items := _line(racks, 0.04)
	_beside(items, "vault-extinguisher", 1.0, 0.12)
	if not _small:
		_beside(items, _pick(["vault-ups", "vault-cart"]), -1.0, 0.15)
	return _flip(items)

static func _rack_aisle() -> Array:
	var count := 2 if _small else _rng.randi_range(3, 4)
	var items := _line(_racks(count), 0.04)
	# A second bank back to back with the first.
	for item in _line(_racks(count), 0.04):
		item.at = Vector2(-item.at.x, -item.at.y - 0.1)
		item.yaw = PI
		items.append(item)
	_beside(items, "vault-extinguisher", 1.0, 0.12)
	if not _small:
		_beside(items, _pick(["vault-ups", "vault-case"]), -1.0, 0.2)
	for item in items:
		if not EnvBiome.FITTINGS.has(item.kind):
			item.at.y = 0.92 - _size(item.kind).y * 0.5
	return _flip(items)

static func _cooling_bay() -> Array:
	var n := 1 if _small else _rng.randi_range(1, 2)
	var list: Array = []
	for i in n:
		list.append_array(["cooler", 0.45])
	list.append("vault-ups")
	return _line(list, 0.1)

static func _workstation() -> Array:
	var items := _line(["console", 0.1, "vault-case"] if _small else ["vault-cart", 0.2, "console", 0.2, "vault-case"], 0.1)
	return _flip(items)

static func _vault_store() -> Array:
	if _small:
		return _flip(_line(["vault-cases", "vault-case"], 0.12))
	var items := _line(["vault-cases", "vault-case", "vault-case"], 0.12)
	items.append(_item("vault-ups", -0.9, 1.35))
	items.append(_item("vault-case", 0.15, 1.2))
	return _flip(items)

static func _ward() -> Array:
	# Beds stand head to the wall, each in its own bay between curtain rails.
	var head := -PI * 0.5
	var count: int = 1 if _small else (3 if _large or _rng.randf() < 0.4 else 2)
	var bay := 2.75
	var depth := _size("curtain").x
	var items: Array = []
	var kit: Array = ["clinic-monitor", "clinic-cart", "clinic-monitor"]
	for i in count:
		# Each rail runs down one side of its bed and bends round the foot.
		var x: float = (i + 1 - count * 0.5) * bay
		items.append(_item("curtain-open" if _rng.randf() < 0.35 else "curtain", x, depth * 0.5, head))
	for i in count:
		var left: float = (i - count * 0.5) * bay
		var s := _size(kit[i])
		var turn := 0.0
		if s.x > 0.8:
			s = Vector2(s.y, s.x)
			turn = PI * 0.5
		items.append(_item(kit[i], left + 0.25 + s.x * 0.5, 0.2 + s.y * 0.5, turn))
		items.append(_item("bed", left + bay - 0.5 - _size("bed").y * 0.5, _size("bed").x * 0.5 + 0.1, head))
	if not _small:
		_beside(items, "clinic-oxygen", 1.0, 0.25)
	return items

static func _pharmacy() -> Array:
	var list: Array = [_pick(["cabinet", "shelf"])] if _small else [["shelf", "cabinet"], ["shelf", "shelf"], ["cabinet", "fridge", "shelf"]][_rng.randi_range(0, 2)]
	var items := _line(list, 0.1)
	if not _small:
		_beside(items, "clinic-cases", -1.0, 0.2)
	_beside(items, "clinic-bin", 1.0, 0.2)
	return _flip(items)

## Back to back counters standing on the open floor.
static func _supply_island() -> Array:
	var front: Array = ["medcounter"] if _small else ["medcounter", "medcounter"]
	var items := _line(front, 0.05)
	for item in _line(front, 0.05):
		item.at = Vector2(-item.at.x, -item.at.y - 0.05)
		item.yaw = PI
		items.append(item)
	if not _small:
		_beside(items, "clinic-cases", 1.0, 0.25)
	return _flip(items)

static func _equip_bay() -> Array:
	if _small:
		return _line(["equip"])
	var items := _line(["equip", _pick(["equip", "shelf", "medcounter"])], 0.15)
	_beside(items, _pick(["clinic-cases", "clinic-cart"]), 1.0, 0.2)
	return _flip(items)

static func _locker_row() -> Array:
	if _small:
		return _line(["lockers"])
	var items := _line(["lockers", "lockers"], 0.05)
	_beside(items, "clinic-bin", 1.0, 0.2)
	return _flip(items)

static func _cold_store() -> Array:
	if _small:
		return _line(["fridge"])
	var items := _line(["fridge", "fridge"], 0.1)
	_beside(items, "clinic-case", 1.0, 0.2)
	return _flip(items)

static func _prep_counter() -> Array:
	if _small:
		return _line(["medcounter"])
	var items := _line(["medcounter", _pick(["fridge", "cabinet"])], 0.15)
	_beside(items, "clinic-cart", -1.0, 0.2)
	return _flip(items)

static func _pod_bay() -> Array:
	if _small:
		return _flip(_line(["pod", 0.2, "clinic-monitor"]))
	var items := _line(["pod", 0.9, "pod"], 0.0)
	items.append(_item("clinic-monitor", 0.0, 0.4))
	_beside(items, "clinic-oxygen", 1.0, 0.25)
	return _flip(items)

static func _clinic_store() -> Array:
	if _small:
		return _flip(_line(["clinic-cases", "clinic-case"], 0.12))
	var items := _line(["clinic-cases", "clinic-case", "clinic-case"], 0.12)
	items.append(_item("clinic-case", -0.75, 1.2))
	items.append(_item("clinic-oxygen", 0.5, 1.25))
	return _flip(items)

static func _theatre() -> Array:
	var items: Array = [_item("surgery", 0.0, 0.6)]
	items.append(_item("clinic-oxygen", 1.9, 0.6))
	if not _small:
		items.append(_item("clinic-cart", 0.3, 2.1))
		items.append(_item("clinic-monitor", -1.85, 0.6))
	return _flip(items)

static func _pipe_run() -> Array:
	if _small:
		return _line(["pipe"])
	return _flip(_line(["pipe", 0.2, "valve"]))

static func _pipe_single() -> Array:
	return _line(["pipe"])

static func _pipe_pair() -> Array:
	if _small:
		return _line(["pipe"])
	return _flip(_line(["pipe", "pipe"], 0.15))

## A loose heap of two to four crates.
static func _crate_pile() -> Array:
	var kinds: Array = ["wood-crate", "wood-stack", "wood-tall", "wood-crate"]
	var items := _line([_pick(kinds), _pick(["wood-stack", "wood-crate" if _small else "wood-pile", "wood-crate"])], 0.25)
	if not _small:
		items.append(_item(_pick(kinds), _rng.randf_range(-0.6, 0.6), 1.75))
		if _rng.randf() < 0.4:
			_beside(items, _pick(kinds), 1.0, 0.25)
	for item in items:
		item.yaw = _rng.randf_range(-0.2, 0.2) if _small else _rng.randf_range(-0.3, 0.3)
	return _flip(items)

static func _barrel_pile() -> Array:
	var items := _line(["wood-crate", "toxic-barrel", "wood-tall"], 0.25)
	if not _small:
		items.append(_item(_pick(["wood-stack", "wood-crate"]), -0.5, 1.7))
	for item in items:
		if item.kind != "toxic-barrel":
			item.yaw = _rng.randf_range(-0.3, 0.3)
	return _flip(items)

static func _manhole() -> Array:
	return [_item("hatch", 0.0, 1.0)]

static func _forge_store() -> Array:
	if _small:
		return _flip(_line(["boxes-b", "boxes-a", "explosive-barrel"], 0.2))
	var items := _line(["boxes-b", "boxes-c", "boxes-a"], 0.2)
	for item in items:
		item.yaw = _rng.randf_range(-0.1, 0.1)
	items.append(_item("oil-barrel", -0.8, 1.6))
	_beside(items, "explosive-barrel", 1.0, 0.3)
	return _flip(items)

static func _drum_store() -> Array:
	if _small:
		return _flip(_line(["oil-barrel", "oil-barrel", "explosive-barrel"], 0.15))
	var items := _line(["oil-barrel", "oil-barrel", 0.2, "boxes-a"], 0.15)
	items.append(_item("oil-barrel", -0.5, 1.5))
	items.append(_item("explosive-barrel", 0.5, 1.55))
	return _flip(items)

static func _hazard_post() -> Array:
	match _biome:
		"forge":
			return _line(["explosive-barrel", "explosive-barrel"], 0.2)
		"vault":
			if _arena:
				return []
			return _line(_racks(2) + [0.1, "vault-extinguisher"], 0.04)
		"clinic":
			return _line(["clinic-oxygen", "clinic-oxygen"], 0.15)
	return _line(["wood-crate", "toxic-barrel", "wood-crate"], 0.25)

static func _extent(items: Array) -> Rect2:
	var box := Rect2()
	var first := true
	for item in items:
		var r := _rect(item)
		box = r if first else box.merge(r)
		first = false
	return box

static func _rect(item: Dictionary) -> Rect2:
	var s := _size(item.kind)
	var c := absf(cos(item.yaw))
	var n := absf(sin(item.yaw))
	var e := Vector2(s.x * c + s.y * n, s.x * n + s.y * c)
	return Rect2(item.at - e * 0.5, e)

## Adds an item at one end of the group, against its back line.
static func _beside(items: Array, kind: String, way: float, gap: float) -> void:
	var box := _extent(items)
	var s := _size(kind)
	var x: float = (box.end.x + gap + s.x * 0.5) if way > 0.0 else (box.position.x - gap - s.x * 0.5)
	items.append(_item(kind, x, s.y * 0.5 + 0.05))

# Placement

static func _world(origin: Vector2, yaw: float, local: Vector2) -> Vector2:
	return origin + Vector2(cos(yaw), -sin(yaw)) * local.x + Vector2(sin(yaw), cos(yaw)) * local.y

static func _corners(origin: Vector2, yaw: float, box: Rect2) -> PackedVector2Array:
	return PackedVector2Array([
		_world(origin, yaw, box.position), _world(origin, yaw, Vector2(box.end.x, box.position.y)),
		_world(origin, yaw, box.end), _world(origin, yaw, Vector2(box.position.x, box.end.y))])

static func _clear_spot(origin: Vector2, yaw: float, box: Rect2, margin: float, gap: float) -> bool:
	var grown := box.grow(margin)
	var shape := _corners(origin, yaw, grown)
	for p in shape:
		if not Geometry2D.is_point_in_polygon(p, _outline):
			return false
	for p in _outline:
		if Geometry2D.is_point_in_polygon(p, shape):
			return false
	var core := _corners(origin, yaw, box)
	if _near(core, _middle, 8.0 if _arena else (2.6 if _loose else 3.2)) or _near(core, _stash, 1.3):
		return false
	for other in _avoid:
		if _biome == "undercity":
			break
		if _near(core, Vector2(other.at.x, other.at.z), float(other.radius) + 1.0):
			return false
	for door in _doors:
		if _near(core, door.position, 2.8):
			return false
		var steps := ceili((door.position as Vector2).distance_to(_middle))
		for i in steps:
			if _near(core, (door.position as Vector2).lerp(_middle, float(i) / steps), 1.0 if _loose else 1.3):
				return false
	for cell in EnvFloor.wet_cells:
		if _near(core, cell, 1.4):
			return false
	for bridge in EnvFloor.bridges_at:
		if _near(core, bridge, 2.6):
			return false
	var spaced := _corners(origin, yaw, box.grow(gap))
	for other in _taken:
		if not Geometry2D.intersect_polygons(spaced, other.shape).is_empty():
			return false
	return true

static func _near(shape: PackedVector2Array, p: Vector2, reach: float) -> bool:
	if Geometry2D.is_point_in_polygon(p, shape):
		return true
	for i in 4:
		if p.distance_to(Geometry2D.get_closest_point_to_segment(p, shape[i], shape[(i + 1) % 4])) < reach:
			return true
	return false

static func _place_wall(items: Array, any_wall: bool = false) -> bool:
	if items.is_empty():
		return false
	var box := _extent(items)
	var best := -INF
	var chosen := {}
	for i in _outline.size():
		var a: Vector2 = _outline[i]
		var b: Vector2 = _outline[(i + 1) % _outline.size()]
		var length := a.distance_to(b)
		if length < box.size.x + 0.6:
			continue
		var along := (b - a) / length
		var inward := EnvWalls.inward_of(a, b, _outline)
		# The south wall hides what stands against it, and tall furniture there hides the fight.
		if inward.y < -0.3 and not any_wall:
			continue
		var yaw := atan2(inward.x, inward.y)
		# Split the wall at its doors, then prefer the middle of each free stretch or a spot tucked into its corner.
		var cuts: Array[float] = [1.2 if along.y < -0.7 else 0.3]
		for gap in EnvWalls.gaps_on(a, b, _doors):
			cuts.append_array([float(gap.at) - 2.8, float(gap.at) + 2.8])
		cuts.append(length - (1.2 if along.y > 0.7 else 0.3))
		for k in range(0, cuts.size(), 2):
			var span: float = cuts[k + 1] - cuts[k]
			if span < box.size.x:
				continue
			var half := box.size.x * 0.5
			var options: Array = [[cuts[k] + span * 0.5, 1.0], [cuts[k] + half, 0.7], [cuts[k + 1] - half, 0.7]]
			if span > box.size.x * 3.0:
				options = [[cuts[k] + span * 0.27, 1.0], [cuts[k] + span * 0.73, 1.0], [cuts[k] + span * 0.5, 0.6]]
			var d: float = cuts[k] + half + 1.0
			while d < cuts[k + 1] - half:
				options.append([d, 0.0])
				d += 1.0
			for option in options:
				var score: float = option[1] + _rng.randf() * 0.6 + (0.9 if inward.y > 0.7 else 0.0)
				if score <= best:
					continue
				var origin: Vector2 = a + along * float(option[0]) + inward * (WALL_GAP - box.position.y)
				origin -= Vector2(cos(yaw), -sin(yaw)) * box.get_center().x
				if _clear_spot(origin, yaw, box, 0.05, 1.2 if any_wall else ({"undercity": 0.9, "clinic": 1.2}.get(_biome, 2.0))):
					best = score
					chosen = {"origin": origin, "yaw": yaw}
	if chosen.is_empty():
		return false
	# On a side wall the extinguisher goes on the end the camera can see.
	for item in items:
		if item.kind == "vault-extinguisher" and _world(Vector2.ZERO, chosen.yaw, Vector2(signf(item.at.x), 0.0)).y < -0.3:
			items = _mirrored(items)
			box = _extent(items)
			break
	_commit(items, chosen.origin, chosen.yaw, box)
	return true

static func _mirrored(items: Array) -> Array:
	var twin: Array = []
	for item in items:
		var copy: Dictionary = item.duplicate()
		copy.at.x = -copy.at.x
		copy.yaw = -copy.yaw
		twin.append(copy)
	return twin

## Sets a group on the open floor, mirrored across the middle when both sides have room.
static func _place_open(make: Callable, mirror: bool) -> bool:
	var flip: float = 1.0 if _rng.randf() < 0.5 else -1.0
	var flip_z: float = 1.0 if _rng.randf() < 0.5 else -1.0
	var offsets: Array[Vector2] = []
	for dx in [7.0, 6.0, 8.0, 5.0, 9.0]:
		for dz in ([4.5, 5.0, 4.0, 0.0] if _large else [4.0, 3.5, 0.0, 4.5, 5.5, 2.5]):
			offsets.append(Vector2(dx * flip, dz * flip_z))
			if dz > 0.0:
				offsets.append(Vector2(dx * flip, -dz * flip_z))
	for small in [false, true]:
		_small = small
		var items: Array = make.call()
		var box := _extent(items)
		var twin := _mirrored(items)
		var twin_box := _extent(twin)
		var lone := {}
		for off in offsets:
			for side in [1.0, -1.0]:
				var o := Vector2(off.x * side, off.y)
				var origin: Vector2 = _middle + o - box.get_center()
				if not mirror and not lone.is_empty():
					break
				if not _clear_spot(origin, 0.0, box, 2.4, 2.4):
					continue
				var twin_origin: Vector2 = _middle + Vector2(-o.x, o.y) - twin_box.get_center()
				if mirror and absf(o.x) * 2.0 > box.size.x + 1.8 and _clear_spot(twin_origin, 0.0, twin_box, 2.4, 2.4):
					_commit(items, origin, 0.0, box)
					_commit(twin, twin_origin, 0.0, twin_box)
					_rank = {"off": o, "items": items}
					_small = false
					return true
				if lone.is_empty():
					lone = {"origin": origin}
		if not lone.is_empty():
			_commit(items, lone.origin, 0.0, box)
			_small = false
			return true
	_small = false
	return false

static func _commit(items: Array, origin: Vector2, yaw: float, box: Rect2) -> void:
	_taken.append({"shape": _corners(origin, yaw, box)})
	for item in items:
		var at := _world(origin, yaw, item.at)
		var turn: float = yaw + float(item.yaw)
		var spot := Vector3(at.x, 0.0, at.y)
		var kind: String = item.kind
		if EnvBiome.FITTINGS.has(kind):
			var before := _solid.size()
			EnvBiome._place(_root, kind, spot, rad_to_deg(turn), EnvBiome.FITTINGS[kind], _solid, _biome)
			# Long furniture is covered by a chain of circles.
			var s := _size(kind)
			if s.x > s.y * 1.6 and _solid.size() > before:
				_solid.resize(before)
				var n := ceili(s.x / s.y)
				for i in n:
					var p := _world(at, turn, Vector2((i + 0.5) / n * s.x - s.x * 0.5, 0.0))
					_solid.append({"at": Vector3(p.x, 0.0, p.y), "radius": s.y * 0.55})
			continue
		var prop := {"kind": kind, "at": spot, "turn": turn, "group": _taken.size()}
		if kind == "vault-extinguisher":
			EnvBiome.mounts.append(prop)
			hazards.append(prop)
		elif kind in ["clinic-oxygen", "toxic-barrel", "explosive-barrel"]:
			hazards.append(prop)
		else:
			props.append(prop)

## Wall spots for extinguishers, beside the ends of doorways and in clear stretches.
static func _wall_mounts() -> void:
	for i in _outline.size():
		var a: Vector2 = _outline[i]
		var b: Vector2 = _outline[(i + 1) % _outline.size()]
		var length := a.distance_to(b)
		var along := (b - a) / length
		var inward := EnvWalls.inward_of(a, b, _outline)
		if inward.y < -0.3:
			continue
		var yaw := atan2(inward.x, inward.y)
		var options: Array[float] = []
		for gap in EnvWalls.gaps_on(a, b, _doors):
			options.append_array([float(gap.at) - 2.4, float(gap.at) + 2.4])
		options.append(length * 0.5)
		options.append_array([length * 0.25, length * 0.75])
		for d in options:
			if d < 1.0 or d > length - 1.0:
				continue
			var at := a + along * d
			var shape := _corners(at, yaw, Rect2(-0.8, 0.0, 1.6, 1.6))
			if _taken.any(func(o: Dictionary) -> bool: return not Geometry2D.intersect_polygons(shape, o.shape).is_empty()):
				continue
			if _doors.any(func(door: Dictionary) -> bool: return at.distance_to(door.position) < 2.2) or at.distance_to(_stash) < 1.5:
				continue
			# Hung on the wall face, which stands behind the floor border.
			var hang := at - inward * (EnvEdge.DEPTH - 0.27)
			EnvBiome.mounts.append({"kind": "vault-extinguisher-wall", "at": Vector3(hang.x, 0.0, hang.y), "turn": yaw})
