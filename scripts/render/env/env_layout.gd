extends RefCounted
## Arranges room props in planned groups: rows against walls,
## mirrored sets on the open floor, and small props tucked beside the furniture they belong to.

const Props := preload("res://scripts/render/test_prop_models.gd")
const Vault := preload("res://scripts/render/env/env_vault.gd")
const Path := preload("res://scripts/render/env/env_path.gd")
const SCALE := 1.15
const WALL_GAP := 0.12
## Half the width kept clear along a walkway over the sewage.
const WALKWAY := 0.75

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
## Challenge rooms are smaller arenas with no exit portal.
static var _trial := false
static var _loose := false
## How close to the middle a group may stand. Below zero keeps the usual distance.
static var _core := -1.0
static var _avoid: Array = []
static var _large := false
static var _spare := 1.0
## Centres of the groups placed so far. With `_spread` on, new groups look for emptier floor.
static var _hubs: Array[Vector2] = []
static var _spread := false
## With `_inward` on, free groups favour the middle of the room.
static var _inward := false
static var _open_pipes: Array = []

static func clear() -> void:
	props.clear()
	hazards.clear()

static func has(biome: String) -> bool:
	return biome in ["forge", "clinic", "vault", "undercity"] or Props.Later.FLOORS.has(biome)

static func build(root: Node3D, biome: String, outline: PackedVector2Array, doors: Array, solid: Array[Dictionary], seed_value: int, arena: bool = false, trial: bool = false) -> void:
	_trial = trial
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
	_spare = 1.0
	_hubs = []
	_spread = false
	_rng.seed = seed_value * 7919 + roundi(outline[0].x * 31.0 + outline.size() * 101.0) + 517
	var area := 0.0
	for i in outline.size():
		area += outline[i].cross(outline[(i + 1) % outline.size()]) * 0.5
	area = absf(area)
	_large = area > 500.0
	var walls: Array = []
	var open: Array = []
	var store: Callable = {"forge": _forge_store, "vault": _vault_store, "clinic": _clinic_store, "undercity": _crate_pile}.get(biome, _later_store)
	if arena:
		# Boss arenas keep their floor open, with supplies along the walls.
		_fill_arena()
		if biome == "undercity":
			_place_group(_barrel_pile)
		for i in (2 if biome == "forge" or trial else 3):
			_place_group(store)
		_fill_hazards()
		_finish()
		return
	if Props.Later.FLOORS.has(biome):
		_fill_later(area)
		_fill_hazards()
		_finish()
		return
	if biome == "vault":
		_fill_vault(area)
		_finish()
		return
	match biome:
		"forge":
			walls = [_forge_store]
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
	if biome == "forge":
		_fill_forge(area)
		_fill_hazards()
		_finish()
		return
	if biome == "undercity":
		_fill_sewer(area)
		_fill_hazards()
		_finish()
		return
	var placed: int = 1 if _place_group(lead) else 0
	if area > 300.0 and not open.is_empty() and _place_open(open[0], false):
		if budget > 3:
			budget -= 1
	for make in order:
		if placed >= budget:
			break
		if _place_group(make):
			placed += 1
	if biome == "clinic":
		if area > 340.0:
			_place_open(_supply_island, false)
		# Stacks of supply boxes fill the open floor. They go first, so the prop limit keeps them.
		var held: Array[Dictionary] = props.duplicate()
		props.clear()
		_spread = true
		_inward = true
		for i in clampi(roundi(area / 130.0), 2, 5):
			if not _place_free(_box_stack, 3.0, 2.4):
				_place_free(_box_stack, 1.8, 1.6)
		_inward = false
		_spread = false
		props.append_array(held)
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

# Later floors list their groups in themes/<id>.gd.

static func _groups() -> Dictionary:
	return Props.Later.FLOORS[_biome].GROUPS

static func _named(short: String) -> String:
	var ways := short.split("|")
	return "%s-%s" % [_biome, ways[_rng.randi_range(0, ways.size() - 1)]]

static func _later_groups(list: String) -> Array:
	return (_groups().get(list, []) as Array).map(func(g: Array) -> Callable: return _later_group.bind(g))

## Sets out a block of one kind of table: two rows of three now and then, else two rows of two or one row of four.
static func _place_block(short: String) -> bool:
	var kind := _named(short)
	var shapes: Array = [[2, 2], [4, 1]]
	if _rng.randf() < 0.35:
		shapes.push_front([3, 2])
	for shape in shapes:
		var items: Array = []
		for r in shape[1]:
			var row: Array = []
			for c in shape[0]:
				row.append_array([kind, 0.2])
			row.pop_back()
			items.append_array(_line(row, 0.2, r * (_size(kind).y + 0.4)))
		var make := func() -> Array: return items.duplicate(true)
		if _place_free(make, 1.6, 1.8, [0]) or _place_free(make, 1.2, 1.4, [0, 1]):
			return true
	return false

static func _later_group(group: Array) -> Array:
	var kinds: Array = (group[1 if _small else 0] as Array).map(func(k) -> Variant: return k if k is float else _named(k))
	var items := _line(kinds, 0.2)
	var box := _extent(items)
	if group.size() > 2:
		# Out on the floor the pieces line up through their middles.
		for item in items:
			item.at.y = box.get_center().y
	return _flip(items)

