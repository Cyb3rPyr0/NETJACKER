extends Node3D
## 3D floor host. One room is built at a time. Walking through an open door changes room.

const FloorGeneratorScript := preload("res://scripts/floor/floor_generator.gd")
const SPIDER_SCENE: PackedScene = preload("res://scenes/render/test_spider.tscn")
const DRONE_SCENE: PackedScene = preload("res://scenes/render/test_drone.tscn")
const DOOR_DIRS: Array[Vector2i] = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
const SPIDER_COUNT: int = 3
const DRONE_COUNT: int = 2

var _player: Node3D
var _label: Label
var _layout: Resource
var _cell: Vector2i = Vector2i.ZERO
var _doors: Array = []
var _locked: bool = true
var _grace: float = 0.0
var _cleared: Dictionary = {}
var _run_seed: int = 0
var _enemies: Array[Node3D] = []

func _ready() -> void:
	var hud: CanvasLayer = $Hud
	hud.bind($Player, $Player/Weapon)
	_player = $Player
	_label = Label.new()
	_label.position = Vector2(24, 48)
	_label.add_theme_font_size_override("font_size", 18)
	hud.add_child(_label)
	_run_seed = int(Time.get_unix_time_from_system())
	var rng := RandomNumberGenerator.new()
	rng.seed = _run_seed
	_layout = FloorGeneratorScript.generate(rng)
	_cell = _layout.start_cell
	_enter_room(Vector2i(0, 1))

func _enter_room(from_dir: Vector2i) -> void:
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
		_player.global_position = Vector3(0, _player.global_position.y, 0)
	else:
		var inward: Vector3 = -entry.outward
		_player.global_position = entry.at + inward * 1.8
		_player.global_position.y = 0.0
	_clear_enemies()
	_locked = not _cleared.has(_cell) and _room_has_fight()
	if _locked:
		_spawn_enemies(spec.outline, int(spec.seed))
	_label.text = "seed %d   room %d,%d" % [_run_seed, _cell.x, _cell.y]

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
		_enemies.append(enemy)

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
	_grace = maxf(_grace - delta, 0.0)
	if _locked and _enemies_down():
		_locked = false
		_cleared[_cell] = true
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
		if (_player.global_position - door.at).dot(outward) > 0.15 and _has_room(_cell + door.dir):
			_cell += door.dir
			_enter_room(-door.dir)
			return
