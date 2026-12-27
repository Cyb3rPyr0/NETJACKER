extends Node3D
## 3D floor host. The lounge starts the run. One room is built at a time.

const FloorGeneratorScript := preload("res://scripts/floor/floor_generator.gd")
const PickupScript := preload("res://scripts/render/test_pickup.gd")
const BreakableScript := preload("res://scripts/render/test_breakable.gd")
const SlickScript := preload("res://scripts/render/test_slick.gd")
const StandScript := preload("res://scripts/render/test_stand.gd")
const PauseScript := preload("res://scripts/render/test_pause.gd")
const MenuScene: PackedScene = preload("res://scenes/render/test_main_menu.tscn")
const Scale := preload("res://scripts/render/world_scale.gd")
const Sfx := preload("res://scripts/render/test_sfx.gd")
const MusicScript := preload("res://scripts/audio/location_music.gd")
const LoungeFont: FontFile = preload("res://assets/fonts/menu_bold.ttf")
const SPIDER_SCENE: PackedScene = preload("res://scenes/render/test_spider.tscn")
const DRONE_SCENE: PackedScene = preload("res://scenes/render/test_drone.tscn")
const BOSS_SCENE: PackedScene = preload("res://scenes/render/test_boss.tscn")
const CHARGER_SCENE: PackedScene = preload("res://scenes/render/test_charger.tscn")
const SHOOTER_SCENE: PackedScene = preload("res://scenes/render/test_shooter.tscn")
const BEETLE_SCENE: PackedScene = preload("res://scenes/render/test_beetle.tscn")
const LASER_SCENE: PackedScene = preload("res://scenes/render/test_laser.tscn")
const BreakFx := preload("res://scripts/render/test_break_fx.gd")
const HazardScript := preload("res://scripts/render/test_hazard.gd")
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
## Chance that a dead boss leaves a health module next to its item.
const BOSS_MODULE_CHANCE: float = 0.5
const HOLE_DROP_GAP: float = 0.45
## Doors stand open for this long after the player walks into a fight, then slam.
const SLAM_WAIT: float = 0.35
const SLAM_TIME: float = 0.13
const SLAM_SETTLE: float = 0.24
const DOOR_OPEN_TIME: float = 0.42
const GUIDE_REACH: float = 1.1
const GUIDE_WIDTH: float = 0.95
const GUIDE_SPEED: float = 3.5
## Sinks a sliding door slightly, so its lamp and knob stay hidden inside the wall.
const DOOR_TUCK: float = 0.03
const DOOR_SLIDE: float = EnvPanels.DOOR_OPENING
## Space between shop stands, in metres.
const SHOP_GAP: float = 2.2
const TAKE_RANGE: float = 1.8
## Props in a room with a fight, and in a quiet one. A few seeded extras are added to fights.
const FIGHT_PROPS: Array[String] = ["boxes-a", "boxes-b", "boxes-c", "oil-barrel", "explosive-barrel", "explosive-barrel"]
const EXTRA_PROPS: Array[String] = ["boxes-a", "oil-barrel", "explosive-barrel"]
const QUIET_PROPS: Array[String] = ["boxes-c", "boxes-a", "oil-barrel"]
const BLAST_ENEMY_DAMAGE: float = 3.0
const BLAST_PLAYER_DAMAGE: int = 2
const BLAST_CHAIN_DELAY: float = 0.14

var _player: Node3D
var _layout: Resource
var _cell: Vector2i = Vector2i.ZERO
var _doors: Array = []
var _locked: bool = false
var _slam_wait: float = 0.0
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
## Each entry is {"kind", "at", "turn"}. The same room always gets the same ones.
var _props: Array[Dictionary] = []
var _holes: Array[Dictionary] = []
var _death_left: float = -1.0
var _pause: CanvasLayer
var _menu: CanvasLayer
var _prompt_left: float = 0.0
var _on_main_menu: bool = false
var _floor_clear_left: float = -1.0
var _music: Node
var _run_started_msec: int = 0
var _fight_started_msec: int = 0
var _fight_hurt: bool = false
var _fight_health: int = 0

func _ready() -> void:
	var hud: CanvasLayer = $Hud
	hud.bind($Player, $Player/Weapon)
	_player = $Player
	_player.died.connect(_on_died)
	_player.health_changed.connect(_on_player_health)
	_pause = PauseScript.new()
	_pause.name = "Pause"
	add_child(_pause)
	_pause.lounge_requested.connect(_on_pause_lounge)
	_pause.main_menu_requested.connect(_show_main_menu)
	_menu = MenuScene.instantiate() as CanvasLayer
	_menu.name = "MainMenu"
	add_child(_menu)
	_menu.start_requested.connect(_on_menu_start)
	_menu.quit_requested.connect(_on_menu_quit)
	_music = MusicScript.new()
	_music.name = "Music"
	add_child(_music)
	_show_main_menu()

func _show_main_menu() -> void:
	_on_main_menu = true
	_in_lounge = false
	_death_left = -1.0
	if get_tree().paused:
		get_tree().paused = false
	if _pause != null:
		_pause.visible = false
		_pause.call("set_allow_pause", false)
	_wipe_content()
	EnvRoom.clear(self)
	_clear_enemies()
	_doors.clear()
	_layout = null
	_state.clear()
	_cleared.clear()
	_visited.clear()
	_kinds.clear()
	Run.reset()
	_player.call("revive")
	_player.visible = false
	_player.process_mode = Node.PROCESS_MODE_DISABLED
	$Hud.visible = false
	_floor_clear_left = -1.0
	_stop_music()
	_menu.call("show_menu")

func _on_menu_start() -> void:
	_menu.call("hide_menu")
	_on_main_menu = false
	_player.visible = true
	_player.process_mode = Node.PROCESS_MODE_INHERIT
	$Hud.visible = true
	_pause.call("set_allow_pause", true)
	_enter_lounge()

func _on_menu_quit() -> void:
	get_tree().quit()

func _on_pause_lounge() -> void:
	if _on_main_menu or _in_lounge:
		return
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
	_floor_clear_left = -1.0
	_stop_music()
	_pause.set("run_seed", 0)
	$Hud.hide_summary()
	_build_lounge()