static func _later_store() -> Array:
	var big: Array = EnvFloor._shuffled(_groups().get("arena_store", _groups().store) if _arena else _groups().store, _rng)
	var little: Array = EnvFloor._shuffled(_groups().get("arena_small", _groups().small) if _arena else _groups().small, _rng)
	if _small:
		var small := _line([_named(big[0]), _named(little[0])], 0.15)
		if _arena and _biome == "transit":
			for item in small:
				item.yaw += _rng.randf_range(-0.08, 0.08)
		return _flip(small)
	var items := _line([_named(big[0]), _named(big[1]), _named(little[0])], 0.15)
	if _arena:
		if _biome == "transit":
			for item in items:
				item.yaw += _rng.randf_range(-0.08, 0.08)
		return items
	var front := _extent(items).end.y + 0.65
	items.append(_item(_named(big[2]), -0.7, front, PI))
	items.append(_item(_named(little[1]), 0.7, front))
	for item in items:
		item.yaw += _rng.randf_range(-0.1, 0.1)
	return _flip(items)

static func _fill_later(area: float) -> void:
	_spread = true
	for make in _later_groups("lead"):
		_place_group(make)
	# Tables and islands claim the open floor before the walls fill up.
	var open: Array = EnvFloor._shuffled(_later_groups("open"), _rng)
	# Blocks of furniture need the most floor, so they often get first pick.
	for i in open.size():
		if (open[i].get_bound_arguments()[0] as Array).size() > 3 and _rng.randf() < 0.3:
			open.push_front(open.pop_at(i))
	var most: int = clampi(roundi(area / 150.0), 1, 4)
	var placed := 0
	_inward = true
	for make in open:
		if placed >= most:
			break
		var group: Array = make.get_bound_arguments()[0]
		if group.size() > 3:
			if _place_block(group[0][0]):
				placed += 1
		elif _place_free(make, 2.2, 2.4, [0]) or _place_free(make, 1.6, 1.8, [0]):
			placed += 1
	_inward = false
	var walls: Array = EnvFloor._shuffled(_later_groups("walls"), _rng)
	var budget: int = clampi(roundi(area / 75.0), 3, 8)
	for make in walls:
		if budget <= 0:
			break
		if _place_group(make):
			budget -= 1
	var want: int = clampi(roundi(area / 40.0), 6, 16)
	for i in 6:
		if props.size() >= want:
			break
		if i % 2 == 0 and _place_free(_later_store, 1.8, 1.8):
			continue
		if not _place_group(_later_store):
			_small = true
			_place_wall(_later_store(), true)
			_small = false
	_spread = false

## Machinery along the walls of each arena, round the pillars and gates already there.
static func _fill_arena() -> void:
	for f in EnvBiome.fittings:
		var half: Vector2 = f.size * 0.5
		_taken.append({"shape": _corners(f.at, f.turn, Rect2(-half, f.size))})
		_hubs.append(f.at)
	# Room for the exit portal, which opens opposite the way in.
	for door in ([] if _trial else _doors):
		var back: Vector2 = -door.position
		var turn := atan2(float(door.dir.x), float(door.dir.y))
		_taken.append({"shape": _corners(back, turn, Rect2(-3.2, 0.0, 6.4, 5.0))})
	_spare = 0.4
	_spread = true
	if _trial and _biome != "vault":
		match _biome:
			"forge":
				for make in [_ingot_store, _weld_bay, _power_stack]:
					_small = true
					_place_wall(make.call(), true)
			"undercity":
				_place_group(_pipe_run)
				_place_group(_pipe_single)
			"clinic":
				_place_group(_equip_bay)
				_place_group(_cold_store)
			_:
				_small = true
				for i in 2:
					_place_wall(_later_store(), true)
				_small = false
				for make in EnvFloor._shuffled(_later_groups("walls" if _biome == "transit" else "arena"), _rng).slice(0, 2):
					_place_group(make)
		_small = false
		_spread = false
		_spare = 1.0
		return
	match _biome:
		"forge":
			_small = true
			for make in [_ingot_store, _weld_bay, _steel_store, _scrap_bay, _power_stack, _cargo_stack]:
				_place_wall(make.call(), true)
			_small = false
		"undercity":
			for make in [_pipe_pair, func() -> Array: return _line(["pipe-pump"]), _pipe_run, func() -> Array: return _line(["pipe-manifold"]), _pipe_pair]:
				_place_wall(make.call())
		"clinic":
			for make in [_pod_bay, _equip_bay, _pod_bay, _cold_store, _equip_bay]:
				_place_group(make)
		"vault":
			for i in 4:
				_place_bank()
			_on_mat("console", "vault-ups", "")
			_on_mat("cooler", "", "vault-battery")
	if Props.Later.FLOORS.has(_biome):
		_small = true
		for i in 3:
			_place_wall(_later_store(), true)
		_small = false
		for make in EnvFloor._shuffled(_later_groups("arena"), _rng):
			_place_group(make)
	_spread = false
	_spare = 1.0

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

