extends Node3D
## 3D floor host. One room is built at a time. Walking through an open door changes room.

const FloorGeneratorScript := preload("res://scripts/floor/floor_generator.gd")
const DOOR_DIRS: Array[Vector2i] = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]

var _player: Node3D
var _label: Label
var _layout: Resource
var _cell: Vector2i = Vector2i.ZERO
var _doors: Array = []
var _locked: bool = true
var _grace: float = 0.0
var _cleared: Dictionary = {}
var _run_seed: int = 0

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
	var spider: Node3D = get_node_or_null("Spider")
	var drone: Node3D = get_node_or_null("Drone")
	_locked = not _cleared.has(_cell)
	if spider != null:
		spider.visible = _locked
		spider.set_physics_process(_locked)
		if _locked:
			spider.global_position = Vector3(2.4, spider.global_position.y, -1.6)
			if spider.get("health") != null:
				spider.health = 2.0
	if drone != null:
		drone.visible = _locked
		drone.set_physics_process(_locked)
		if _locked:
			drone.global_position = Vector3(-2.6, 0.0, 2.2)
			if drone.get("health") != null:
				drone.health = 2.0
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

func _enemy_down(node_name: String) -> bool:
	var enemy: Node = get_node_or_null(node_name)
	if enemy == null:
		return true
	if enemy.get("health") == null:
		return false
	return float(enemy.health) <= 0.0

func _has_room(cell: Vector2i) -> bool:
	for item in _layout.cells:
		if item == cell:
			return true
	return false

func _physics_process(delta: float) -> void:
	if _player == null:
		return
	_grace = maxf(_grace - delta, 0.0)
	if _locked and _enemy_down("Spider") and _enemy_down("Drone"):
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