func _build_lounge() -> void:
	_wipe_content()
	EnvRoom.clear(self)
	_clear_enemies()
	_doors.clear()
	_grace = 0.45
	# Match the 2D lounge room: 1152x704 px at the shared world scale.
	var outline: PackedVector2Array = EnvRoom.rectangle(Scale.metres(1152.0), Scale.metres(704.0))
	var north_z: float = -Scale.metres(704.0) * 0.5
	var doors: Array = [{"position": Vector2(0, north_z), "dir": Vector2i(0, -1)}]
	var spawn: Vector3 = _lounge_from_2d(Vector2(576, 430))
	_player.global_position = spawn
	var built: Dictionary = EnvRoom.build(self, outline, doors, 3, false)
	for item in built.doors:
		item.open = 0.0
		_doors.append(item)
	_build_lounge_furniture(north_z)
	$Hud.set_room("LOUNGE")
	$Hud.set_minimap([], {}, Vector2i.ZERO, [], false)
	$Hud.show_prompt("WALK THROUGH THE DOOR TO START")


func _lounge_from_2d(at: Vector2) -> Vector3:
	return Vector3(Scale.metres(at.x - 576.0), 0.0, Scale.metres(at.y - 352.0))


func _build_lounge_furniture(north_z: float) -> void:
	var decor := Node3D.new()
	decor.name = "EnvLounge"
	add_child(decor)
	_lounge_rug(decor, _lounge_from_2d(Vector2(576, 360)), Vector2(Scale.metres(340.0), Scale.metres(180.0)))
	_lounge_sofa(decor, _lounge_from_2d(Vector2(400, 400)))
	_lounge_sofa(decor, _lounge_from_2d(Vector2(752, 400)))
	_lounge_table(decor, _lounge_from_2d(Vector2(576, 360)))
	_lounge_lamp(decor, _lounge_from_2d(Vector2(300, 280)))
	_lounge_lamp(decor, _lounge_from_2d(Vector2(852, 280)))
	_lounge_screen(decor, _lounge_from_2d(Vector2(576, 200)))
	var door_label := Label3D.new()
	door_label.name = "FloorLabel"
	door_label.text = "FLOOR 1"
	door_label.font = LoungeFont
	door_label.font_size = 64
	door_label.pixel_size = 0.012
	door_label.modulate = Color(1.0, 0.7, 0.4, 1.0)
	door_label.outline_modulate = Color(0.08, 0.03, 0.02, 1.0)
	door_label.outline_size = 8
	door_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	door_label.position = Vector3(0.0, 2.55, north_z + 0.55)
	decor.add_child(door_label)


func _lounge_rug(parent: Node3D, at: Vector3, size: Vector2) -> void:
	_lounge_box(parent, at + Vector3(0, 0.03, 0), Vector3(size.x, 0.04, size.y), EnvMaterials.paint(Color(0.55, 0.16, 0.28)), false)


func _lounge_sofa(parent: Node3D, at: Vector3) -> void:
	var width: float = Scale.metres(140.0)
	var depth: float = Scale.metres(44.0)
	_lounge_box(parent, at + Vector3(0, 0.28, 0), Vector3(width, 0.56, depth), EnvMaterials.paint(Color(0.28, 0.1, 0.16)), true)
	_lounge_box(parent, at + Vector3(0, 0.42, -0.04), Vector3(width - 0.28, 0.22, depth - 0.22), EnvMaterials.paint(Color(0.46, 0.16, 0.24)), false)


func _lounge_table(parent: Node3D, at: Vector3) -> void:
	var width: float = Scale.metres(96.0)
	var depth: float = Scale.metres(44.0)
	_lounge_box(parent, at + Vector3(0, 0.26, 0), Vector3(width, 0.52, depth), EnvMaterials.paint(Color(0.18, 0.1, 0.08)), true)
	_lounge_box(parent, at + Vector3(0, 0.54, 0), Vector3(width - 0.18, 0.06, depth - 0.14), EnvMaterials.paint(Color(0.32, 0.18, 0.12)), false)


func _lounge_lamp(parent: Node3D, at: Vector3) -> void:
	_lounge_box(parent, at + Vector3(0, 0.7, 0), Vector3(0.12, 1.4, 0.12), EnvMaterials.trim(), true)
	_lounge_box(parent, at + Vector3(0, 1.48, 0), Vector3(0.28, 0.16, 0.28), EnvMaterials.glow(Color(1.0, 0.72, 0.35), 1.8), false)
	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.55, 0.22)
	glow.light_energy = 1.8
	glow.omni_range = 4.4
	glow.position = at + Vector3(0, 1.55, 0)
	parent.add_child(glow)


func _lounge_screen(parent: Node3D, at: Vector3) -> void:
	var width: float = Scale.metres(180.0)
	var height: float = Scale.metres(56.0)
	_lounge_box(parent, at + Vector3(0, 1.55, 0), Vector3(width, height, 0.12), EnvMaterials.paint(Color(0.08, 0.05, 0.07)), true)
	_lounge_box(parent, at + Vector3(0, 1.55, 0.04), Vector3(width - 0.22, height - 0.18, 0.04), EnvMaterials.glow(Color(0.55, 0.18, 0.32), 1.4), false)


func _lounge_box(parent: Node3D, pos: Vector3, size: Vector3, mat: Material, solid: bool) -> void:
	if solid:
		var body := StaticBody3D.new()
		body.position = pos
		var mesh := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = size
		mesh.mesh = box
		mesh.material_override = mat
		body.add_child(mesh)
		var shape := CollisionShape3D.new()
		var col := BoxShape3D.new()
		col.size = size
		shape.shape = col
		body.add_child(shape)
		parent.add_child(body)
		return
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.material_override = mat
	mesh.position = pos
	parent.add_child(mesh)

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
	_play_floor_music()
	_run_started_msec = Time.get_ticks_msec()
	_pause.set("run_seed", _run_seed)
	$Hud.hide_summary()
	_enter_room(Vector2i(0, 1))