## The Forge keeps stock along its walls, supplies beside its machines and a few stacks out on the floor.
static func _fill_forge(area: float) -> void:
	var want: int = clampi(roundi(area / 32.0), 10, 22)
	_spare = 0.5
	_spread = true
	var machines: Array = EnvBiome.fittings.duplicate()
	_avoid = holes
	for m in machines:
		_taken.append({"shape": _corners(m.at, m.turn, Rect2(-m.size * 0.5, m.size))})
		if m.kind == "furnace":
			_fuel_beside(m)
	_place_group(_forge_store)
	_place_group(_work_bay)
	var stacks := 0
	var most_stacks: int = clampi(roundi(area / 130.0), 2, 5)
	var heaps: Array = EnvFloor._shuffled([_cargo_stack, _steel_stack, _power_stack], _rng)
	# The crusher flooring stays clear.
	if EnvFloor.pad.has_area():
		_taken.append({"shape": _corners(Vector2.ZERO, 0.0, EnvFloor.pad.grow(-0.4))})
	# A ladle stands out on the floor.
	if area > 300.0:
		_place_free(_ladle_post, 2.4, 2.0, [0])
	# Claim the open floor before the walls fill up.
	for i in most_stacks / 2:
		if _place_free(heaps[i % heaps.size()], 2.0, 2.0):
			stacks += 1
	# Supplies stand at the ends of each machine line.
	var line: Array = machines.filter(func(o: Dictionary) -> bool: return o.kind == "press")
	if not line.is_empty():
		_beside_machines(line)
	if area > 300.0:
		_place_group(_stock_bay)
	for make in EnvFloor._shuffled([_lathe_bay, _control_bay], _rng).slice(0, 2 if area > 400.0 else 1):
		_place_group(make)
	var walls: Array = EnvFloor._shuffled([_drum_store, _ingot_store, _forge_store, _scrap_bay, _weld_bay, _steel_store, _power_stack], _rng)
	for i in 14:
		if props.size() >= want:
			break
		var done := false
		if stacks < most_stacks and i % 3 != 1:
			done = _place_free(heaps[stacks % heaps.size()], 1.8, 1.8)
			if done:
				stacks += 1
		if not done:
			done = _place_group(walls[i % walls.size()])
		if not done and stacks < most_stacks + 1:
			done = _place_free(_cargo_stack, 1.6, 1.6)
			if done:
				stacks += 1
		if not done:
			_small = true
			done = _place_wall(_forge_store(), true)
			_small = false
		if not done:
			break
	_spare = 1.0
	_spread = false

## A spot against a wall for one machine, with its back to that wall. Returns {at, yaw}, or nothing.
static func wall_spot(outline: PackedVector2Array, doors: Array, size: Vector3, rng: RandomNumberGenerator) -> Dictionary:
	_biome = "forge"
	_outline = outline
	_doors = doors
	_middle = EnvShapes.middle(outline)
	_stash = EnvShapes.stash(outline, doors, _middle)
	_taken = []
	for m in EnvBiome.fittings:
		_taken.append({"shape": _corners(m.at, m.turn, Rect2(-m.size * 0.5, m.size))})
	_arena = false
	_trial = false
	_avoid = holes
	_spare = 0.6
	_hubs = []
	_spread = false
	_rng.seed = rng.randi()
	var s := Vector2(size.x, size.z) * SCALE
	var box := Rect2(Vector2(-s.x * 0.5, 0.0), s)
	var spot: Dictionary = {}
	for loose in [false, true]:
		_loose = loose
		spot = _wall_choice(box, false, 1.4 if loose else 2.0, 3.0 if loose else 4.0)
		if not spot.is_empty():
			break
	if spot.is_empty() and not EnvFloor.tube_cells.is_empty():
		# A cramped room may stand its furnace over the lava tube.
		var held := EnvFloor.tube_cells
		EnvFloor.tube_cells = []
		_loose = true
		spot = _wall_choice(box, false, 1.4, 3.0)
		EnvFloor.tube_cells = held
	_loose = false
	_spare = 1.0
	_taken = []
	_avoid = []
	if spot.is_empty():
		return {}
	return {"at": _world(spot.origin, spot.yaw, box.get_center()), "yaw": spot.yaw}

## Fuel stands beside the furnace, against the same wall, and its mouth stays clear.
static func _fuel_beside(m: Dictionary) -> void:
	var front := Vector2(sin(m.turn), cos(m.turn))
	var side := Vector2(front.y, -front.x)
	var mouth := Rect2(Vector2(-m.size.x * 0.5 + 0.3, m.size.y * 0.5), Vector2(m.size.x - 0.6, 1.6))
	var ways: Array = EnvFloor._shuffled([1.0, -1.0], _rng)
	var done := false
	for small in [false, true]:
		_small = small
		var items: Array = _fuel_store()
		var ext := _extent(items)
		for way in ways:
			if done:
				break
			var at: Vector2 = m.at + side * way * (m.size.x * 0.5 + 0.6 + ext.size.x * 0.5) - front * (m.size.y * 0.5 - ext.size.y * 0.5)
			var origin: Vector2 = at - _world(Vector2.ZERO, m.turn, ext.get_center())
			if _clear_spot(origin, m.turn, ext, 0.05, 0.5):
				_commit(items, origin, m.turn, ext)
				done = true
	_small = false
	_taken.append({"shape": _corners(m.at, m.turn, mouth)})

## The vault keeps its walkway clear. Each rack stands in the middle of a 3x2 pad of vents and each desk or cooler on a mat.
static func _fill_vault(area: float) -> void:
	var aisles: int = 4 if _large else (2 if area > 400.0 else (1 if area > 300.0 else 0))
	var made := _place_aisles(aisles)
	var banks: int = maxi(clampi(roundi(area / 150.0), 2, 5) - made, 1)
	var desks: int = 2 if _large else 1
	for i in banks:
		if i == 1:
			_place_desk()
			desks -= 1
		if _place_bank():
			made += 1
	if made == 0:
		_place_bank(true)
	for i in desks:
		_place_desk()
	if not _on_mat("cooler", "", "vault-ups"):
		_on_mat("cooler", "", "")
	# Stacks of supplies out on the open floor go first, so the prop limit keeps them.
	var held: Array[Dictionary] = props.duplicate()
	props.clear()
	_spread = true
	_inward = true
	for i in clampi(roundi(area / 140.0), 2, 5):
		if not _place_free(_vault_stack, 2.4, 2.0):
			_place_free(_vault_stack, 1.6, 1.4)
	_inward = false
	_place_group(_vault_store)
	for i in (3 if _large else 2):
		if props.size() + held.size() >= 18:
			break
		_place_group(_vault_spares)
	_spread = false
	props.append_array(held)
	if props.size() < 4:
		_small = true
		_place_wall(_vault_store(), true)
		_small = false

