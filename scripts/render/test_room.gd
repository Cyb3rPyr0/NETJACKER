extends Node3D
## 3D floor host. The lounge starts the run. One room is built at a time.

const FloorGeneratorScript := preload("res://scripts/floor/floor_generator.gd")
const PickupScript := preload("res://scripts/render/test_pickup.gd")
const BreakableScript := preload("res://scripts/render/test_breakable.gd")
const SlickScript := preload("res://scripts/render/test_slick.gd")
const StandScript := preload("res://scripts/render/test_stand.gd")
const PauseScript := preload("res://scripts/render/test_pause.gd")
const SPIDER_SCENE: PackedScene = preload("res://scenes/render/test_spider.tscn")
const DRONE_SCENE: PackedScene = preload("res://scenes/render/test_drone.tscn")
const REWARDS: RoomClearRewards = preload("res://data/rewards/room_clear.tres")
const POOL: ItemPool = preload("res://data/items/floor_1_item_pool.tres")
const STOCK: ShopStock = preload("res://data/shops/floor_1_shop.tres")
const ENEMY_DROPS: DropTable = preload("res://data/drops/enemy_basic.tres")
const BREAK_DROPS: DropTable = preload("res://data/drops/breakable_basic.tres")
const PISTOL: Resource = preload("res://data/weapons/pistol.tres")
const HEART_ICON: Texture2D = preload("res://assets/sprites/heart.png")
const GUN_ICON: Texture2D = preload("res://assets/sprites/pistol.png")
const DOOR_DIRS: Array[Vector2i] = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
const SPIDER_COUNT: int = 3
const DRONE_COUNT: int = 2
const TAKE_RANGE: float = 1.8

var _player: Node3D
var _layout: Resource
var _cell: Vector2i = Vector2i.ZERO
var _doors: Array = []
var _locked: bool = false
var _grace: float = 0.0
var _cleared: Dictionary = {}
var _run_seed: int = 0
var _enemies: Array[Node3D] = []
var _in_lounge: bool = true
var _visited: Dictionary = {}
var _kinds: Dictionary = {}
var _state: Dictionary = {}
var _content: Array[Node] = []
var _stands: Array[Dictionary] = []
var _death_left: float = -1.0
var _pause: CanvasLayer
var _prompt_left: float = 0.0

func _ready() -> void:
	var hud: CanvasLayer = $Hud
	hud.bind($Player, $Player/Weapon)
	_player = $Player
	_player.died.connect(_on_died)
	_pause = PauseScript.new()
	_pause.name = "Pause"
	add_child(_pause)
	_pause.lounge_requested.connect(_enter_lounge)
	_enter_lounge()

func _enter_lounge() -> void:
	_save_room()
	_in_lounge = true
	_death_left = -1.0
	_locked = false
	_layout = null
	_state.clear()
	_cleared.clear()
	_visited.clear()
	_kinds.clear()
	Run.reset()
	_player.call("revive")
	$Player/Weapon.call("set_weapon", PISTOL)
	_pause.set("in_lounge", true)
	_build_lounge()

func _build_lounge() -> void:
	_wipe_content()
	EnvRoom.clear(self)
	_clear_enemies()
	_doors.clear()
	_grace = 0.45
	var outline: PackedVector2Array = EnvRoom.rectangle(16.0, 12.0)
	var doors: Array = [{"position": Vector2(0, -6), "width": 2.3, "dir": Vector2i(0, -1)}]
	var built: Dictionary = EnvRoom.build(self, outline, doors, _player.global_position, 3)
	for item in built.doors:
		item.open = 0.0
		_doors.append(item)
	_player.global_position = Vector3(0, 0, 2.2)
	$Hud.set_room("LOUNGE")
	$Hud.set_minimap([], {}, Vector2i.ZERO, [], false)
	$Hud.show_prompt("WALK NORTH TO START")