func _enter_room(from_dir: Vector2i) -> void:
	_save_room()
	_wipe_content()
	EnvRoom.clear(self)
	_doors.clear()
	_grace = 0.45
	var spec: Dictionary = _room_spec(_cell)
	var built: Dictionary = EnvRoom.build(self, spec.outline, spec.doors, int(spec.seed))
	for item in built.doors:
		item.open = 0.0 if _needs_key(_cell + item.dir) else 1.0
		_doors.append(item)
	var entry: Dictionary = _door_for(from_dir)
	if entry.is_empty():
		_player.global_position = Vector3(0, 0, 0)
	else:
		var inward: Vector3 = -entry.outward
		_player.global_position = entry.at + inward * 1.8
		_player.global_position.y = 0.0
	_clear_enemies()
	_holes.assign(built.holes)
	_plan_props(spec.outline, spec.doors, int(spec.seed), _room_has_fight() or _cell == _layout.start_cell)
	_visited[_cell] = true
	var kind: String = _kind_for(_cell)
	_locked = not _cleared.has(_cell) and _room_has_fight()
	_slam_wait = SLAM_WAIT if _locked else 0.0
	if _locked:
		_fight_started_msec = Time.get_ticks_msec()
		_fight_hurt = false
		_fight_health = int(_player.get("health"))
		_spawn_enemies(spec.outline, int(spec.seed))
	_spawn_room_content(spec.outline, int(spec.seed), kind)
	$Hud.set_room("%s %d,%d" % [kind.to_upper(), _cell.x, _cell.y])
	_refresh_map()
	$Hud.show_prompt("")

func _room_spec(cell: Vector2i) -> Dictionary:
	var seed_value := _seed_for(cell)
	var outline := _outline_for(cell)
	var doors: Array = []
	var dirs: Array[Vector2i] = []
	if cell == _layout.start_cell:
		dirs.append(Vector2i(0, 1))
	for dir in DOOR_DIRS:
		if dir == Vector2i(0, 1) and cell == _layout.start_cell:
			continue
		if _has_room(cell + dir):
			dirs.append(dir)
	if not _doors_fit(outline, dirs):
		outline = EnvRoom.rectangle(24.0, 16.0)
	for dir in dirs:
		var pos := _door_point(outline, dir)
		if pos.x < 9000.0:
			doors.append({"position": pos, "dir": dir})
	return {"outline": outline, "doors": doors, "seed": seed_value}

func _outline_for(cell: Vector2i) -> PackedVector2Array:
	return _shape_outline(_shape_for(cell))

func _shape_for(cell: Vector2i) -> String:
	var cells: Array = _layout.cells
	var shapes: Array = _layout.room_shapes
	for i in range(cells.size()):
		if cells[i] == cell and i < shapes.size():
			return str(shapes[i])
	return "wide"

func _shape_outline(shape_name: String) -> PackedVector2Array:
	match shape_name:
		"small":
			return EnvRoom.rectangle(18.0, 18.0)
		"l":
			return PackedVector2Array([
				Vector2(-12, -10), Vector2(4, -10), Vector2(4, 2), Vector2(12, 2), Vector2(12, 10), Vector2(-12, 10)
			])
		"t":
			return PackedVector2Array([
				Vector2(-12, -10), Vector2(12, -10), Vector2(12, -2), Vector2(6, -2), Vector2(6, 10), Vector2(-6, 10), Vector2(-6, -2), Vector2(-12, -2)
			])
		"cut":
			return PackedVector2Array([
				Vector2(-12, -8), Vector2(8, -8), Vector2(12, -4), Vector2(12, 8), Vector2(-12, 8)
			])
		"block":
			return EnvRoom.rectangle(20.0, 16.0)
		"plus":
			return PackedVector2Array([
				Vector2(-6, -12), Vector2(6, -12), Vector2(6, -6), Vector2(14, -6), Vector2(14, 6), Vector2(6, 6), Vector2(6, 12), Vector2(-6, 12), Vector2(-6, 6), Vector2(-14, 6), Vector2(-14, -6), Vector2(-6, -6)
			])
		"u":
			return PackedVector2Array([
				Vector2(-12, -10), Vector2(-6, -10), Vector2(-6, 4), Vector2(6, 4), Vector2(6, -10), Vector2(12, -10), Vector2(12, 10), Vector2(-12, 10)
			])
		"hall":
			return EnvRoom.rectangle(28.0, 12.0)
		"alcove":
			return PackedVector2Array([
				Vector2(-12, -8), Vector2(12, -8), Vector2(12, 4), Vector2(6, 4), Vector2(6, 10), Vector2(-6, 10), Vector2(-6, 4), Vector2(-12, 4)
			])
		"twin":
			return PackedVector2Array([
				Vector2(-14, -8), Vector2(-2, -8), Vector2(-2, -4), Vector2(2, -4), Vector2(2, -8), Vector2(14, -8), Vector2(14, 8), Vector2(2, 8), Vector2(2, 4), Vector2(-2, 4), Vector2(-2, 8), Vector2(-14, 8)
			])
		"notch":
			return PackedVector2Array([
				Vector2(-12, -10), Vector2(12, -10), Vector2(12, 10), Vector2(4, 10), Vector2(4, 4), Vector2(-4, 4), Vector2(-4, 10), Vector2(-12, 10)
			])
		_:
			return EnvRoom.rectangle(32.0, 22.0)

func _doors_fit(outline: PackedVector2Array, dirs: Array[Vector2i]) -> bool:
	for dir in dirs:
		if _door_point(outline, dir).x > 9000.0:
			return false
	return true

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
	return kind != "item" and kind != "shop" and kind != "cache" and kind != "curse"

func _kind_for(cell: Vector2i) -> String:
	var cells: Array = _layout.cells
	var kinds: Array = _layout.room_kinds
	for i in range(cells.size()):
		if cells[i] == cell:
			return str(kinds[i])
	return "combat"

func _on_boss_health(health: float, max_health: float) -> void:
	$Hud.call("set_boss", health, max_health)


func _clear_enemies() -> void:
	$Hud.call("set_boss", 0.0, 0.0)
	for enemy in _enemies:
		if is_instance_valid(enemy):
			enemy.free()
	_enemies.clear()