static func _place_desk() -> void:
	if not _on_mat("console", "vault-cart", "vault-case") and not _on_mat("console", "", "vault-case"):
		_on_mat("console", "", "")

static func _on_mat(kind: String, left: String, right: String) -> bool:
	var items := _station(kind, left, right)
	return _on_wall_pad(items, 2, Vault.MAT) or _on_wall_pad(items, 2, Vault.MAT, true)

## A single bank of racks in the middle of a pad near a wall, facing into the room.
static func _place_bank(anywhere: bool = false) -> bool:
	var spots: Array = []
	for turn in [0.0, PI * 0.5, -PI * 0.5]:
		var span := Vector2i(3, 2) if turn == 0.0 else Vector2i(2, 3)
		var front := Vector2(sin(turn), cos(turn)).round()
		for x in Vault.count.x - span.x + 1:
			for y in Vault.count.y - span.y + 1:
				var pad := Rect2i(Vector2i(x, y), span)
				if not Vault.is_open(pad):
					continue
				var c: Vector2 = Vault.rect(pad).get_center()
				var back := 0.0
				while back < 6.0 and Geometry2D.is_point_in_polygon(c - front * (2.5 + back), _outline):
					back += 1.0
				if not anywhere:
					if turn != 0.0 and (c - _middle).dot(front) > -2.0:
						continue
					if back >= 6.0 or not Geometry2D.is_point_in_polygon(c + front * 4.5, _outline):
						continue
				var score := _room_around(c) * 0.4 - back * 0.3 + _rng.randf() * 1.5 + (1.0 if turn == 0.0 else 0.0)
				spots.append({"pad": pad, "c": c, "turn": turn, "score": score})
	spots.sort_custom(func(a, b): return a.score > b.score)
	for size in ([2] if anywhere else [3 if _rng.randf() < 0.6 else 4, 3, 2]):
		var items := _bank(size)
		_beside(items, "vault-extinguisher", 1.0, 0.12)
		if size > 2 and _rng.randf() < 0.6:
			_beside(items, _pick(["vault-ups", "vault-cart"]), -1.0, 0.15)
		for item in items:
			item.at.y = 0.0
		items = _flip(items)
		var twin := _mirrored(items)
		var end: float = signf(items.filter(func(i): return i.kind == "vault-extinguisher")[0].at.x)
		for loose in [false, true]:
			for spot in spots:
				if not loose and not Vault.is_open(spot.pad, 1):
					continue
				# On its side the extinguisher goes on the end the camera can see.
				var set: Array = twin if _world(Vector2.ZERO, spot.turn, Vector2(end, 0.0)).y < -0.3 else items
				var box := _extent(set)
				_loose = loose
				var ok := _clear_spot(spot.c, spot.turn, box, 0.6 if anywhere else 1.0, 1.6 if loose else 2.0)
				_loose = false
				if not ok:
					continue
				_commit(set, spot.c, spot.turn, box)
				Vault.claim(spot.pad, Vault.VENT)
				return true
	return false

## Racks out on the floor, each in the middle of its own pad. Mirrored pairs first.
static func _place_aisles(want: int) -> int:
	if want <= 0:
		return 0
	var pads: Array[Rect2i] = []
	for x in Vault.count.x - 2:
		for y in Vault.count.y - 1:
			var pad := Rect2i(x, y, 3, 2)
			var off: Vector2 = Vault.rect(pad).get_center() - _middle
			if Vault.is_open(pad, 0) and absf(off.x) < 12.0 and absf(off.y) < 8.0:
				pads.append(pad)
	var aim := Vector2(_rng.randf_range(6.5, 8.0), _rng.randf_range(3.5, 5.5))
	var score: Dictionary = {}
	var lean := Vector2(1.0 if _rng.randf() < 0.5 else -1.0, 1.0 if _rng.randf() < 0.5 else -1.0)
	for pad in pads:
		var off: Vector2 = Vault.rect(pad).get_center() - _middle
		score[pad] = off.abs().distance_to(aim) + (0.0 if off.dot(lean) > 0.0 else 0.5)
	pads.sort_custom(func(a: Rect2i, b: Rect2i) -> bool: return score[a] < score[b])
	var made := 0
	for small in [false, true]:
		_small = small
		if small and made > 0:
			break
		var items := _rack_aisle()
		var twin := _mirrored(items)
		var box := _extent(items)
		var twin_box := _extent(twin)
		for pairs in [true, false]:
			for pad in pads:
				if made >= want:
					break
				if not _aisle_fits(pad, box):
					continue
				if pairs:
					if made + 2 > want:
						break
					var c: Vector2 = Vault.rect(pad).get_center()
					var other: Rect2i = Vault.pad_near(Vector2(_middle.x * 2.0 - c.x, c.y), 0.0, 3, 2)
					if pad.grow(1).intersects(other) or not _aisle_fits(other, twin_box):
						continue
					_commit(twin, Vault.rect(other).get_center(), 0.0, twin_box)
					Vault.claim(other, Vault.VENT)
					made += 1
				_commit(items, Vault.rect(pad).get_center(), 0.0, box)
				Vault.claim(pad, Vault.VENT)
				made += 1
	_small = false
	return made

static func _aisle_fits(pad: Rect2i, box: Rect2) -> bool:
	if not Vault.is_open(pad, 0 if _small else 1):
		return false
	var c: Vector2 = Vault.rect(pad).get_center()
	# Keep some plain floor between the pad and the walls.
	var room: Rect2 = Vault.rect(pad).grow(0.5 if _small else 1.5)
	for p in [room.position, room.end, Vector2(room.position.x, room.end.y), Vector2(room.end.x, room.position.y)]:
		if not Geometry2D.is_point_in_polygon(p, _outline):
			return false
	_loose = true
	var ok := _clear_spot(c, 0.0, box, 2.0, 2.0)
	_loose = false
	return ok