func _start_floor() -> void:
	_in_lounge = false
	_pause.set("in_lounge", false)
	_run_seed = int(Time.get_unix_time_from_system())
	Run.set_run_seed(_run_seed)
	var rng := RandomNumberGenerator.new()
	rng.seed = _run_seed
	_layout = FloorGeneratorScript.generate(rng)
	_cell = _layout.start_cell
	_kinds.clear()
	var cells: Array = _layout.cells
	var kinds: Array = _layout.room_kinds
	for i in range(cells.size()):
		_kinds[cells[i]] = str(kinds[i]) if i < kinds.size() else "combat"
	_enter_room(Vector2i(0, 1))

func _enter_room(from_dir: Vector2i) -> void:
	_save_room()
	_wipe_content()
	EnvRoom.clear(self)
	_doors.clear()
	_grace = 0.45
	var spec: Dictionary = _room_spec(_cell)
	var built: Dictionary = EnvRoom.build(self, spec.outline, spec.doors, _player.global_position, int(spec.seed))
	for item in built.doors:
		item.open = 0.0
		_doors.append(item)
	var entry: Dictionary = _door_for(from_dir)
	if entry.is_empty():
		_player.global_position = Vector3(0, 0, 0)
	else:
		var inward: Vector3 = -entry.outward
		_player.global_position = entry.at + inward * 1.8
		_player.global_position.y = 0.0
	_clear_enemies()
	_visited[_cell] = true
	var kind: String = _kind_for(_cell)
	_locked = not _cleared.has(_cell) and _room_has_fight()
	if _locked:
		_spawn_enemies(spec.outline, int(spec.seed))
	_spawn_room_content(spec.outline, int(spec.seed), kind)
	$Hud.set_room("%s %d,%d" % [kind.to_upper(), _cell.x, _cell.y])
	_refresh_map()
	$Hud.show_prompt("")

func _room_spec(cell: Vector2i) -> Dictionary:
	var seed_value := _seed_for(cell)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var outline := _outline_for(rng)
	var doors: Array = []
	var dirs: Array[Vector2i] = []
	if cell == _layout.start_cell:
		dirs.append(Vector2i(0, 1))
	for dir in DOOR_DIRS:
		if dir == Vector2i(0, 1) and cell == _layout.start_cell:
			continue
		if _has_room(cell + dir):
			dirs.append(dir)
	for dir in dirs:
		var pos := _door_point(outline, dir)
		if pos.x < 9000.0:
			doors.append({"position": pos, "width": 2.3, "dir": dir})
	return {"outline": outline, "doors": doors, "seed": seed_value}

func _outline_for(rng: RandomNumberGenerator) -> PackedVector2Array:
	match rng.randi_range(0, 3):
		1:
			return EnvRoom.rectangle(32.0, 22.0)
		2:
			return EnvRoom.rectangle(18.0, 18.0)
		3:
			return PackedVector2Array([
				Vector2(-12, -8), Vector2(4, -8), Vector2(4, 2), Vector2(12, 2), Vector2(12, 8), Vector2(-12, 8)
			])
		_:
			return EnvRoom.rectangle(24.0, 16.0)

func _door_point(outline: PackedVector2Array, dir: Vector2i) -> Vector2:
	var center := Vector2.ZERO
	for p in outline:
		center += p
	center /= float(outline.size())
	var want := Vector2(dir.x, dir.y)
	var best := Vector2(9999, 9999)
	var best_score := -9999.0
	for i in range(outline.size()):
		var a: Vector2 = outline[i]
		var b: Vector2 = outline[(i + 1) % outline.size()]
		var edge := b - a
		if edge.length() < 3.0:
			continue
		var normal := Vector2(edge.y, -edge.x).normalized()
		var mid := (a + b) * 0.5
		if (mid - center).dot(normal) < 0.0:
			normal = -normal
		if normal.dot(want) < 0.9:
			continue
		var score := mid.dot(want)
		if score > best_score:
			best_score = score
			best = mid
	return best

func _door_for(dir: Vector2i) -> Dictionary:
	for door in _doors:
		if door.dir == dir:
			return door
	return {}