func _spawn_enemies(outline: PackedVector2Array, seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value + 17
	var spots: Array[Vector3] = []
	var kind: String = _kind_for(_cell)
	if kind == "boss":
		_spawn_boss(outline, rng, spots)
		return
	if kind == "miniboss":
		_spawn_group(SPIDER_SCENE, "Spider", 1, outline, rng, spots)
		if not _enemies.is_empty() and _enemies[0].has_method("make_miniboss"):
			_enemies[0].call("make_miniboss")
		return
	var spiders: int = SPIDER_COUNT + (2 if kind == "challenge" else 0)
	var drones: int = DRONE_COUNT + (1 if kind == "challenge" else 0)
	_spawn_group(SPIDER_SCENE, "Spider", spiders, outline, rng, spots)
	_spawn_group(DRONE_SCENE, "Drone", drones, outline, rng, spots)
	if rng.randf() < 0.55:
		_spawn_group(CHARGER_SCENE, "Charger", 1, outline, rng, spots)
	elif rng.randf() < 0.7:
		_spawn_group(SHOOTER_SCENE, "Shooter", 1, outline, rng, spots)
	if rng.randf() < 0.4:
		_spawn_group(BEETLE_SCENE, "Beetle", 1, outline, rng, spots)
	if rng.randf() < 0.35:
		_spawn_group(LASER_SCENE, "Laser", 1, outline, rng, spots)
	if kind == "challenge" or rng.randf() < 0.34:
		_make_one_elite()

func _make_one_elite() -> void:
	for enemy in _enemies:
		if enemy != null and enemy.has_method("make_elite"):
			enemy.call("make_elite")
			return


func _spawn_boss(outline: PackedVector2Array, rng: RandomNumberGenerator, spots: Array[Vector3]) -> void:
	var enemy: Node3D = BOSS_SCENE.instantiate() as Node3D
	enemy.name = "Boss"
	add_child(enemy)
	enemy.global_position = _enemy_spot(outline, rng, spots)
	_enemies.append(enemy)
	if enemy.has_signal("died"):
		enemy.died.connect(_on_enemy_died.bind(enemy))
	if enemy.has_signal("health_changed"):
		enemy.health_changed.connect(_on_boss_health)
		$Hud.call("set_boss", float(enemy.get("health")), float(enemy.get("MAX_HEALTH")))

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
	Run.kills += 1
	if _player != null and _player.has_method("note_kill"):
		_player.call("note_kill")
	var drops: Array = ENEMY_DROPS.roll(Run.rng)
	for drop in drops:
		_spawn_pickup(enemy.global_position, _drop_kind(drop), int(drop.get("amount", 1)))
	if bool(enemy.get("elite")):
		_spawn_pickup(enemy.global_position + Vector3(0.4, 0, 0), "scrap", 3)
		if Run.rng.randf() < 0.45:
			_spawn_pickup(enemy.global_position + Vector3(-0.4, 0, 0.3), "battery", 1)
		if Run.rng.randf() < 0.35:
			_spawn_pickup(enemy.global_position + Vector3(-0.2, 0, 0.4), "ammo", 1)
	if Run.rng.randf() < 0.22:
		_spawn_pickup(enemy.global_position + Vector3(0.2, 0, -0.4), "key", 1)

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
		if at.distance_to(_player.global_position) < 4.5 or _is_taken(at, 1.4):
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
	if _player == null or _on_main_menu:
		return
	if _death_left >= 0.0:
		_death_left -= delta
		if _death_left <= 0.0:
			_death_left = -1.0
			_enter_lounge()
		return
	if _floor_clear_left >= 0.0:
		_floor_clear_left -= delta
		if _floor_clear_left <= 0.0:
			_floor_clear_left = -1.0
			_enter_lounge()
		return
	_prompt_left = maxf(_prompt_left - delta, 0.0)
	_grace = maxf(_grace - delta, 0.0)
	if _locked and _enemies_down():
		_locked = false
		_cleared[_cell] = true
		_on_room_cleared()
		_refresh_map()
	_update_stands()
	_move_doors(delta)
	for door in _doors:
		_guide_through(door, delta)
		if _grace > 0.0 or _locked or float(door.open) < 0.85:
			continue
		var outward: Vector3 = door.outward
		if (_player.global_position - door.at).dot(outward) > 0.15:
			if _in_lounge:
				_start_floor()
				return
			if _has_room(_cell + door.dir):
				if not _can_enter(_cell + door.dir):
					_player.global_position -= door.outward * 0.8
					return
				_cell += door.dir
				_enter_room(-door.dir)
				return

## Doors stand open unless a fight locks the room. A locked cache and the lounge door open when approached.
func _move_doors(delta: float) -> void:
	_slam_wait = maxf(_slam_wait - delta, 0.0)
	var slammed: bool = false
	var started: bool = false
	for door in _doors:
		var was: float = float(door.open)
		var wanted: bool = true
		if _locked:
			wanted = _slam_wait > 0.0 and was > 0.0
		elif _in_lounge or _needs_key(_cell + door.dir):
			wanted = _player.global_position.distance_to(door.at) < 1.6
		if wanted:
			started = started or was <= 0.0
			door.open = minf(was + delta / DOOR_OPEN_TIME, 1.0)
		else:
			door.open = maxf(was - delta / (SLAM_TIME if _locked else DOOR_OPEN_TIME), 0.0)
			if _locked and was > 0.0 and float(door.open) <= 0.0:
				slammed = true
				door.shock = 1.0
				BreakFx.spawn(self, "door", door.at - door.outward * 0.3, 0.0, Vector3.ZERO)
		door.shock = maxf(float(door.get("shock", 0.0)) - delta / SLAM_SETTLE, 0.0)
		# Gathers speed on the way shut, then bounces off the frame.
		var shown: float = 1.0 - pow(1.0 - float(door.open), 2.0)
		shown += 0.05 * float(door.shock) * absf(sin(float(door.shock) * TAU))
		door.door.position = door.closed - door.tangent * DOOR_SLIDE * shown + door.outward * DOOR_TUCK * smoothstep(0.0, 0.15, shown)
		# Solid from the moment the room locks, so nobody is caught in the doorway.
		door.body.collision_layer = 1 if _locked or float(door.open) < 0.85 else 0
	if started:
		Sfx.play(self, Sfx.DOOR, "DoorSfx")
	if slammed:
		var bang: AudioStreamPlayer = Sfx.play(self, Sfx.HIT, "SlamSfx")
		if bang != null:
			bang.pitch_scale = 0.5
		Sfx.play(self, Sfx.DOOR, "DoorSfx")
		$Camera.call("jolt", 0.16)

## Pushing at an open door from slightly to one side slides the player into the doorway, not against its frame.
func _guide_through(door: Dictionary, delta: float) -> void:
	if door.body.collision_layer != 0:
		return
	var from: Vector3 = _player.global_position - door.at
	var aside: float = from.dot(door.tangent)
	if from.dot(door.outward) < -GUIDE_REACH or absf(aside) > GUIDE_WIDTH:
		return
	var push: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if push.dot(Vector2(door.dir)) < 0.5:
		return
	_player.move_and_collide(-door.tangent * clampf(aside, -GUIDE_SPEED * delta, GUIDE_SPEED * delta))

func _needs_key(cell: Vector2i) -> bool:
	if _layout == null or _kind_for(cell) != "cache":
		return false
	return not bool((_state.get(cell, {}) as Dictionary).get("opened", false))

func _on_player_health(health: int, _max_health: int) -> void:
	if _fight_started_msec > 0 and health < _fight_health:
		_fight_hurt = true
	_fight_health = health

func _on_died() -> void:
	if _on_main_menu:
		return
	_show_run_summary("DEAD")
	_death_left = 2.6

func _on_room_cleared() -> void:
	var kind: String = _kind_for(_cell)
	var saved: Dictionary = _room_state()
	if kind == "boss":
		if not bool(saved.get("boss_drop", false)):
			saved["boss_drop"] = true
			var choices: Array = POOL.pick_choices(1, Run.rng)
			if not choices.is_empty():
				_spawn_item(_player.global_position + Vector3(1.2, 0, 0), choices[0])
			if Run.rng.randf() < BOSS_MODULE_CHANCE:
				_spawn_pickup(_player.global_position + Vector3(-1.2, 0, 0), "module", 1)
		_state[_cell] = saved
		return
	if kind == "challenge":
		if not bool(saved.get("challenge_drop", false)):
			saved["challenge_drop"] = true
			var prize: Array = POOL.pick_choices(1, Run.rng)
			if not prize.is_empty():
				_spawn_item(Vector3(0, 0, 0), prize[0])
		_maybe_cache_key()
		_state[_cell] = saved
		return
	if kind == "miniboss":
		if not bool(saved.get("rewarded", false)):
			saved["rewarded"] = true
			_spawn_pickup(Vector3(0, 0, 0), "scrap", 4)
			if Run.rng.randf() < 0.35:
				_spawn_pickup(Vector3(0.8, 0, 0), "container", 1)
			elif Run.rng.randf() < 0.4:
				_spawn_pickup(Vector3(0.8, 0, 0), "shield", 1)
		_maybe_cache_key()
		_state[_cell] = saved
		return
	if kind != "combat" or bool(saved.get("rewarded", false)):
		return
	saved["rewarded"] = true
	if _fight_started_msec > 0 and Time.get_ticks_msec() - _fight_started_msec <= 20000:
		_spawn_pickup(Vector3(0.6, 0, 0.6), "scrap", 2)
		_flash("FAST CLEAR")
	if _fight_started_msec > 0 and not _fight_hurt:
		_spawn_pickup(Vector3(-0.6, 0, 0.6), "scrap", 2)
		_flash("CLEAN CLEAR")
	var roll: Dictionary = REWARDS.roll(Run.rng)
	var drop_kind: String = str(roll.get("kind", "nothing"))
	if drop_kind == "scrap" or drop_kind == "health":
		_spawn_pickup(Vector3(0, 0, 0), drop_kind, int(roll.get("amount", 1)))
	if Run.rng.randf() < 0.08:
		_spawn_pickup(Vector3(-0.8, 0, 0), "container", 1)
	_maybe_cache_key()
	_state[_cell] = saved

func _spawn_room_content(outline: PackedVector2Array, seed_value: int, kind: String) -> void:
	var saved: Dictionary = _room_state()
	if kind == "item":
		_spawn_item_room(saved)
	elif kind == "shop":
		_spawn_shop(saved)
	elif kind == "cache":
		_spawn_cache(saved)
	elif kind == "curse":
		_spawn_curse(saved)
	if kind != "shop" and kind != "item" and kind != "cache" and kind != "curse":
		_spawn_secret(outline, seed_value, saved)
		_spawn_hazards(outline, seed_value)
		_spawn_mimic(outline, seed_value, saved)
	_spawn_breakables(saved)
	_restore_pickups(saved)
	_restore_slicks(saved)
	_state[_cell] = saved

func _room_state() -> Dictionary:
	if not _state.has(_cell):
		_state[_cell] = {"broken": [], "pickups": [], "slicks": [], "sold": [], "taken": -1, "choices": [], "rewarded": false, "boss_drop": false, "challenge_drop": false, "opened": false, "market": {}, "market_sold": false}
	return _state[_cell]

## Chooses where props stand: clear of doors, walkways, holes and each other. Crates keep to the walls.
func _plan_props(outline: PackedVector2Array, doors: Array, seed_value: int, fight: bool) -> void:
	_props.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value + 91
	var kinds: Array[String] = QUIET_PROPS.duplicate()
	if fight:
		kinds = FIGHT_PROPS.duplicate()
		for i in rng.randi_range(0, 2):
			kinds.append(EXTRA_PROPS[rng.randi_range(0, EXTRA_PROPS.size() - 1)])
	var bounds := _outline_bounds(outline)
	for kind in kinds:
		var by_wall: bool = kind.begins_with("boxes")
		for _try in range(60):
			var at := Vector2(rng.randf_range(bounds.position.x, bounds.end.x), rng.randf_range(bounds.position.y, bounds.end.y))
			var turn: float = rng.randf_range(-0.5, 0.5)
			if _prop_fits(at, outline, doors, bounds, by_wall and _try < 40):
				_props.append({"kind": kind, "at": Vector3(at.x, 0.0, at.y), "turn": turn})
				break

func _prop_fits(at: Vector2, outline: PackedVector2Array, doors: Array, bounds: Rect2, by_wall: bool) -> bool:
	if not _inside(outline, at) or EnvFloor.on_path(at, doors, 0.5) or at.length() < 3.0:
		return false
	var wall: float = INF
	for i in range(outline.size()):
		wall = minf(wall, at.distance_to(Geometry2D.get_closest_point_to_segment(at, outline[i], outline[(i + 1) % outline.size()])))
	if wall < 0.85 or (by_wall and wall > 1.7):
		return false
	# The secret stash uses this corner.
	if at.distance_to(bounds.position + Vector2(1.6, 1.6)) < 1.6:
		return false
	for door in doors:
		if at.distance_to(door.position) < 3.2:
			return false
	return not _is_taken(Vector3(at.x, 0.0, at.y), 1.5)

## True when a prop or a hole in the floor is closer than `gap`.
func _is_taken(at: Vector3, gap: float) -> bool:
	for prop in _props:
		if at.distance_to(prop["at"]) < gap:
			return true
	for hole in _holes:
		if at.distance_to(hole.at) - float(hole.radius) < gap - 0.5:
			return true
	return false

func _spawn_breakables(saved: Dictionary) -> void:
	var broken: Array = saved.get("broken", [])
	for i in range(_props.size()):
		var id: String = "b%d" % i
		if broken.has(id):
			continue
		var prop: StaticBody3D = BreakableScript.new() as StaticBody3D
		prop.name = "Breakable%d" % i
		prop.call("setup", _props[i]["kind"], id)
		add_child(prop)
		prop.global_position = _props[i]["at"]
		prop.rotation.y = float(_props[i]["turn"])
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
		_spawn_slick(at, true)
	_state[_cell] = saved

func _can_enter(cell: Vector2i) -> bool:
	if _kind_for(cell) != "cache":
		return true
	var saved: Dictionary = _state.get(cell, {})
	if bool(saved.get("opened", false)):
		return true
	if not Run.spend_key():
		_flash("NEED A KEY")
		return false
	saved["opened"] = true
	saved["broken"] = saved.get("broken", [])
	saved["pickups"] = saved.get("pickups", [])
	saved["slicks"] = saved.get("slicks", [])
	saved["sold"] = saved.get("sold", [])
	_state[cell] = saved
	return true


func _maybe_cache_key() -> void:
	if Run.keys > 0 or not _cache_locked():
		return
	_spawn_pickup(_player.global_position + Vector3(0.6, 0, 0), "key", 1)


func _cache_locked() -> bool:
	for cell in _kinds.keys():
		if str(_kinds[cell]) != "cache":
			continue
		var saved: Dictionary = _state.get(cell, {})
		if not bool(saved.get("opened", false)):
			return true
	return false


func _floor_has(kind: String) -> bool:
	for value in _kinds.values():
		if str(value) == kind:
			return true
	return false


func _is_boss_shop() -> bool:
	for dir in DOOR_DIRS:
		if _has_room(_cell + dir) and _kind_for(_cell + dir) == "boss":
			return true
	return false


func _spawn_curse(saved: Dictionary) -> void:
	if bool(saved.get("rewarded", false)):
		return
	saved["rewarded"] = true
	_player.call("take_damage", 1, Vector2.ZERO)
	_spawn_pickup(Vector3(0, 0, 0), "scrap", 4)
	_flash("CURSED")
	_state[_cell] = saved


func _spawn_cache(saved: Dictionary) -> void:
	if bool(saved.get("rewarded", false)):
		return
	saved["rewarded"] = true
	_spawn_pickup(Vector3(-0.8, 0, 0), "scrap", 5)
	var prize: Array = POOL.pick_choices(1, Run.rng)
	if not prize.is_empty():
		_spawn_item(Vector3(0.8, 0, 0), prize[0])
	_state[_cell] = saved


func _spawn_secret(outline: PackedVector2Array, seed_value: int, saved: Dictionary) -> void:
	if seed_value % 3 != 0:
		return
	var broken: Array = saved.get("broken", [])
	if broken.has("secret"):
		return
	var bounds := _outline_bounds(outline)
	var at := Vector3(bounds.position.x + 1.6, 0.0, bounds.position.y + 1.6)
	if not _inside(outline, Vector2(at.x, at.z)):
		at = Vector3(0, 0, bounds.position.y + 1.8)
	var prop: StaticBody3D = BreakableScript.new() as StaticBody3D
	prop.name = "Secret"
	prop.call("setup", "secret", "secret")
	add_child(prop)
	prop.global_position = at
	prop.smashed.connect(_on_smashed.bind("secret"))
	_content.append(prop)


func _spawn_hazards(outline: PackedVector2Array, seed_value: int) -> void:
	if seed_value % 2 != 0:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value + 3
	var spots: Array[Vector3] = []
	for i in range(2):
		var plate: Area3D = HazardScript.new() as Area3D
		add_child(plate)
		plate.global_position = _enemy_spot(outline, rng, spots)
		_content.append(plate)


func _spawn_mimic(outline: PackedVector2Array, seed_value: int, saved: Dictionary) -> void:
	if seed_value % 4 != 0:
		return
	var broken: Array = saved.get("broken", [])
	if broken.has("mimic"):
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value + 11
	var spots: Array[Vector3] = []
	var prop: StaticBody3D = BreakableScript.new() as StaticBody3D
	prop.name = "Mimic"
	prop.call("setup", "mimic", "mimic")
	add_child(prop)
	prop.global_position = _enemy_spot(outline, rng, spots)
	prop.smashed.connect(_on_smashed.bind("mimic"))
	_content.append(prop)


func reveal_mimic(at: Vector3) -> void:
	var enemy: Node3D = SPIDER_SCENE.instantiate() as Node3D
	enemy.name = "MimicSpider"
	add_child(enemy)
	enemy.global_position = at
	if enemy.has_signal("died"):
		enemy.died.connect(_on_enemy_died.bind(enemy))
	_enemies.append(enemy)
	_locked = true
	_cleared.erase(_cell)
	_flash("MIMIC")


func spawn_secret_loot(at: Vector3) -> void:
	_spawn_pickup(at, "scrap", 4)
	if Run.rng.randf() < 0.5:
		_spawn_pickup(at + Vector3(0.5, 0, 0), "health", 1)


## Everything close to an exploding barrel is hurt: enemies, the player, and other props a moment later.
func barrel_blast(at: Vector3, radius: float) -> void:
	var origin := Vector2(at.x, at.z)
	for node in get_tree().get_nodes_in_group("enemy"):
		var body := node as Node3D
		if body == null or not body.has_method("take_damage"):
			continue
		var offset := Vector2(body.global_position.x, body.global_position.z) - origin
		if offset.length() <= radius:
			body.call("take_damage", BLAST_ENEMY_DAMAGE, offset.normalized(), 160.0)
	if _player != null and _flat_distance(at) <= radius:
		_player.call("take_damage", BLAST_PLAYER_DAMAGE, Vector2.ZERO)
	for node in get_tree().get_nodes_in_group("breakable"):
		var prop := node as Node3D
		var offset := Vector2(prop.global_position.x, prop.global_position.z) - origin
		if offset.length() > 0.01 and offset.length() <= radius:
			_blast_prop(prop, offset.normalized())

func _blast_prop(prop: Node3D, away: Vector2) -> void:
	await get_tree().create_timer(BLAST_CHAIN_DELAY, false, true).timeout
	if is_instance_valid(prop) and not prop.is_queued_for_deletion():
		prop.call("take_damage", BLAST_ENEMY_DAMAGE, away)


func _reroll_choices() -> void:
	var saved: Dictionary = _room_state()
	if int(saved.get("taken", -1)) >= 0:
		return
	if not Run.spend_scrap(3):
		_flash("NEED 3 SCRAP")
		return
	saved["choices"] = POOL.pick_choices(2, Run.rng)
	_state[_cell] = saved
	for stand in _stands:
		var node: Node = stand.get("node") as Node
		if node != null and is_instance_valid(node):
			node.queue_free()
	_stands.clear()
	_spawn_item_room(saved)
	_flash("REROLLED")


func _spawn_market(saved: Dictionary) -> void:
	if bool(saved.get("market_sold", false)):
		return
	var choice: Dictionary = saved.get("market", {})
	if choice.is_empty():
		var picks: Array = POOL.pick_choices(1, Run.rng)
		if picks.is_empty():
			return
		choice = picks[0]
		saved["market"] = choice
		_state[_cell] = saved
	var stand: Node3D = StandScript.new() as Node3D
	var look: String = "chip" if str(choice.get("kind", "")) != "weapon" else "weapon"
	var weapon_id: String = ""
	var data: Resource = choice.get("data") as Resource
	if data != null:
		weapon_id = data.resource_path.get_file().get_basename()
	stand.call("setup", look, "%s  1 HEART" % str(choice.get("display_name", "ITEM")).to_upper(), weapon_id)
	add_child(stand)
	stand.global_position = Vector3(0, 0, 2.6)
	_content.append(stand)
	_stands.append({"node": stand, "kind": "market", "choice": choice})


func _buy_market(stand: Dictionary) -> void:
	if int(_player.get("health")) <= 2:
		_flash("NEED MORE HEALTH")
		return
	var choice: Dictionary = stand.get("choice", {})
	var pickup: Area3D = PickupScript.new() as Area3D
	pickup.call("setup", "item", 1, true, choice)
	if not pickup.call("_grant", _player):
		pickup.free()
		_flash("CAN'T TAKE")
		return
	pickup.free()
	_player.call("take_damage", 2, Vector2.ZERO)
	var saved: Dictionary = _room_state()
	saved["market_sold"] = true
	_state[_cell] = saved
	var node: Node = stand.get("node") as Node
	if node != null:
		node.queue_free()
	_stands.erase(stand)
	_flash("BOUGHT %s" % str(choice.get("display_name", "ITEM")).to_upper())


func spawn_break_drop(at: Vector3, always_scrap: bool) -> void:
	if always_scrap:
		_spawn_pickup(at, "scrap", Run.rng.randi_range(2, 4))
		return
	var drops: Array = BREAK_DROPS.roll(Run.rng)
	for drop in drops:
		_spawn_pickup(at, _drop_kind(drop), int(drop.get("amount", 1)))
	if Run.rng.randf() < 0.18:
		_spawn_pickup(at + Vector3(0.4, 0, 0), "ammo", 1)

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
	if taken < 0:
		var reroll: Node3D = StandScript.new() as Node3D
		reroll.call("setup", "chip", "REROLL  3", "")
		add_child(reroll)
		reroll.global_position = Vector3(0, 0, 2.4)
		_content.append(reroll)
		_stands.append({"node": reroll, "kind": "reroll"})

func _spawn_shop(saved: Dictionary) -> void:
	var sold: Array = saved.get("sold", [])
	if not saved.has("stocked"):
		var rolled: Array = []
		for i in STOCK.items.size():
			if STOCK.items[i] != null and Run.rng.randf() < float(STOCK.items[i].get("chance")):
				rolled.append(i)
		saved["stocked"] = rolled
	var stocked: Array = saved["stocked"]
	for spot in stocked.size():
		var i: int = int(stocked[spot])
		var data: Resource = STOCK.items[i]
		if sold.has(i):
			continue
		var stand: Node3D = StandScript.new() as Node3D
		var kind_id: int = int(data.get("kind"))
		var look_kind: String = "weapon"
		var weapon_id: String = ""
		if kind_id == 0:
			look_kind = "half" if int(data.get("heal_amount")) < 2 else "heart"
		elif kind_id == 2:
			look_kind = "cyber"
			var cyber: Resource = data.get("cybernetic") as Resource
			if cyber != null:
				weapon_id = cyber.resource_path.get_file().get_basename()
		elif kind_id == 3:
			look_kind = "module"
		else:
			var weapon: Resource = data.get("weapon") as Resource
			if weapon != null:
				weapon_id = weapon.resource_path.get_file().get_basename()
		stand.call("setup", look_kind, "%s  %d" % [str(data.get("display_name")).to_upper(), _shop_price(int(data.get("price")))], weapon_id)
		add_child(stand)
		stand.global_position = Vector3((spot - (stocked.size() - 1) * 0.5) * SHOP_GAP, 0, 0)
		_content.append(stand)
		_stands.append({"node": stand, "kind": "shop", "index": i, "data": data})
	if _is_boss_shop():
		_spawn_market(saved)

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
	$Hud.show_prompt(_stand_prompt(best, node))
	if Input.is_action_just_pressed("interact"):
		_use_stand(best)

func _stand_prompt(stand: Dictionary, node: Node3D) -> String:
	var text: String = "E  %s" % str(node.get("label_text"))
	var detail: String = ""
	var stand_kind: String = str(stand.get("kind", ""))
	if stand_kind == "item" or stand_kind == "market":
		detail = str(stand.get("choice", {}).get("description", ""))
	elif stand_kind == "reroll":
		detail = "Replace both choices."
	else:
		var data: Resource = stand.get("data") as Resource
		if data != null:
			var weapon: Resource = data.get("weapon") as Resource
			var cyber: Resource = data.get("cybernetic") as Resource
			if weapon != null:
				detail = POOL._weapon_text(weapon)
			elif cyber != null:
				detail = str(cyber.get("description"))
			elif int(data.get("kind")) == 0:
				detail = "Restores %d half-hearts." % int(data.get("heal_amount"))
			elif int(data.get("kind")) == 3:
				detail = "Adds one empty heart and heals half a heart."
	if detail.is_empty():
		return text
	return "%s\n%s" % [text, detail]


func drop_weapon(data: Resource, at: Vector3) -> void:
	if data == null or _in_lounge or _layout == null:
		return
	var choice: Dictionary = {
		"kind": "weapon",
		"display_name": str(data.get("display_name")),
		"description": POOL._weapon_text(data),
		"data": data,
	}
	_spawn_item(at + Vector3(0.8, 0, 0.4), choice)


func _use_stand(stand: Dictionary) -> void:
	var stand_kind: String = str(stand.get("kind", ""))
	if stand_kind == "shop":
		_buy(stand)
	elif stand_kind == "reroll":
		_reroll_choices()
	elif stand_kind == "market":
		_buy_market(stand)
	else:
		_take_choice(stand)

func _shop_price(price: int) -> int:
	var discount: float = float(_player.get("shop_discount"))
	if discount <= 0.0:
		return price
	return maxi(1, int(round(float(price) * (1.0 - discount))))


func _buy(stand: Dictionary) -> void:
	var data: Resource = stand.get("data") as Resource
	var index: int = int(stand.get("index", -1))
	if data == null:
		return
	var kind_id: int = int(data.get("kind"))
	var health_item: bool = kind_id == 0
	var price: int = _shop_price(int(data.get("price")))
	if health_item and not _player.can_heal():
		_flash("HEALTH FULL")
		return
	if kind_id == 3 and not _player.can_add_heart():
		_flash("MAX HEARTS")
		return
	var cyber: Resource = data.get("cybernetic") as Resource
	if kind_id == 2 and _owns_cyber(cyber):
		_flash("ALREADY OWNED")
		return
	if not Run.spend_scrap(price):
		_flash("NEED %d SCRAP" % price)
		return
	var granted: bool = false
	if health_item:
		_player.heal(int(data.get("heal_amount")))
		granted = true
	elif kind_id == 1 and data.get("weapon") != null:
		$Player/Weapon.call("set_weapon", data.get("weapon"), true)
		granted = true
	elif kind_id == 2 and cyber != null and _player.has_method("equip_cybernetic"):
		_player.call("equip_cybernetic", cyber)
		Run.add_cybernetic(cyber)
		granted = true
	elif kind_id == 3:
		granted = _player.add_health_module()
	if not granted:
		Run.add_scrap(price)
		_flash("CAN'T BUY")
		return
	Sfx.play(self, Sfx.PICKUP, "PickupSfx")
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
	Sfx.play(self, Sfx.PICKUP, "PickupSfx")
	var saved: Dictionary = _room_state()
	saved["taken"] = index
	_state[_cell] = saved
	for other in _stands:
		var node: Node = other.get("node") as Node
		if node != null and is_instance_valid(node):
			node.queue_free()
	_stands.clear()
	_flash("TOOK %s" % str(choice.get("display_name", "ITEM")).to_upper())

func on_item_taken(_item: Dictionary) -> void:
	if _in_lounge or _layout == null or _kind_for(_cell) != "boss":
		return
	if _floor_clear_left >= 0.0:
		return
	_show_run_summary("FLOOR CLEAR")
	_floor_clear_left = 2.8

func _owns_cyber(cyber: Resource) -> bool:
	if cyber == null:
		return false
	for owned in Run.cybernetics:
		if owned == cyber or (owned != null and not str(owned.resource_path).is_empty() and owned.resource_path == cyber.resource_path):
			return true
	return false

func _play_floor_music() -> void:
	if _music != null:
		_music.call("play_location", "floor_1")

func _stop_music() -> void:
	if _music != null:
		_music.call("stop_music")

func _show_run_summary(title: String) -> void:
	var seconds: int = 0
	if _run_started_msec > 0:
		seconds = int((Time.get_ticks_msec() - _run_started_msec) / 1000)
	$Hud.show_summary("%s\nROOMS %d\nKILLS %d\nSCRAP %d\nTIME %d:%02d" % [title, _visited.size(), Run.kills, Run.scrap_earned, seconds / 60, seconds % 60])


func _flash(text: String) -> void:
	_prompt_left = 1.4
	$Hud.show_prompt(text)

func _spawn_pickup(at: Vector3, kind: String, amount: int, item: Dictionary = {}, needs_interact: bool = false) -> void:
	var pickup: Area3D = PickupScript.new() as Area3D
	pickup.call("setup", kind, amount, needs_interact, item)
	add_child(pickup)
	pickup.global_position = _beside_hole(Vector3(at.x, 0, at.z))
	_content.append(pickup)
	if kind in ["key", "battery", "container", "module", "shield", "ammo"]:
		_flash("HEALTH MODULE" if kind == "module" else kind.to_upper())

## Flyers can die over a hole. Their drops land at its rim, where the player can reach them.
func _beside_hole(at: Vector3) -> Vector3:
	for hole in _holes:
		var out: Vector3 = at - hole.at
		var rim: float = float(hole.radius) + HOLE_DROP_GAP
		if out.length() < rim:
			var way: Vector3 = _player.global_position - hole.at if out.length() < 0.05 else out
			way.y = 0.0
			return hole.at + way.normalized() * rim
	return at

func _spawn_item(at: Vector3, choice: Dictionary) -> void:
	_spawn_pickup(at, "item", 1, choice, true)

func _spawn_slick(at: Vector3, fresh: bool = false) -> void:
	var slick: Area3D = SlickScript.new() as Area3D
	slick.set("fresh", fresh)
	add_child(slick)
	slick.call("place", at)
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
	var shown: bool = not _in_lounge and not _locked
	$Hud.set_minimap(visited, _kinds, _cell, cells, shown)