## Stands a group against a straight wall, centred along a pad of tiles that starts at that wall.
## Facing the camera the pad runs two deep, so the furniture does not hide it.
static func _on_wall_pad(items: Array, wide: int, tile: int, tight: bool = false) -> bool:
	var box := _extent(items)
	var best := -INF
	var chosen := {}
	for i in _outline.size():
		var a: Vector2 = _outline[i]
		var b: Vector2 = _outline[(i + 1) % _outline.size()]
		var inward := EnvWalls.inward_of(a, b, _outline)
		if inward.y < -0.3 or (absf(inward.x) > 0.1 and absf(inward.y) > 0.1):
			continue
		var yaw := atan2(inward.x, inward.y)
		var deep: int = 2 if inward.y > 0.7 and not tight else 1
		var along := (b - a).normalized()
		var length := a.distance_to(b)
		var d := 1.0
		while d < length - 1.0:
			var wall := a + along * d
			d += 1.0
			var pad: Rect2i = Vault.pad_near(wall + inward * (deep * Vault.TILE * 0.5 + 0.1), yaw, wide, deep)
			# Slide the pad back until it touches the wall.
			var step := Vector2i(inward.round())
			var back := pad
			back.position -= step
			while _inside(Vault.rect(back)):
				pad = back
				back.position -= step
			if not Vault.is_open(pad) or Vault.touches(pad, tile):
				continue
			var c: Vector2 = Vault.rect(pad).get_center()
			var foot: Vector2 = c - inward * (c - a).dot(inward)
			var origin: Vector2 = foot + inward * (WALL_GAP - box.position.y)
			var score := _rng.randf() + (0.8 if inward.y > 0.7 else 0.0) + _room_around(foot) * 0.25
			if score <= best:
				continue
			_loose = tight
			var ok := _clear_spot(origin, yaw, box, 0.05, 1.2 if _loose else 1.6)
			_loose = false
			if not ok:
				continue
			best = score
			chosen = {"origin": origin, "yaw": yaw, "pad": pad}
	if chosen.is_empty():
		return false
	var pad: Rect2i = chosen.pad
	Vault.claim(pad, tile)
	# Carry the pad over any half tiles between it and the wall.
	var behind := pad
	behind.position -= Vector2i(Vector2(sin(chosen.yaw), cos(chosen.yaw)).round())
	for x in range(behind.position.x, behind.end.x):
		for y in range(behind.position.y, behind.end.y):
			if not Vault.whole.has(Vector2i(x, y)):
				Vault.laid[Vector2i(x, y)] = tile
	_commit(items, chosen.origin, chosen.yaw, box)
	return true

static func _inside(r: Rect2) -> bool:
	var q := r.grow(-0.1)
	for p in [q.position, q.end, Vector2(q.position.x, q.end.y), Vector2(q.end.x, q.position.y)]:
		if not Geometry2D.is_point_in_polygon(p, _outline):
			return false
	return true

## How far `at` is from the nearest group already placed.
static func _room_around(at: Vector2) -> float:
	var near := 12.0
	for hub in _hubs:
		near = minf(near, at.distance_to(hub))
	return near

## Puts a small supply group off one end or side of a line of machines.
static func _beside_machines(line: Array) -> bool:
	var box := Rect2()
	for i in line.size():
		var m: Dictionary = line[i]
		var s: Vector2 = m.size if absf(sin(m.turn)) < 0.7 else Vector2(m.size.y, m.size.x)
		var r := Rect2(m.at - s * 0.5, s)
		box = r if i == 0 else box.merge(r)
	var make: Callable = _ingot_store
	if EnvFloor.pad.has_area():
		box = EnvFloor.pad.grow(-0.3)
	var c := box.get_center()
	# Ends of the line first, then its long sides.
	var ways: Array = [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT] if box.size.y > box.size.x else [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]
	ways = EnvFloor._shuffled(ways.slice(0, 2), _rng) + EnvFloor._shuffled(ways.slice(2), _rng)
	for small in [false, true]:
		_small = small
		var items: Array = make.call()
		var ext := _extent(items)
		for way in ways:
			var yaw := atan2(way.x, way.y)
			var reach: float = absf(way.x) * box.size.x * 0.5 + absf(way.y) * box.size.y * 0.5
			for slide in [0.0, 1.5, -1.5]:
				var at: Vector2 = c + way * (reach + 0.7 + ext.size.y * 0.5) + Vector2(way.y, way.x) * slide
				var origin: Vector2 = at - _world(Vector2.ZERO, yaw, ext.get_center())
				if _clear_spot(origin, yaw, ext, 1.3, 0.6):
					_commit(items, origin, yaw, ext)
					_small = false
					return true
	_small = false
	return false