func _seed_for(cell: Vector2i) -> int:
	var cells: Array = _layout.cells
	var seeds: Array = _layout.room_seeds
	for i in range(cells.size()):
		if cells[i] == cell:
			return int(seeds[i])
	return 1

func _room_has_fight() -> bool:
	if _cell == _layout.start_cell:
		return false
	var kind: String = _kind_for(_cell)
	return kind != "item" and kind != "shop"

func _kind_for(cell: Vector2i) -> String:
	var cells: Array = _layout.cells
	var kinds: Array = _layout.room_kinds
	for i in range(cells.size()):
		if cells[i] == cell:
			return str(kinds[i])
	return "combat"

func _clear_enemies() -> void:
	for enemy in _enemies:
		if is_instance_valid(enemy):
			enemy.free()
	_enemies.clear()

func _spawn_enemies(outline: PackedVector2Array, seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value + 17
	var spots: Array[Vector3] = []
	_spawn_group(SPIDER_SCENE, "Spider", SPIDER_COUNT, outline, rng, spots)
	_spawn_group(DRONE_SCENE, "Drone", DRONE_COUNT, outline, rng, spots)

func _spawn_group(scene: PackedScene, prefix: String, count: int, outline: PackedVector2Array, rng: RandomNumberGenerator, spots: Array[Vector3]) -> void:
	for i in range(count):
		var enemy: Node3D = scene.instantiate() as Node3D
		enemy.name = "%s%d" % [prefix, i]
		add_child(enemy)
		enemy.global_position = _enemy_spot(outline, rng, spots)
		if enemy.has_signal("died"):
			enemy.died.connect(_on_enemy_died.bind(enemy))
		_enemies.append(enemy)

func _on_enemy_died(enemy: Node3D) -> void:
	if enemy == null or not is_instance_valid(enemy):
		return
	var drops: Array = ENEMY_DROPS.roll(Run.rng)
	for drop in drops:
		_spawn_pickup(enemy.global_position, _drop_kind(drop), int(drop.get("amount", 1)))

func _drop_kind(drop: Dictionary) -> String:
	var scene: PackedScene = drop.get("scene") as PackedScene
	if scene != null and str(scene.resource_path).contains("heart"):
		return "health"
	return "scrap"

func _enemy_spot(outline: PackedVector2Array, rng: RandomNumberGenerator, spots: Array[Vector3]) -> Vector3:
	var bounds := _outline_bounds(outline)
	for _try in range(40):
		var point := Vector2(
			rng.randf_range(bounds.position.x + 2.2, bounds.end.x - 2.2),
			rng.randf_range(bounds.position.y + 2.2, bounds.end.y - 2.2)
		)
		if not _inside(outline, point):
			continue
		var at := Vector3(point.x, 0.0, point.y)
		if at.distance_to(_player.global_position) < 4.5:
			continue
		var clear: bool = true
		for spot in spots:
			if at.distance_to(spot) < 2.4:
				clear = false
				break
		if clear:
			spots.append(at)
			return at
	var fallback := Vector3(bounds.get_center().x, 0.0, bounds.get_center().y)
	spots.append(fallback)
	return fallback

func _outline_bounds(outline: PackedVector2Array) -> Rect2:
	var bounds := Rect2(outline[0], Vector2.ZERO)
	for point in outline:
		bounds = bounds.expand(point)
	return bounds

func _inside(outline: PackedVector2Array, point: Vector2) -> bool:
	var hit: bool = false
	var j: int = outline.size() - 1
	for i in range(outline.size()):
		var a: Vector2 = outline[i]
		var b: Vector2 = outline[j]
		if ((a.y > point.y) != (b.y > point.y)) and (point.x < (b.x - a.x) * (point.y - a.y) / (b.y - a.y + 0.00001) + a.x):
			hit = not hit
		j = i
	return hit

func _enemies_down() -> bool:
	for enemy in _enemies:
		if not is_instance_valid(enemy):
			continue
		if enemy.get("health") == null or float(enemy.health) > 0.0:
			return false
	return true

func _has_room(cell: Vector2i) -> bool:
	for item in _layout.cells:
		if item == cell:
			return true
	return false

func _physics_process(delta: float) -> void:
	if _player == null:
		return
	if _death_left >= 0.0:
		_death_left -= delta
		if _death_left <= 0.0:
			_death_left = -1.0
			_enter_lounge()
		return
	_prompt_left = maxf(_prompt_left - delta, 0.0)
	_grace = maxf(_grace - delta, 0.0)
	if _locked and _enemies_down():
		_locked = false
		_cleared[_cell] = true
		_on_room_cleared()
	_update_stands()
	for door in _doors:
		var near: bool = (not _locked) and _player.global_position.distance_to(door.at) < 1.6
		var target: float = 1.0 if near else 0.0
		door.open = move_toward(float(door.open), target, delta * 2.4)
		var slide: Vector3 = door.tangent * (-2.35 * float(door.open))
		door.door.position = door.closed + slide
		door.body.position = door.door.position
		door.body.collision_layer = 0 if float(door.open) > 0.85 else 1
		if _grace > 0.0 or _locked or float(door.open) < 0.85:
			continue
		var outward: Vector3 = door.outward
		if (_player.global_position - door.at).dot(outward) > 0.15:
			if _in_lounge:
				_start_floor()
				return
			if _has_room(_cell + door.dir):
				_cell += door.dir
				_enter_room(-door.dir)
				return

func _on_died() -> void:
	_death_left = 1.2

func _on_room_cleared() -> void:
	var kind: String = _kind_for(_cell)
	var saved: Dictionary = _room_state()
	if kind == "boss":
		if not bool(saved.get("boss_drop", false)):
			saved["boss_drop"] = true
			var choices: Array = POOL.pick_choices(1, Run.rng)
			if not choices.is_empty():
				_spawn_item(_player.global_position + Vector3(1.2, 0, 0), choices[0])
		_state[_cell] = saved
		return
	if kind != "combat" or bool(saved.get("rewarded", false)):
		return
	saved["rewarded"] = true
	var roll: Dictionary = REWARDS.roll(Run.rng)
	var drop_kind: String = str(roll.get("kind", "nothing"))
	if drop_kind == "scrap" or drop_kind == "health":
		_spawn_pickup(Vector3(0, 0, 0), drop_kind, int(roll.get("amount", 1)))
	_state[_cell] = saved

func _spawn_room_content(outline: PackedVector2Array, seed_value: int, kind: String) -> void:
	var saved: Dictionary = _room_state()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value + 91
	if kind == "item":
		_spawn_item_room(saved)
	elif kind == "shop":
		_spawn_shop(saved)
	if kind != "shop" and kind != "item":
		_spawn_breakables(outline, rng, saved)
	_restore_pickups(saved)
	_restore_slicks(saved)
	_state[_cell] = saved

func _room_state() -> Dictionary:
	if not _state.has(_cell):
		_state[_cell] = {"broken": [], "pickups": [], "slicks": [], "sold": [], "taken": -1, "choices": [], "rewarded": false, "boss_drop": false}
	return _state[_cell]

func _spawn_breakables(outline: PackedVector2Array, rng: RandomNumberGenerator, saved: Dictionary) -> void:
	var broken: Array = saved.get("broken", [])
	var kinds: Array[String] = ["crate", "barrel", "scrap"]
	var spots: Array[Vector3] = []
	for i in range(3):
		var id: String = "b%d" % i
		if broken.has(id):
			continue
		var at: Vector3 = _enemy_spot(outline, rng, spots)
		var prop: StaticBody3D = BreakableScript.new() as StaticBody3D
		prop.name = "Breakable%d" % i
		prop.call("setup", kinds[i], id)
		add_child(prop)
		prop.global_position = at
		prop.smashed.connect(_on_smashed.bind(id))
		_content.append(prop)

func _on_smashed(at: Vector3, oil: bool, id: String) -> void:
	var saved: Dictionary = _room_state()
	var broken: Array = saved.get("broken", [])
	if not broken.has(id):
		broken.append(id)
	saved["broken"] = broken
	if oil:
		var slicks: Array = saved.get("slicks", [])
		slicks.append(at)
		saved["slicks"] = slicks
		_spawn_slick(at)
	_state[_cell] = saved

func spawn_break_drop(at: Vector3, always_scrap: bool) -> void:
	if always_scrap:
		_spawn_pickup(at, "scrap", Run.rng.randi_range(2, 4))
		return
	var drops: Array = BREAK_DROPS.roll(Run.rng)
	for drop in drops:
		_spawn_pickup(at, _drop_kind(drop), int(drop.get("amount", 1)))

func _spawn_item_room(saved: Dictionary) -> void:
	var choices: Array = saved.get("choices", [])
	if choices.is_empty():
		choices = POOL.pick_choices(2, Run.rng)
		saved["choices"] = choices
	var taken: int = int(saved.get("taken", -1))
	if taken >= 0:
		return
	var spots: Array[Vector3] = [Vector3(-1.6, 0, 0), Vector3(1.6, 0, 0)]
	for i in range(mini(choices.size(), spots.size())):
		var choice: Dictionary = choices[i]
		var stand: Node3D = StandScript.new() as Node3D
		var cyber: bool = str(choice.get("kind", "")) == "cybernetic"
		var weapon_id: String = ""
		var data: Resource = choice.get("data") as Resource
		if data != null:
			weapon_id = data.resource_path.get_file().get_basename()
		stand.call("setup", "cyber" if cyber else "weapon", str(choice.get("display_name", "ITEM")), weapon_id)
		add_child(stand)
		stand.global_position = spots[i]
		_content.append(stand)
		_stands.append({"node": stand, "kind": "item", "index": i, "choice": choice})

func _spawn_shop(saved: Dictionary) -> void:
	var sold: Array = saved.get("sold", [])
	var spots: Array[Vector3] = [Vector3(-2.4, 0, 0), Vector3(0, 0, 0), Vector3(2.4, 0, 0)]
	var count: int = mini(STOCK.items.size(), spots.size())
	for i in range(count):
		var data: Resource = STOCK.items[i]
		if data == null or sold.has(i):
			continue
		var stand: Node3D = StandScript.new() as Node3D
		var health_item: bool = int(data.get("kind")) == 0
		var look_kind: String = "weapon"
		var weapon_id: String = ""
		if health_item:
			look_kind = "half" if int(data.get("heal_amount")) < 2 else "heart"
		else:
			var weapon: Resource = data.get("weapon") as Resource
			if weapon != null:
				weapon_id = weapon.resource_path.get_file().get_basename()
		stand.call("setup", look_kind, "%s  %d" % [str(data.get("display_name")).to_upper(), int(data.get("price"))], weapon_id)
		add_child(stand)
		stand.global_position = spots[i]
		_content.append(stand)
		_stands.append({"node": stand, "kind": "shop", "index": i, "data": data})

func _update_stands() -> void:
	var best: Dictionary = {}
	var best_dist: float = TAKE_RANGE
	for stand in _stands:
		var node: Node3D = stand.get("node") as Node3D
		if node == null or not is_instance_valid(node):
			continue
		var dist: float = _flat_distance(node.global_position)
		if dist < best_dist:
			best_dist = dist
			best = stand
	if best.is_empty():
		if _prompt_left <= 0.0 and not _in_lounge:
			$Hud.show_prompt("")
		return
	var node: Node3D = best.get("node") as Node3D
	$Hud.show_prompt("E  %s" % str(node.get("label_text")))
	if Input.is_action_just_pressed("interact"):
		_use_stand(best)

func _use_stand(stand: Dictionary) -> void:
	if str(stand.get("kind", "")) == "shop":
		_buy(stand)
	else:
		_take_choice(stand)

func _buy(stand: Dictionary) -> void:
	var data: Resource = stand.get("data") as Resource
	var index: int = int(stand.get("index", -1))
	if data == null:
		return
	var health_item: bool = int(data.get("kind")) == 0
	var price: int = int(data.get("price"))
	if health_item and not _player.can_heal():
		_flash("HEALTH FULL")
		return
	if not Run.spend_scrap(price):
		_flash("NEED %d SCRAP" % price)
		return
	var granted: bool = false
	if health_item:
		_player.heal(int(data.get("heal_amount")))
		granted = true
	elif int(data.get("kind")) == 1 and data.get("weapon") != null:
		$Player/Weapon.call("set_weapon", data.get("weapon"))
		granted = true
	if not granted:
		Run.add_scrap(price)
		_flash("CAN'T BUY")
		return
	var saved: Dictionary = _room_state()
	var sold: Array = saved.get("sold", [])
	sold.append(index)
	saved["sold"] = sold
	_state[_cell] = saved
	var node: Node = stand.get("node") as Node
	if node != null:
		node.queue_free()
	_stands.erase(stand)
	_flash("BOUGHT %s" % str(data.get("display_name")).to_upper())

func _take_choice(stand: Dictionary) -> void:
	var choice: Dictionary = stand.get("choice", {})
	var index: int = int(stand.get("index", -1))
	var pickup: Area3D = PickupScript.new() as Area3D
	pickup.call("setup", "item", 1, true, choice)
	if not pickup.call("_grant", _player):
		pickup.free()
		_flash("CAN'T TAKE")
		return
	pickup.free()
	var saved: Dictionary = _room_state()
	saved["taken"] = index
	_state[_cell] = saved
	for other in _stands:
		var node: Node = other.get("node") as Node
		if node != null and is_instance_valid(node):
			node.queue_free()
	_stands.clear()
	_flash("TOOK %s" % str(choice.get("display_name", "ITEM")).to_upper())

func _flash(text: String) -> void:
	_prompt_left = 1.4
	$Hud.show_prompt(text)

func _spawn_pickup(at: Vector3, kind: String, amount: int, item: Dictionary = {}, needs_interact: bool = false) -> void:
	var pickup: Area3D = PickupScript.new() as Area3D
	pickup.call("setup", kind, amount, needs_interact, item)
	add_child(pickup)
	pickup.global_position = Vector3(at.x, 0, at.z)
	_content.append(pickup)

func _spawn_item(at: Vector3, choice: Dictionary) -> void:
	_spawn_pickup(at, "item", 1, choice, true)

func _spawn_slick(at: Vector3) -> void:
	var slick: Area3D = SlickScript.new() as Area3D
	add_child(slick)
	slick.global_position = Vector3(at.x, 0, at.z)
	_content.append(slick)

func _restore_pickups(saved: Dictionary) -> void:
	for drop in saved.get("pickups", []):
		_spawn_pickup(drop.at, str(drop.kind), int(drop.amount), drop.get("item", {}), bool(drop.get("interact", false)))
	if bool(saved.get("boss_drop", false)) and _kind_for(_cell) == "boss":
		pass

func _restore_slicks(saved: Dictionary) -> void:
	for at in saved.get("slicks", []):
		_spawn_slick(at)

func _save_room() -> void:
	if _in_lounge or _layout == null:
		return
	var saved: Dictionary = _room_state()
	var pickups: Array = []
	for node in _content:
		if node == null or not is_instance_valid(node):
			continue
		if node.get_script() == PickupScript and not bool(node.get("taken")):
			pickups.append({
				"at": node.global_position,
				"kind": str(node.get("kind")),
				"amount": int(node.get("amount")),
				"item": node.get("item"),
				"interact": bool(node.get("require_interact")),
			})
	saved["pickups"] = pickups
	_state[_cell] = saved

func _wipe_content() -> void:
	for node in _content:
		if node != null and is_instance_valid(node):
			node.free()
	_content.clear()
	_stands.clear()

func _flat_distance(at: Vector3) -> float:
	var delta: Vector3 = _player.global_position - at
	return Vector2(delta.x, delta.z).length()

func _refresh_map() -> void:
	var cells: Array = []
	for cell in _layout.cells:
		cells.append(cell)
	var visited: Array = _visited.keys()
	$Hud.set_minimap(visited, _kinds, _cell, cells, true)