## Sets a group square to the room on free floor away from the walls.
static func _place_free(make: Callable, margin: float, gap: float, turns: Array = [0, 1, 2, 3]) -> bool:
	var bounds := Rect2(_outline[0], Vector2.ZERO)
	for p in _outline:
		bounds = bounds.expand(p)
	var spots: Array = []
	for x in range(ceili(bounds.position.x + margin), floori(bounds.end.x - margin) + 1):
		for y in range(ceili(bounds.position.y + margin), floori(bounds.end.y - margin) + 1):
			if Geometry2D.is_point_in_polygon(Vector2(x, y), _outline):
				spots.append(Vector2(x, y))
	spots = EnvFloor._shuffled(spots, _rng).slice(0, 120)
	if _spread:
		var score: Dictionary = {}
		for at in spots:
			score[at] = _room_around(at) + _rng.randf() * 3.0
			if _inward:
				score[at] += minf(EnvShapes.wall_distance(_outline, at), 7.0) * 1.5 - absf((at as Vector2).distance_to(_middle) - 6.0) * 0.6
		spots.sort_custom(func(a: Vector2, b: Vector2) -> bool: return score[a] > score[b])
	var order: Array = EnvFloor._shuffled(turns, _rng)
	for small in [false, true]:
		_small = small
		var items: Array = make.call()
		var box := _extent(items)
		_loose = true
		for at in spots:
			for q in order.slice(0, 2):
				var yaw: float = q * PI * 0.5
				var origin: Vector2 = at - _world(Vector2.ZERO, yaw, box.get_center())
				if _clear_spot(origin, yaw, box, margin, gap):
					_commit(items, origin, yaw, box)
					_loose = false
					_small = false
					return true
		_loose = false
	_small = false
	return false

## The sewer is crowded with pipes along the walls and out on the floor, and clusters of crates anywhere.
static func _fill_sewer(area: float) -> void:
	var pipes: int = clampi(roundi(area / 110.0), 3, 6)
	var crates: int = clampi(roundi(area / 35.0), 9, 16)
	var laid := 0
	_light_middle(area)
	_open_pipes = EnvFloor._shuffled(["pipe-bend", "pipe-riser", "pipe-manifold", "pipe-pump"], _rng)
	if _place_group(_pipe_run):
		laid += 1
	var free_pipes: int = 1 if area < 380.0 else (2 if area < 600.0 else 3)
	if _place_free_pipe():
		laid += 1
		free_pipes -= 1
	# Every barrel has crates beside it.
	_scatter(_barrel_pile)
	if free_pipes > 0 and _place_free_pipe():
		laid += 1
		free_pipes -= 1
	else:
		var held := _solid.size()
		if _place_group(_pipe_pair):
			laid += maxi(1, (_solid.size() - held) / 4)
	_scatter(_crate_pile)
	if area > 300.0:
		_place_open(_manhole, false)
	if free_pipes > 0 and _place_free_pipe():
		laid += 1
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
			elif _place_free_pipe():
				laid += 1
			else:
				no_pipe = true
		elif not _scatter(_crate_pile):
			no_crate = true
	if _rng.randf() < 0.6:
		_place_wall(_line(["valve"]))
	_small = false

## Squatters' burn barrels near the middle, out of reach of the wall torches.
## Rewards land in the middle itself, so they stand just off it.
static func _light_middle(area: float) -> void:
	var bounds := Rect2(_outline[0], Vector2.ZERO)
	for p in _outline:
		bounds = bounds.expand(p)
	var spots: Array[Vector2] = []
	var score: Dictionary = {}
	var x := bounds.position.x + 2.0
	while x <= bounds.end.x - 2.0:
		var y := bounds.position.y + 2.0
		while y <= bounds.end.y - 2.0:
			var at := Vector2(x, y)
			if Geometry2D.is_point_in_polygon(at, _outline):
				spots.append(at)
				score[at] = at.distance_to(_middle) - minf(EnvShapes.wall_distance(_outline, at), 6.0) * 1.2 + _rng.randf() * 1.5
			y += 1.0
		x += 1.0
	spots.sort_custom(func(a: Vector2, b: Vector2) -> bool: return score[a] < score[b])
	var want: int = 1 if area < 420.0 else 2
	var lit: Array[Vector2] = []
	_loose = true
	for tries in [[1.8, 1.8], [1.4, 1.2]]:
		_core = tries[0]
		for at in spots:
			if lit.size() >= want:
				break
			if lit.any(func(o: Vector2) -> bool: return o.distance_to(at) < 8.0):
				continue
			var items := [_item("firebarrel", 0.0, 0.0, _rng.randf_range(-0.6, 0.6))]
			var box := Rect2(-0.7, -0.7, 1.4, 1.4)
			if _clear_spot(at, 0.0, box, tries[1], 1.0):
				_commit(items, at, 0.0, box)
				lit.append(at)
		if not lit.is_empty():
			break
	_core = -1.0
	_loose = false

## A pipe that rises out of the open floor and dives back into it.
static func _place_free_pipe() -> bool:
	var kind: String = _open_pipes.pop_front()
	_open_pipes.append(kind)
	# Only the bend looks right from behind.
	var turns: Array = [0, 1, 2, 3] if kind == "pipe-bend" else [0, 0, 1, 3]
	var make := func() -> Array: return [_item("pipe-riser" if _small else kind, 0.0, 0.0)]
	return _place_free(make, 2.0, 1.8, turns) or _place_free(make, 1.4, 1.3, turns)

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
	var s: Vector3 = EnvBiome.FITTINGS[kind] if EnvBiome.FITTINGS.has(kind) else Props.Later.FITTINGS[kind] if Props.Later.FITTINGS.has(kind) else Props.info(kind)["solid"]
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

## One bank of racks centred on the origin.
static func _bank(count: int) -> Array:
	var items := _line(_racks(count), 0.04)
	for item in items:
		item.at.y = 0.0
	return items

static func _rack_aisle() -> Array:
	var count := 3 if _small or _rng.randf() < 0.6 else 4
	var items := _bank(count)
	var half := _size("row").y * 0.5 + 0.05
	# A second bank back to back with the first.
	for item in items:
		item.at.y = half
	for item in _bank(count):
		item.at = Vector2(-item.at.x, -half)
		item.yaw = PI
		items.append(item)
	_beside(items, "vault-extinguisher", 1.0, 0.12)
	if not _small:
		_beside(items, _pick(["vault-ups", "vault-case"]), -1.0, 0.2)
	for item in items:
		if not EnvBiome.FITTINGS.has(item.kind):
			item.at.y = half
	return _flip(items)

## A group centred on its machine, with small props at either end.
static func _station(kind: String, left: String, right: String) -> Array:
	var items: Array = [_item(kind, 0.0, 0.0)]
	var edge := _size(kind).x * 0.5
	for pair in [[left, -1.0], [right, 1.0]]:
		if pair[0] != "":
			var s := _size(pair[0])
			items.append(_item(pair[0], pair[1] * (edge + 0.2 + s.x * 0.5), (s.y - _size(kind).y) * 0.5))
	return _flip(items)

static func _vault_store() -> Array:
	if _small:
		return _flip(_line(["vault-cases", "vault-case"], 0.12))
	var items := _line(["vault-cases", "vault-case", "vault-case"], 0.12)
	items.append(_item("vault-ups", -0.9, 1.35))
	items.append(_item("vault-case", 0.15, 1.2))
	return _flip(items)

## Deliveries and spare parts stacked out on the open floor.
static func _vault_stack() -> Array:
	var big: Array = EnvFloor._shuffled(["vault-boxes", "vault-blades", "vault-flight", "vault-battery", "vault-cases"], _rng)
	var items := _line([big[0], big[1]], 0.15)
	if not _small:
		items.append(_item(big[2], -0.55, 1.6, PI))
		items.append(_item(_pick(["vault-case", "vault-drives", "vault-ups"]), 0.8, 1.55))
	for item in items:
		item.yaw += _rng.randf_range(-0.1, 0.1)
	return _flip(items)

static func _vault_spares() -> Array:
	var kinds: Array = EnvFloor._shuffled(["vault-boxes", "vault-blades", "vault-flight", "vault-battery", "vault-drives"], _rng)
	return _line(kinds.slice(0, 2 if _small else 3), 0.15)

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

## Medical supplies stacked out on the open floor.
static func _box_stack() -> Array:
	var big: Array = ["clinic-boxes", "clinic-totes", "clinic-cold"]
	var items := _line([_pick(big), _pick(["clinic-box", "clinic-box", "clinic-cases", "clinic-totes"])], 0.15)
	if not _small:
		items.append(_item(_pick(["clinic-box", "clinic-totes", "clinic-boxes"]), -0.45, 1.5, PI))
		items.append(_item(_pick(["clinic-box", "clinic-case", "clinic-bin"]), 0.75, 1.45))
		if _rng.randf() < 0.4:
			_beside(items, "clinic-box", -1.0, 0.15)
	for item in items:
		item.yaw += _rng.randf_range(-0.12, 0.12)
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
	# Only the first store holds the crate that always pays out.
	var rare: bool = not props.any(func(p: Dictionary) -> bool: return p.kind == "boxes-c")
	var items := _line(["boxes-b", "boxes-c" if rare else "forge-cargo", "boxes-a"], 0.15)
	for item in items:
		item.yaw = _rng.randf_range(-0.1, 0.1)
	items.append(_item("oil-barrel", -0.8, 1.6))
	if not _arena:
		items.append(_item("boxes-a", 0.4, 1.6, 0.15))
	_beside(items, "explosive-barrel", 1.0, 0.3)
	return _flip(items)

static func _work_bay() -> Array:
	if _small:
		return _flip(_line(["bench", "forge-toolbox"], 0.2))
	return _flip(_line(["forge-scrap", "bench", "forge-toolbox", "boxes-a"], 0.15))

static func _stock_bay() -> Array:
	if _small:
		return _flip(_line(["stock", "boxes-b"], 0.2))
	var items := _line(["stock", "stock"] if _large else ["stock", "forge-cargo"], 0.15)
	_beside(items, "boxes-b", 1.0, 0.2)
	items.append(_item("forge-ingots", -0.6, 1.7))
	return _flip(items)

static func _ingot_store() -> Array:
	if _small:
		return _line(["forge-ingots", "forge-ingots"], 0.15)
	var items := _line(["forge-ingots", "forge-ingots", "forge-cargo"], 0.15)
	items.append(_item("forge-ingots", -0.7, 1.65))
	return _flip(items)

static func _scrap_bay() -> Array:
	if _small:
		return _flip(_line(["forge-scrap", "oil-barrel"], 0.2))
	return _flip(_line(["forge-scrap", "forge-scrap", 0.1, "oil-barrel", "oil-barrel"], 0.15))

static func _ladle_post() -> Array:
	if _small:
		return _line(["ladle"])
	return _flip(_line(["ladle", 0.3, "forge-ingots"], 0.2))

static func _lathe_bay() -> Array:
	if _small:
		return _line(["lathe"])
	return _flip(_line(["lathe", "forge-scrap", "forge-toolbox"], 0.2))

static func _control_bay() -> Array:
	if _small:
		return _line(["control"])
	return _flip(_line(["control", "forge-generator"], 0.25))

static func _weld_bay() -> Array:
	if _small:
		return _flip(_line(["forge-gas", "forge-welder"], 0.15))
	return _flip(_line(["forge-gas", "forge-welder", 0.1, "forge-beams"], 0.15))

static func _steel_store() -> Array:
	if _small:
		return _flip(_line(["forge-coil", "forge-coil"], 0.15))
	var items := _line(["forge-beams", "forge-coil", "forge-coil"], 0.15)
	items.append(_item("forge-ingots", -1.2, 1.7))
	return _flip(items)

static func _steel_stack() -> Array:
	if _small:
		return _flip(_line(["forge-coil", "forge-ingots"], 0.15))
	var items := _line(["forge-beams", "forge-coil"], 0.15)
	items.append(_item("forge-beams", -0.6, 1.65, PI))
	items.append(_item(_pick(["forge-coil", "forge-ingots"]), 1.1, 1.75))
	return _flip(items)

static func _power_stack() -> Array:
	if _small:
		return _flip(_line(["forge-generator", "forge-welder"], 0.15))
	var items := _line(["forge-generator", "forge-gas", "forge-welder"], 0.15)
	items.append(_item(_pick(["forge-toolbox", "forge-drums"]), -0.4, 1.6, PI))
	return _flip(items)

static func _fuel_store() -> Array:
	if _small:
		return _line(["forge-drums", "explosive-barrel"], 0.2)
	return _flip(_line(["forge-drums", "oil-barrel", "explosive-barrel", "forge-scrap"], 0.2))

## Crates stacked back to back on the open floor.
static func _cargo_stack() -> Array:
	if _small:
		return _flip(_line(["forge-cargo", "boxes-b"], 0.15))
	var items := _line(["forge-cargo", "boxes-b"], 0.15)
	items.append(_item(_pick(["forge-ingots", "forge-drums", "boxes-a"]), -0.5, 1.6, PI))
	items.append(_item(_pick(["oil-barrel", "boxes-a"]), 0.85, 1.55))
	return _flip(items)

static func _drum_store() -> Array:
	if _small:
		return _flip(_line(["oil-barrel", "oil-barrel", "explosive-barrel"], 0.15))
	var items := _line(["forge-drums", "oil-barrel", "oil-barrel"] if not _arena else ["oil-barrel", "oil-barrel", 0.2, "boxes-a"], 0.2)
	items.append(_item("oil-barrel", -0.5, 1.5))
	items.append(_item("explosive-barrel", 0.5, 1.55))
	return _flip(items)

static func _hazard_post() -> Array:
	if Props.Later.FLOORS.has(_biome):
		var h := _named(_groups().hazard)
		return _line([h, h], 0.2)
	match _biome:
		"forge":
			return _line(["explosive-barrel", "explosive-barrel"], 0.2)
		"vault":
			return []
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
	if _near(core, _middle, (6.5 if _trial else 8.0) if _arena else (_core if _core >= 0.0 else (2.6 if _loose else 3.2))) or _near(core, _stash, 1.3):
		return false
	for other in _avoid:
		if _biome == "undercity":
			break
		if _near(core, Vector2(other.at.x, other.at.z), float(other.radius) + _spare):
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
	for cell in EnvFloor.tube_cells:
		if _near(core, cell, 0.6):
			return false
	for bridge in EnvFloor.bridges_at:
		if _near(core, bridge, 2.6):
			return false
	if not EnvFloor.walkways.is_empty():
		var centre: Vector2 = (core[0] + core[2]) * 0.5
		var span: float = box.size.length() * 0.5 + WALKWAY
		for point in EnvFloor.walkways:
			if point.distance_squared_to(centre) < span * span and _near(core, point, WALKWAY):
				return false
	if _biome == "vault" and not _arena and Vault.count != Vector2i.ZERO:
		var low := _world(origin, yaw, box.position)
		var area := Rect2(low, Vector2.ZERO)
		for p in core:
			area = area.expand(p)
		var from: Vector2i = Vault.cell_at(area.position)
		var to: Vector2i = Vault.cell_at(area.end)
		for x in range(from.x, to.x + 1):
			for y in range(from.y, to.y + 1):
				if Vault.laid.has(Vector2i(x, y)):
					return false
	if Path.active():
		var area := Rect2(core[0], Vector2.ZERO)
		for p in core:
			area = area.expand(p)
		if Path.touches(area, 0.25):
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
	var gap: float = 1.2 if any_wall else ({"undercity": 0.9, "clinic": 1.2, "forge": 1.2 if _arena else 1.5}.get(_biome, 1.3 if Props.Later.FLOORS.has(_biome) else 2.0))
	var chosen := _wall_choice(box, any_wall, gap)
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

## The best free spot along the walls for `box`, as {origin, yaw}. `ahead` keeps that much floor open in front.
static func _wall_choice(box: Rect2, any_wall: bool, spacing: float, ahead: float = 0.0) -> Dictionary:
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
				if _spread and not _hubs.is_empty():
					score = score * 0.5 + _room_around(a + along * float(option[0])) * 0.3
				if score <= best:
					continue
				var origin: Vector2 = a + along * float(option[0]) + inward * (WALL_GAP - box.position.y)
				origin -= Vector2(cos(yaw), -sin(yaw)) * box.get_center().x
				if ahead > 0.0 and not Array(_corners(origin, yaw, box.grow_side(SIDE_BOTTOM, ahead))).all(func(p: Vector2) -> bool: return Geometry2D.is_point_in_polygon(p, _outline)):
					continue
				if _clear_spot(origin, yaw, box, 0.05, spacing):
					best = score
					chosen = {"origin": origin, "yaw": yaw}
	return chosen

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
	_hubs.append(_world(origin, yaw, box.get_center()))
	for item in items:
		var at := _world(origin, yaw, item.at)
		var turn: float = yaw + float(item.yaw)
		var spot := Vector3(at.x, 0.0, at.y)
		var kind: String = item.kind
		if EnvBiome.FITTINGS.has(kind) or Props.Later.FITTINGS.has(kind):
			var before := _solid.size()
			EnvBiome._place(_root, kind, spot, rad_to_deg(turn), EnvBiome.FITTINGS.get(kind, Vector3.ONE), _solid, _biome)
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
		elif kind in ["clinic-oxygen", "toxic-barrel", "explosive-barrel"] or Props.Later.PROPS.get(kind, {}).get("blast", false):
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
