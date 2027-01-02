extends Node3D
## 3D floor host. The lounge starts the run. One room is built at a time.

const Graphics := preload("res://scripts/autoload/graphics.gd")
const FloorGeneratorScript := preload("res://scripts/floor/floor_generator.gd")
const PickupScript := preload("res://scripts/render/test_pickup.gd")
const BreakableScript := preload("res://scripts/render/test_breakable.gd")
const SlickScript := preload("res://scripts/render/test_slick.gd")
const StandScript := preload("res://scripts/render/test_stand.gd")
const HatchScript := preload("res://scripts/render/test_hatch.gd")
const ChallengeScript := preload("res://scripts/render/test_challenge.gd")
const MalwareWheel := preload("res://scripts/render/malware_wheel.gd")
const MalwareRoom := preload("res://scripts/render/malware_room.gd")
const Merchant := preload("res://scripts/render/test_merchant.gd")
const ItemPopup := preload("res://scripts/render/hud/item_popup.gd")
const BossCase := preload("res://scripts/render/hud/boss_case.gd")
const PauseScript := preload("res://scripts/render/test_pause.gd")
const TouchControls := preload("res://scripts/render/hud/touch_controls.gd")
const PortalScript := preload("res://scripts/render/test_portal.gd")
const MenuScene: PackedScene = preload("res://scenes/render/test_main_menu.tscn")
const Scale := preload("res://scripts/render/world_scale.gd")
const Sfx := preload("res://scripts/render/test_sfx.gd")
const CURSOR: Texture2D = preload("res://assets/ui/cursor.png")
const CURSOR_HAND: Texture2D = preload("res://assets/ui/cursor_hand.png")
const MusicScript := preload("res://scripts/audio/location_music.gd")
const FIGHT_MUSIC: Array[String] = ["boss", "miniboss", "challenge"]
const Foe := preload("res://scripts/render/foes/foe.gd")
const FoeData := preload("res://scripts/render/foes/foe_data.gd")
const FoeFx := preload("res://scripts/render/foes/foe_fx.gd")
const SPIDER_SCENE: PackedScene = preload("res://scenes/render/test_spider.tscn")
const DRONE_SCENE: PackedScene = preload("res://scenes/render/test_drone.tscn")
const LASER_SCENE: PackedScene = preload("res://scenes/render/test_laser.tscn")
const FloorLoader := preload("res://scripts/render/floor_loader.gd")
const BreakFx := preload("res://scripts/render/test_break_fx.gd")
const EnvDoorGlow := preload("res://scripts/render/env/env_door_glow.gd")
const REWARDS: RoomClearRewards = preload("res://data/rewards/room_clear.tres")
const POOL: ItemPool = preload("res://data/items/floor_1_item_pool.tres")
const STOCK: ShopStock = preload("res://data/shops/floor_1_shop.tres")
const RobotParts := preload("res://scripts/render/robot/robot_parts.gd")
## Extra heart container from a dead boss.
const BOSS_HEART_CHANCE := 0.5
## Uncommon malware pedestal after a boss. Taking it costs a heart slot.
const BOSS_MALWARE_CHANCE := 0.12
## What the touch button says at each kind of stand. The rest are for sale.
const STAND_VERBS: Dictionary = {"item": "TAKE", "malware": "TAKE", "reroll": "REROLL", "merchant": "TALK"}
const ENEMY_DROPS: DropTable = preload("res://data/drops/enemy_basic.tres")
const BREAK_DROPS: DropTable = preload("res://data/drops/breakable_basic.tres")
## Rooms with more props than this drop loot less often from each one, so a full room pays about the same.
const FULL_LOOT_PROPS := 6.0
const PISTOL: Resource = preload("res://data/weapons/pistol.tres")
const DOOR_DIRS: Array[Vector2i] = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
const SPIDER_COUNT: int = 3
const DRONE_COUNT: int = 2
## Chance of a key from each enemy, and from clearing a fight while a locked room waits.
const ENEMY_KEY_CHANCE: float = 0.03
const CLEAR_KEY_CHANCE: float = 0.10
const ENEMY_WALL_GAP: float = 1.3
const RIM_DROP_GAP: float = 0.45
const DROP_WALL_GAP: float = 0.5
## Doors stand open for this long after the player walks into a fight, then slam.
const SLAM_WAIT: float = 0.35
const SLAM_TIME: float = 0.13
const SLAM_SETTLE: float = 0.24
const DOOR_OPEN_TIME: float = 0.42
## The closing slide starts this long before the doors slam, in seconds.
const SLAM_LEAD: float = 0.16
## A door that closes at its own pace lands softer than a slam, in decibels.
const SOFT_BANG: float = -7.0
## The lock turns for this long before the door moves.
const UNLOCK_TIME: float = 0.34
const UNLOCK_RANGE: float = 1.6
const GUIDE_REACH: float = 1.8
const GUIDE_WIDTH: float = 1.6
const GUIDE_SPEED: float = 4.5
## How far inside a door's point the player has stepped into its threshold. Walls stop feet 0.82 m inside it.
const DOOR_STEP: float = 0.55
## An open door hangs this far up, clear of the doorway.
const DOOR_LIFT: float = 2.12
const BOSS_REACH: float = 7.0
## A locked room holds one of these: a heart, half a heart, or scrap.
const LOCKED_DROPS: Array[Array] = [["health", 2], ["health", 1], ["scrap", 5]]
const TAKE_RANGE: float = 1.8
## The counter keeps the player further from the merchant than from a stand.
const TALK_RANGE: float = 2.6
## Props in a room with a fight, and in a quiet one. A few seeded extras are added to fights.
const KIT_PROPS: Dictionary = {
	"clinic": ["clinic-case", "clinic-cases", "clinic-cart", "clinic-bin", "clinic-monitor"],
	"vault": ["vault-case", "vault-cases", "vault-ups", "vault-cart"],
}
const Hub := preload("res://scripts/render/test_hub.gd")
const HubNotice := preload("res://scripts/render/hud/hub_notice.gd")
const BossIntro := preload("res://scripts/render/hud/boss_intro.gd")
const HUB_PROMPT := "NORTH: START RUN    WEST: ARMOURY    EAST: ARCHIVE"
const Wing := preload("res://scripts/render/hub_wing.gd")
const ArchiveScreen := preload("res://scripts/render/hud/archive_screen.gd")
const ArmouryScreen := preload("res://scripts/render/hud/armoury_screen.gd")
const BenchScreen := preload("res://scripts/render/hud/bench_screen.gd")
## Size of the boss portals and how far each stands from the middle of the pair.
const PORTAL_SIZE := 0.85
const PORTAL_GAP := 4.0
const Sheet := preload("res://scripts/render/hud/character_sheet.gd")
const Records := preload("res://scripts/autoload/run_records.gd")
const AcidScript := preload("res://scripts/render/test_acid.gd")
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
## The side room of the lounge the player is in, or empty.
var _wing: String = ""
var _archive: ArchiveScreen
var _armoury: ArmouryScreen
var _bench: BenchScreen
## The run that just ended, waiting to be shown.
var _ended: Dictionary = {}
var _visited: Dictionary = {}
var _kinds: Dictionary = {}
var _state: Dictionary = {}
var _content: Array[Node] = []
var _stands: Array[Dictionary] = []
var _reroll_dismissed: bool = false
## Shop hatches in this room, by slot.
var _hatches: Dictionary = {}
## Runs the waves of the challenge room the player is in.
var _challenge: Node3D
## Each entry is {"kind", "at", "turn"}. The same room always gets the same ones.
var _props: Array[Dictionary] = []
## Debris left by broken props, one holder per room so it is still there on return.
var _debris: Dictionary = {}
var _debris_outline := PackedVector2Array()
## Holes and fixed furniture, as {at, radius}.
var _blocked: Array[Dictionary] = []
var _middle: Vector3 = Vector3.ZERO
var _stash: Vector3 = Vector3.ZERO
var _death_left: float = -1.0
var _pause: CanvasLayer
var _popup: ItemPopup
var _case: BossCase
var _notice: HubNotice
## True while a boss drop is waiting for the case overlay and the collect screen.
var _boss_payout := false
var _intro: BossIntro
var _menu: CanvasLayer
var _touch: TouchControls
var _prompt_left: float = 0.0
## True while the interact button belongs to a stand, so it does not also pick up what lies beside it.
var stand_in_reach: bool = false
var _on_main_menu: bool = false
## True while a boss test fight is on. Death and the lounge button return to the menu.
var _boss_test: bool = false
## True while a level pick is on. Death and the lounge button return to the menu.
var _level_test: bool = false
var _floor_clear_left: float = -1.0
var _entry_dir: Vector2i = Vector2i(0, 1)
var _portal: Node3D
## The portal back to the workshop. The same as `_portal` after the last floor.
var _home: Node3D
var _biome: String = "forge"
## Floors played this run, in order.
var _floors_done: Array[String] = []
var _music: Node
var _loader: FloorLoader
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
	_pause.set("player", _player)
	add_child(_pause)
	_pause.lounge_requested.connect(_on_pause_lounge)
	_pause.main_menu_requested.connect(_show_main_menu)
	_pause.visibility_changed.connect(func() -> void: $Hud.visible = not _pause.visible and not _on_main_menu)
	_menu = MenuScene.instantiate() as CanvasLayer
	_menu.name = "MainMenu"
	add_child(_menu)
	_menu.start_requested.connect(_on_menu_start)
	_menu.test_requested.connect(_on_menu_test)
	_menu.boss_test_requested.connect(_on_menu_boss)
	_menu.level_select_requested.connect(_on_menu_level)
	_menu.tutorial_requested.connect(play_cutscene)
	_menu.quit_requested.connect(_on_menu_quit)
	_touch = TouchControls.new()
	_touch.name = "Touch"
	add_child(_touch)
	_touch.pause_pressed.connect(func() -> void:
		_pause.pause())
	_touch.touch_changed.connect(_on_touch_changed)
	_touch.setup(_player, hud)
	hud.reroll_purchased.connect(_reroll_shop)
	hud.reroll_dismissed.connect(_dismiss_reroll)
	_popup = ItemPopup.new()
	_popup.name = "ItemPopup"
	add_child(_popup)
	_popup.closed.connect(_on_popup_closed)
	_case = BossCase.new()
	_case.name = "BossCase"
	add_child(_case)
	_case.finished.connect(_on_boss_case_finished)
	_notice = HubNotice.new()
	_notice.name = "HubNotice"
	add_child(_notice)
	_notice.closed.connect(_on_popup_closed)
	_archive = ArchiveScreen.new()
	_archive.name = "Archive"
	add_child(_archive)
	_archive.closed.connect(_on_archive_closed)
	_archive.again.connect(_on_archive_again)
	_armoury = ArmouryScreen.new()
	_armoury.name = "Armoury"
	_armoury.player = _player
	add_child(_armoury)
	_armoury.wear.connect(_wear)
	_armoury.closed.connect(_on_popup_closed)
	_bench = BenchScreen.new()
	_bench.name = "Bench"
	_bench.player = _player
	add_child(_bench)
	_bench.wear.connect(_wear)
	_bench.painted.connect(_repaint)
	_bench.closed.connect(_on_popup_closed)
	_intro = BossIntro.new()
	_intro.name = "BossIntro"
	add_child(_intro)
	_intro.closed.connect(_on_intro_closed)
	_music = MusicScript.new()
	_music.name = "Music"
	_music.set("volume_db", -14.0)
	add_child(_music)
	_loader = FloorLoader.new()
	_loader.name = "Loader"
	add_child(_loader)
	Graphics.live.attach(self)
	var feel = load("res://scripts/render/hit_feel.gd").new()
	feel.name = "HitFeel"
	add_child(feel)
	get_viewport().gui_focus_changed.connect(Sfx.hover)
	get_tree().node_added.connect(_use_hand_cursor)
	_mark_hand_cursors(self)
	_set_cursor(true)
	_show_main_menu()

func _show_main_menu() -> void:
	Run.end_test()
	Run.end_practice()
	_boss_test = false
	_level_test = false
	_on_main_menu = true
	_stop_cutscene()
	_lesson = -1
	_tutorial_run = false
	_tutorial_exit = false
	if _tutorial != null:
		_tutorial.visible = false
	_in_lounge = false
	_death_left = -1.0
	_boss_payout = false
	_popup.close()
	_case.close()
	_notice.close()
	_ended = {}
	_wing = ""
	_archive.close()
	_armoury.close()
	_bench.close()
	_player.set("safe", false)
	_intro.close()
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
	_drop_debris()
	_cleared.clear()
	_visited.clear()
	_kinds.clear()
	Run.reset()
	_player.call("revive")
	$Player/Weapon.call("set_weapon", PISTOL)
	_drop_portal()
	_player.visible = false
	_player.process_mode = Node.PROCESS_MODE_DISABLED
	$Hud.visible = false
	_floor_clear_left = -1.0
	_music.call("play_menu")
	_menu.call("show_menu")

func _on_menu_test() -> void:
	Run.begin_test()
	_on_menu_start()

## Jumps straight to one boss. Pistol only, no chips, mods or cybernetics. Saves nothing.
func _on_menu_boss(biome: String) -> void:
	Run.begin_practice()
	_level_test = false
	Sfx.cue(self, "ui-start", -5.0, 1.0, 0.0)
	_menu.call("hide_menu")
	_on_main_menu = false
	_boss_test = true
	_in_lounge = false
	_player.visible = true
	_player.process_mode = Node.PROCESS_MODE_INHERIT
	$Hud.visible = true
	_pause.call("set_allow_pause", true)
	_pause.set("in_lounge", false)
	_player.set("safe", false)
	_wing = ""
	_drop_debris()
	_biome = biome if FoeData.FLOORS.has(biome) else "forge"
	EnvPanels.use_biome(_biome)
	_run_seed = int(Time.get_unix_time_from_system())
	Run.set_run_seed(_run_seed)
	var rng := RandomNumberGenerator.new()
	rng.seed = _run_seed
	_layout = FloorGeneratorScript.generate(rng, true)
	_floors_done = [_biome]
	_read_layout()
	Run.reset()
	_player.call("revive")
	$Player/Weapon.call("set_weapon", PISTOL)
	$Player/Weapon.call("fill_magazine")
	_player.set("_foe_owed", 0.0)
	_play_floor_music()
	$Hud.set_data_home(false)
	_pause.set("run_seed", _run_seed)
	$Hud.hide_summary()
	_begin_floor(true, _enter_boss_room)

## Starts one chosen floor. Saves nothing.
func _on_menu_level(biome: String) -> void:
	Run.begin_practice()
	Sfx.cue(self, "ui-start", -5.0, 1.0, 0.0)
	_menu.call("hide_menu")
	_on_main_menu = false
	_boss_test = false
	_level_test = true
	_in_lounge = true
	_player.visible = true
	_player.process_mode = Node.PROCESS_MODE_INHERIT
	$Hud.visible = true
	_pause.call("set_allow_pause", true)
	_pause.set("in_lounge", false)
	_start_floor(true, biome if FoeData.FLOORS.has(biome) else "forge")

func _enter_boss_room() -> void:
	var boss: Vector2i = _layout.start_cell
	for cell: Vector2i in _layout.cells:
		if _kind_for(cell) == "boss":
			boss = cell
			break
	_cell = boss
	var from_dir := Vector2i(0, 1)
	for dir in DOOR_DIRS:
		if _has_room(boss + dir):
			from_dir = dir
			break
	_enter_room(from_dir, false)

func _on_menu_start() -> void:
	if not Run.test_mode:
		Run.end_test()
	Sfx.cue(self, "ui-start", -5.0, 1.0, 0.0)
	_menu.call("hide_menu")
	_on_main_menu = false
	_player.visible = true
	_player.process_mode = Node.PROCESS_MODE_INHERIT
	$Hud.visible = true
	_pause.call("set_allow_pause", true)
	_enter_lounge()

func _on_menu_quit() -> void:
	get_tree().quit()

func _set_cursor(on: bool) -> void:
	if on:
		Input.set_custom_mouse_cursor(CURSOR, Input.CURSOR_ARROW, Vector2(32, 0))
		Input.set_custom_mouse_cursor(CURSOR_HAND, Input.CURSOR_POINTING_HAND, Vector2(14, 0))
	else:
		Input.set_custom_mouse_cursor(null, Input.CURSOR_ARROW)
		Input.set_custom_mouse_cursor(null, Input.CURSOR_POINTING_HAND)

func _use_hand_cursor(node: Node) -> void:
	if node is BaseButton:
		(node as Control).mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

func _mark_hand_cursors(node: Node) -> void:
	_use_hand_cursor(node)
	for child in node.get_children():
		_mark_hand_cursors(child)

func _on_touch_changed(on: bool) -> void:
	_set_cursor(not on)
	$Hud.set_touch(on)
	_pause.set_touch(on)
	_popup.touch = on
	_case.touch = on
	_notice.touch = on
	_archive.touch = on
	_armoury.touch = on
	_bench.touch = on
	TouchControls.fit_menu(_menu, on)

func _on_pause_lounge() -> void:
	if _on_main_menu or _in_lounge:
		return
	if _boss_test or _level_test:
		_show_main_menu()
		return
	_enter_lounge()

func _enter_lounge() -> void:
	_intro.close()
	_save_room()
	_in_lounge = true
	_ended = {}
	_player.set("foe_extra", 0.0)
	_player.set("_foe_owed", 0.0)
	_player.set("safe", true)
	_biome = "forge"
	EnvPanels.use_biome("forge")
	_death_left = -1.0
	_locked = false
	_layout = null
	_state.clear()
	_drop_debris()
	_cleared.clear()
	_visited.clear()
	_kinds.clear()
	Run.reset()
	_player.call("revive")
	_wear({})
	$Hud.set_data_home(true)
	_pause.set("in_lounge", true)
	_floor_clear_left = -1.0
	_music.call("play_lounge")
	_pause.set("run_seed", 0)
	$Hud.hide_summary()
	_build_lounge()

func _build_lounge(from: String = "") -> void:
	if from == "armoury":
		# Armoury gear comes off at the door.
		_wear({})
	_wing = ""
	_drop_debris()
	_drop_portal()
	_wipe_content()
	EnvRoom.clear(self)
	_clear_enemies()
	_doors.clear()
	_grace = 0.45
	var outline := PackedVector2Array(Hub.OUTLINE)
	var doors: Array = [{"position": Hub.GATE, "dir": Vector2i(0, -1)}]
	for wing: String in Hub.WINGS:
		doors.append({"position": Hub.WINGS[wing].at, "dir": Hub.WINGS[wing].dir, "wing": wing})
	_player.global_position = Hub.SPAWN
	_fit_lounge(outline)
	var built: Dictionary = EnvRoom.build(self, outline, doors, 4, "factory", "plant")
	for i in built.doors.size():
		var item: Dictionary = built.doors[i]
		item.open = 0.0
		item["wing"] = str(doors[i].get("wing", ""))
		if from != "" and item.wing == from:
			_step_in(item)
		_doors.append(item)
	var hub := Hub.new()
	hub.name = "EnvLounge"
	add_child(hub)
	_stands.append_array(hub.build(self))
	EnvLights.bake(self)
	EnvRoom.Batch.merge(self)
	$Hud.set_room("WORKSHOP")
	$Hud.set_minimap([], {}, Vector2i.ZERO, [], false)
	_prompt_left = 0.0
	$Hud.show_prompt(HUB_PROMPT)

func _build_wing(which: String) -> void:
	_wing = which
	_drop_debris()
	_wipe_content()
	EnvRoom.clear(self)
	_clear_enemies()
	_doors.clear()
	_grace = 0.45
	var outline := Wing.outline(which)
	_fit_lounge(outline)
	var built: Dictionary = EnvRoom.build(self, outline, Wing.doors(which), 4, "lounge", which)
	for item in built.doors:
		item.open = 0.0
		item["wing"] = "home"
		_step_in(item)
		_doors.append(item)
	var wing := Wing.new()
	wing.name = "EnvLounge"
	wing.which = which
	add_child(wing)
	_stands.append_array(wing.build(self))
	_blocked.assign(wing.blocked)
	_enemies.append_array(wing.dummies)
	EnvLights.bake(self)
	EnvRoom.Batch.merge(self)
	$Hud.set_room(Wing.ROOMS[which].title)
	_prompt_left = 0.0
	$Hud.show_prompt(Wing.ROOMS[which].prompt)

func _fit_lounge(outline: PackedVector2Array) -> void:
	_debris_outline = outline
	_blocked.clear()
	_props.clear()
	_middle = Vector3.ZERO

func _step_in(door: Dictionary) -> void:
	door.open = 1.0
	_player.global_position = door.at - door.outward * 2.0
	_player.global_position.y = 0.0

func _lounge_prompt() -> String:
	return HUB_PROMPT if _wing == "" else str(Wing.ROOMS[_wing].prompt)

## Dresses the player in armoury gear. A build that names no chips or weapon uses the saved loadout.
func _wear(build: Dictionary) -> void:
	if not _in_lounge:
		return
	Sfx.muted = true
	Run.reset()
	_player.call("revive")
	for chip in Records.items(build if build.has("chips") else {"chips": Run.records.start_mods()}, "chips"):
		_player.call("equip_chip", chip)
	for cyber in Records.items(build, "cybernetics"):
		_player.call("equip_cybernetic", cyber)
		Run.add_cybernetic(cyber)
	$Player/Weapon.call("set_weapon", Records.weapon(build) if build.has("weapon") else Run.records.start_weapon())
	$Player/Weapon.call("fill_magazine")
	Sfx.muted = false


func _repaint() -> void:
	_player.call("repaint")
	var hub := get_node_or_null("EnvLounge")
	if hub != null and hub.has_method("repaint"):
		hub.call("repaint")
	var Plant := preload("res://scripts/render/env/plant_kit.gd")
	Plant.paint_scrap_robots(self)
	var gun: Resource = $Player/Weapon.get("weapon")
	$Hud.call("_on_weapon", str(gun.get("display_name")), gun.resource_path.get_file().get_basename())

func _start_floor(load_first: bool = false, forced: String = "") -> void:
	# Nothing from the armoury leaves the lounge.
	_wear({})
	_player.set("safe", false)
	_wing = ""
	_drop_debris()
	_in_lounge = false
	_pause.set("in_lounge", false)
	_run_seed = int(Time.get_unix_time_from_system())
	Run.set_run_seed(_run_seed)
	var rng := RandomNumberGenerator.new()
	rng.seed = _run_seed
	_layout = FloorGeneratorScript.generate(rng, true)
	var pick := RandomNumberGenerator.new()
	pick.seed = _run_seed + 17
	var biomes: Array[String] = _all_floors()
	_biome = forced if forced != "" and biomes.has(forced) else biomes[pick.randi_range(0, biomes.size() - 1)]
	if forced != "":
		EnvPanels.use_biome(_biome)
	_floors_done = [_biome]
	_read_layout()
	_player.set("_foe_owed", 0.0)
	_play_floor_music()
	if not Run.practice:
		Run.stats.begin(EnvBiome.title(_biome))
	Run.note_held($Player/Weapon.weapon)
	$Hud.set_data_home(false)
	_pause.set("run_seed", _run_seed)
	$Hud.hide_summary()
	_begin_floor(load_first, func() -> void:
		_enter_room(Vector2i(0, 1))
		Sfx.cue(self, "floor-start", -6.0, 1.0, 0.0))

## Enters the first room of a floor, behind the loading screen when `load_first` is set.
func _begin_floor(load_first: bool, enter: Callable) -> void:
	if not load_first:
		enter.call()
		return
	_drop_portal()
	_wipe_content()
	_clear_enemies()
	_doors.clear()
	_pause.call("set_allow_pause", false)
	_player.process_mode = Node.PROCESS_MODE_DISABLED
	# One room of each look, and a few fights for their props.
	var rooms: Array[Callable] = []
	var seen: Dictionary = {}
	for cell: Vector2i in _layout.cells:
		if cell == _layout.start_cell:
			continue
		var kind := _kind_for(cell)
		var look := kind if kind in EnvShapes.SPECIAL else "fight"
		if int(seen.get(look, 0)) >= (3 if look == "fight" else 1):
			continue
		seen[look] = int(seen.get(look, 0)) + 1
		rooms.append(_sample_room.bind(cell))
	_intro.warm(FoeData.FLOORS.get(_biome, FoeData.FLOORS.forge).boss)
	_loader.run(self, _biome, EnvBiome.title(_biome), rooms, func() -> void:
		_cell = _layout.start_cell
		_player.process_mode = Node.PROCESS_MODE_INHERIT
		_pause.call("set_allow_pause", true)
		enter.call())

func _sample_room(cell: Vector2i) -> Dictionary:
	_cell = cell
	EnvRoom.clear(self)
	var spec := _room_spec(cell)
	var built: Dictionary = EnvRoom.build(self, spec.outline, spec.doors, int(spec.seed), _theme(), _biome)
	_plan_props(spec.outline, int(spec.seed), true)
	_dress_clutter(spec, built)
	var at := Vector3(built.middle.x, 0.0, built.middle.y)
	_player.global_position = at
	$Camera.call("_snap")
	return {"at": at, "props": _props.map(func(p: Dictionary) -> String: return str(p.kind))}

func _all_floors() -> Array[String]:
	var biomes: Array[String] = ["forge", "undercity", "clinic", "vault"]
	biomes.append_array(EnvPanels.Later.LOOKS.keys())
	return biomes

func _floors_left() -> Array[String]:
	var left: Array[String] = []
	for b in _all_floors():
		if not _floors_done.has(b):
			left.append(b)
	return left

func _read_layout() -> void:
	_cell = _layout.start_cell
	_kinds.clear()
	var cells: Array = _layout.cells
	var kinds: Array = _layout.room_kinds
	for i in range(cells.size()):
		_kinds[cells[i]] = str(kinds[i]) if i < kinds.size() else "combat"

## Moves on to a floor not yet played this run. Gear, scrap and health come along.
func _next_floor(load_first: bool = false) -> void:
	_layout = null
	_wipe_content()
	_state.clear()
	_drop_debris()
	_cleared.clear()
	_visited.clear()
	_locked = false
	var left := _floors_left()
	_biome = left[Run.rng.randi_range(0, left.size() - 1)]
	_floors_done.append(_biome)
	var rng := RandomNumberGenerator.new()
	rng.seed = _run_seed + _floors_done.size() * 7919
	_layout = FloorGeneratorScript.generate(rng, false)
	_read_layout()
	Run.stats.floor_name = EnvBiome.title(_biome)
	_play_floor_music()
	_begin_floor(load_first, func() -> void:
		_player.call("next_floor")
		Sfx.cue(self, "floor-start", -6.0, 1.0, 0.0)
		_enter_room(Vector2i(0, 1))
		_flash("FLOOR %d/%d  %s" % [_floors_done.size(), _all_floors().size(), EnvBiome.title(_biome)])
		_prompt_left = 3.0)

func _enter_room(from_dir: Vector2i, keep: bool = true) -> void:
	_entry_dir = from_dir
	_player.set("foe_extra", FoeData.hurt_extra(_depth()))
	_drop_portal()
	if keep:
		_save_room()
	_wipe_content()
	EnvRoom.clear(self)
	_doors.clear()
	_grace = 1.0
	var spec: Dictionary = _room_spec(_cell)
	EnvRoom.tutorial_clear_press = _tutorial_run and _cell == TUTORIAL_FIGHT
	var built: Dictionary = Factory.build(self, _tutorial_exit) if _tutorial_factory() else EnvRoom.build(self, spec.outline, spec.doors, int(spec.seed), _theme(), _biome)
	EnvRoom.tutorial_clear_press = false
	_blocked.assign(built.blocked)
	_middle = Vector3(built.middle.x, 0.0, built.middle.y)
	_stash = Vector3(built.stash.x, 0.0, built.stash.y)
	for item in built.doors:
		item.open = 0.0 if _needs_key(_cell + item.dir) or _is_way_in(item) else 1.0
		_doors.append(item)
	var entry: Dictionary = _door_for(from_dir)
	if entry.is_empty():
		_player.global_position = _middle
	else:
		var inward: Vector3 = -entry.outward
		_player.global_position = entry.at + inward * 2.4
		_player.global_position.y = 0.0
	$Camera.call("_snap")
	_player.set("safe", true)
	_clear_enemies()
	_plan_props(spec.outline, int(spec.seed), _room_has_fight() or _cell == _layout.start_cell or _kind_for(_cell) == "challenge")
	_dress_clutter(spec, built)
	if _kind_for(_cell) == "malware" or _kind_for(_cell) == "curse":
		for hole in MalwareRoom.dress(self, _middle, spec.doors):
			_blocked.append(hole)
	if not _visited.has(_cell):
		Run.stats.add("visited")
	var fresh_room: bool = not _visited.has(_cell)
	_visited[_cell] = true
	if _player != null and _player.has_method("enter_part_room"):
		_player.call("enter_part_room", fresh_room)
	var kind: String = _kind_for(_cell)
	_locked = not _cleared.has(_cell) and _room_has_fight()
	_slam_wait = SLAM_WAIT if _locked else 0.0
	if _locked:
		_fight_started_msec = Time.get_ticks_msec()
		_fight_hurt = false
		_fight_health = int(_player.get("health"))
		_spawn_enemies(spec.outline, int(spec.seed))
	_spawn_room_content(spec.outline, int(spec.seed), kind)
	if kind == "boss" and bool(_room_state().get("boss_drop", false)):
		if not bool(_room_state().get("boss_paid", false)):
			_finish_boss_payout()
		else:
			_raise_portal(true)
	$Hud.set_room("ASSEMBLY PLANT" if _tutorial_run else "%s  %s %d,%d" % [EnvBiome.title(_biome), kind.to_upper(), _cell.x, _cell.y])
	if _tutorial_run and _lesson >= 0:
		_lesson_from = _player.global_position
	_refresh_map()
	$Hud.show_prompt("")
	_play_floor_music()
	if _challenge != null:
		_flash(_challenge.call("title"))
		_prompt_left = 2.0
	if kind == "boss" and _locked and not _enemies.is_empty():
		_show_intro(_enemies[0])

func _room_spec(cell: Vector2i) -> Dictionary:
	var seed_value := _seed_for(cell)
	var outline := _outline_for(cell)
	if _tutorial_factory():
		var factory_doors: Array = [Factory.exit_door()] if _tutorial_exit else []
		return {"outline": outline, "doors": factory_doors, "seed": seed_value}
	var doors: Array = []
	var dirs: Array[Vector2i] = []
	if cell == _layout.start_cell:
		dirs.append(Vector2i(0, 1))
	for dir in DOOR_DIRS:
		if dir == Vector2i(0, 1) and cell == _layout.start_cell and not _tutorial_run:
			continue
		if _has_room(cell + dir):
			dirs.append(dir)
	if not _doors_fit(outline, dirs):
		outline = EnvRoom.rectangle(24.0, 16.0)
	for dir in dirs:
		var pos := _door_point(outline, dir)
		if pos.x < 9000.0:
			doors.append({"position": pos, "dir": dir, "kind": EnvDoors.kind_between(_kind_for(cell), _kind_for(cell + dir))})
	return {"outline": outline, "doors": doors, "seed": seed_value}

func _outline_for(cell: Vector2i) -> PackedVector2Array:
	if _tutorial_factory():
		return Factory.outline(_tutorial_exit)
	return EnvShapes.outline(_shape_for(cell), _biome)

func _shape_for(cell: Vector2i) -> String:
	var cells: Array = _layout.cells
	var shapes: Array = _layout.room_shapes
	for i in range(cells.size()):
		if cells[i] == cell and i < shapes.size():
			return str(shapes[i])
	return "wide"

func _tutorial_factory() -> bool:
	return _tutorial_run and _layout != null and _cell == _layout.start_cell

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

## Shops, item rooms and the boss arena have their own floor, furniture and light.
func _theme() -> String:
	var kind: String = _kind_for(_cell)
	if kind in EnvShapes.SPECIAL:
		return kind
	return "fight" if _biome == "forge" else _biome

func _seed_for(cell: Vector2i) -> int:
	var cells: Array = _layout.cells
	var seeds: Array = _layout.room_seeds
	for i in range(cells.size()):
		if cells[i] == cell:
			return int(seeds[i])
	return 1

func _room_has_fight() -> bool:
	if _tutorial_run:
		return false
	var kind: String = _kind_for(_cell)
	return not kind in ["item", "shop", "cache", "curse", "malware", "challenge"]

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
	FoeFx.clear(get_tree())
	FoeFx.sweep(get_tree())

func _spawn_enemies(outline: PackedVector2Array, seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value + 17
	var spots: Array[Vector3] = []
	var kind: String = _kind_for(_cell)
	if kind == "boss":
		_spawn_boss()
		return
	var floor_foes: Dictionary = FoeData.FLOORS.get(_biome, FoeData.FLOORS.forge)
	if kind == "miniboss":
		var chief: Node3D = Foe.make(floor_foes.chief)
		add_child(chief)
		chief.global_position = _enemy_spot(outline, rng, spots)
		chief.call("make_miniboss")
		adopt_enemy(chief)
		Sfx.later(self, 0.3, "miniboss-intro", -5.0)
		return
	var old := {"spider": SPIDER_SCENE, "drone": DRONE_SCENE, "laser": LASER_SCENE}
	var pack := Vector3.INF
	for id in FoeData.pick(_biome, rng, FoeData.budget_extra(_depth())):
		if old.has(id):
			_spawn_group(old[id], id.capitalize(), 1, outline, rng, spots)
			continue
		var enemy: Node3D = Foe.make(id)
		add_child(enemy)
		if FoeData.FOES[id].has("pack"):
			if pack == Vector3.INF:
				pack = _enemy_spot(outline, rng, spots)
			enemy.global_position = pack + Vector3(rng.randf_range(-0.8, 0.8), 0, rng.randf_range(-0.8, 0.8))
			enemy.set("minion", _enemies.any(func(o): return o.get("id") == id))
		else:
			enemy.global_position = _enemy_spot(outline, rng, spots)
		adopt_enemy(enemy)
	Sfx.later(self, 0.35, "fight-start", -9.0)
	if rng.randf() < 0.34:
		_make_one_elite()

## A challenge room waits empty until its trigger is used.
func _spawn_challenge(seed_value: int) -> void:
	var done := _cleared.has(_cell)
	var hatch := _shop_hatch(0, _middle, done)
	if done:
		return
	_challenge = ChallengeScript.new() as Node3D
	add_child(_challenge)
	_challenge.global_position = _middle
	_challenge.call("setup", self, _biome, hatch, seed_value)
	_content.append(_challenge)
	_stands.append({"node": _challenge, "kind": "challenge", "verb": _challenge.call("verb"), "reach": ChallengeScript.REACH})

func _start_challenge(stand: Dictionary) -> void:
	_stands.erase(stand)
	_locked = true
	_slam_wait = SLAM_WAIT
	_fight_started_msec = Time.get_ticks_msec()
	_fight_hurt = false
	_fight_health = int(_player.get("health"))
	_play_floor_music()
	_challenge.call("start")

## Open floor for a wave's enemy, well away from the player.
func _wave_spot(rng: RandomNumberGenerator, spots: Array[Vector3]) -> Vector3:
	var at := _enemy_spot(_debris_outline, rng, spots)
	if at != _middle:
		return at
	at = FoeFx.spot(self, _player.global_position, 4.0, 8.0, 1.5)
	spots[-1] = at
	return at

func _spawn_wave(ids: Array[String], spots: Array[Vector3], elite: bool) -> void:
	# Every enemy of the last wave is dead, so the elite comes from this one.
	_enemies.clear()
	var old := {"spider": SPIDER_SCENE, "drone": DRONE_SCENE, "laser": LASER_SCENE}
	for i in ids.size():
		var id := ids[i]
		if old.has(id):
			var made: Node3D = (old[id] as PackedScene).instantiate() as Node3D
			add_child(made)
			made.global_position = spots[i]
			adopt_enemy(made)
			continue
		var enemy: Node3D = Foe.make(id)
		add_child(enemy)
		enemy.global_position = spots[i]
		if FoeData.FOES[id].has("pack"):
			enemy.set("minion", ids.find(id) < i)
		adopt_enemy(enemy)
	if elite:
		_make_one_elite()

## Floors behind this one in the run.
func _depth() -> int:
	return maxi(_floors_done.size() - 1, 0)

func _harden(enemy: Node3D) -> void:
	if enemy.has_method("harden"):
		enemy.call("harden", _depth())
	elif enemy.get("health") != null:
		enemy.set("health", float(enemy.get("health")) * FoeData.health_scale(_depth()))

func adopt_enemy(enemy: Node3D) -> void:
	_harden(enemy)
	enemy.connect("died", _on_enemy_died.bind(enemy))
	_enemies.append(enemy)

func _make_one_elite() -> void:
	for enemy in _enemies:
		if enemy != null and enemy.has_method("make_elite") and not FoeData.FOES.get(enemy.get("id"), {}).has("pack"):
			enemy.call("make_elite")
			_harden(enemy)
			return


## The boss waits on the far side of the arena from the door the player came through.
func _spawn_boss() -> void:
	var id: String = FoeData.FLOORS.get(_biome, FoeData.FLOORS.forge).boss
	var enemy: Node3D = Foe.make(id)
	enemy.name = "Boss"
	add_child(enemy)
	enemy.global_position = -_player.global_position.limit_length(BOSS_REACH)
	adopt_enemy(enemy)
	enemy.connect("health_changed", _on_boss_health)
	$Hud.call("name_boss", enemy.get("title"))
	_flash(str(enemy.get("title")).to_upper())
	if not BossIntro.SHOWS.has(id):
		Sfx.later(self, 0.3, "boss-intro", -3.0)
	$Hud.call("set_boss", float(enemy.get("health")), float(enemy.get("max_health")))

## Holds the fight behind the boss's showcase.
func _show_intro(boss: Node3D) -> void:
	var id := str(boss.get("id"))
	if not BossIntro.SHOWS.has(id):
		return
	boss.call("settle")
	$Camera.watch_now(boss.global_position)
	_music.process_mode = Node.PROCESS_MODE_ALWAYS
	_intro.open(id, str(boss.get("title")))

func _on_intro_closed() -> void:
	_music.process_mode = Node.PROCESS_MODE_INHERIT
	if _locked:
		_fight_started_msec = Time.get_ticks_msec()

func _spawn_group(scene: PackedScene, prefix: String, count: int, outline: PackedVector2Array, rng: RandomNumberGenerator, spots: Array[Vector3]) -> void:
	for i in range(count):
		var enemy: Node3D = scene.instantiate() as Node3D
		enemy.name = "%s%d" % [prefix, i]
		add_child(enemy)
		enemy.global_position = _enemy_spot(outline, rng, spots)
		_harden(enemy)
		if enemy.has_signal("died"):
			enemy.died.connect(_on_enemy_died.bind(enemy))
		_enemies.append(enemy)

func _on_enemy_died(enemy: Node3D) -> void:
	if enemy == null or not is_instance_valid(enemy):
		return
	preload("res://scripts/render/test_death_fx.gd").blow(self, enemy)
	Run.kills += 1
	Run.stats.add("kills")
	if Run.stats.active:
		Run.records.note_kill($Player/Weapon.get("weapon"))
	if _player != null and _player.has_method("note_kill"):
		_player.call("note_kill")
	if enemy.get("minion") == true:
		return
	if _kind_for(_cell) == "boss" and enemy.name == "Boss":
		var boss_saved: Dictionary = _room_state()
		boss_saved["boss_death"] = Vector3(enemy.global_position.x, 0.0, enemy.global_position.z)
		_state[_cell] = boss_saved
	var drops: Array = ENEMY_DROPS.roll(Run.rng)
	for drop in drops:
		_spawn_pickup(enemy.global_position, _drop_kind(drop), int(drop.get("amount", 1)))
	var worn: Dictionary = _player.get("parts") as Dictionary
	var salvage := float(worn.get("salvage", 0.0))
	if salvage > 0.0 and Run.rng.randf() < salvage:
		_spawn_pickup(enemy.global_position + Vector3(-0.3, 0, 0.3), "scrap", 1)
	if float(worn.get("coin", 0.0)) > 0.0 and Run.rng.randf() < float(worn.coin):
		_spawn_pickup(enemy.global_position + Vector3(0.3, 0, 0.3), "scrap", 1)
	if float(worn.get("dunce", 0.0)) > 0.0 and Run.rng.randf() < float(worn.dunce):
		_spawn_pickup(enemy.global_position + Vector3(-0.3, 0, -0.3), "scrap", 1)
	if float(worn.get("chef", 0.0)) > 0.0 and Run.rng.randf() < float(worn.chef):
		_spawn_pickup(enemy.global_position + Vector3(0.2, 0, -0.2), "health", 1)
	if enemy.get("elite") == true:
		Run.stats.add("elites")
		_spawn_pickup(enemy.global_position + Vector3(0.4, 0, 0), "scrap", 3)
	if Run.rng.randf() < ENEMY_KEY_CHANCE:
		_spawn_pickup(enemy.global_position + Vector3(0.2, 0, -0.4), "key", 1)

func _drop_kind(drop: Dictionary) -> String:
	return str(drop.get("kind", "scrap"))

func _enemy_spot(outline: PackedVector2Array, rng: RandomNumberGenerator, spots: Array[Vector3]) -> Vector3:
	var bounds := _outline_bounds(outline)
	for _try in range(40):
		var point := Vector2(
			rng.randf_range(bounds.position.x + 2.2, bounds.end.x - 2.2),
			rng.randf_range(bounds.position.y + 2.2, bounds.end.y - 2.2)
		)
		if not _inside(outline, point) or EnvShapes.wall_distance(outline, point) < ENEMY_WALL_GAP:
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
	spots.append(_middle)
	return _middle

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
	if _player == null or _on_main_menu or _loader.busy:
		return
	if _cutscene != null:
		return
	if _lesson >= 0:
		_tutorial_physics(delta)
		return
	if _death_left >= 0.0:
		_death_left -= delta
		if _death_left <= 0.0:
			_death_left = -1.0
			_show_ending()
		return
	if _floor_clear_left >= 0.0:
		_floor_clear_left -= delta
		if _floor_clear_left <= 0.0:
			_floor_clear_left = -1.0
			_show_ending()
		return
	Run.stats.add("time", delta)
	_prompt_left = maxf(_prompt_left - delta, 0.0)
	_grace = maxf(_grace - delta, 0.0)
	if _grace <= 0.0 and not _in_lounge and bool(_player.get("safe")):
		_player.set("safe", false)
	if _locked and _enemies_down() and (_challenge == null or _challenge.call("step", delta)):
		_locked = false
		_cleared[_cell] = true
		_on_room_cleared()
		_refresh_map()
	_update_stands()
	_check_portal()
	_move_doors(delta)
	for door in _doors:
		_guide_through(door, delta)
		if _grace > 0.0 or _locked or float(door.open) < 0.85:
			continue
		var outward: Vector3 = door.outward
		var from: Vector3 = _player.global_position - door.at
		var depth: float = from.dot(outward)
		if depth > 0.15 or (depth > -DOOR_STEP and absf(from.dot(door.tangent)) < EnvPanels.DOOR_OPENING * 0.5):
			if _in_lounge:
				var to := str(door.get("wing", ""))
				if to == "":
					_start_floor(true)
					return
				if to == "home":
					_build_lounge(_wing)
				else:
					_build_wing(to)
				Sfx.cue(self, "room-enter", -8.0, 1.0, 0.1)
				return
			if _has_room(_cell + door.dir):
				_save_room()
				_cell += door.dir
				_enter_room(-door.dir, false)
				Sfx.cue(self, "room-enter", -8.0, 1.0, 0.1)
				return

## Doors stand open unless a fight locks the room. The lounge door opens when approached. A locked room
## stays shut until it is unlocked, and the way in from the lounge always does.
func _move_doors(delta: float) -> void:
	var waited: float = _slam_wait
	_slam_wait = maxf(_slam_wait - delta, 0.0)
	# The slide is heard just before the doors drop, so it is not lost under the bang.
	var closing: bool = _locked and waited > SLAM_LEAD and _slam_wait <= SLAM_LEAD
	var opening: bool = false
	var slammed: bool = false
	var shut: bool = false
	for door in _doors:
		var was: float = float(door.open)
		var wanted: bool = true
		if _locked:
			wanted = _slam_wait > 0.0 and was > 0.0
		elif _is_way_in(door) or _needs_key(_cell + door.dir):
			wanted = false
		elif float(door.get("unlocking", 0.0)) > 0.0:
			door.unlocking = float(door.unlocking) - delta
			wanted = false
		elif _in_lounge:
			wanted = _player.global_position.distance_to(door.at) < (1.6 if str(door.get("wing", "")) == "" else 2.6)
		elif _tutorial_run and _lesson_goal == "doors":
			wanted = _tutorial_door_open(door)
		if wanted:
			door.open = minf(was + delta / DOOR_OPEN_TIME, 1.0)
		else:
			door.open = maxf(was - delta / (SLAM_TIME if _locked else DOOR_OPEN_TIME), 0.0)
			if was > 0.0 and float(door.open) <= 0.0:
				slammed = slammed or _locked
				shut = true
			if _locked and was > 0.0 and float(door.open) <= 0.0:
				door.shock = 1.0
				BreakFx.spawn(self, "door", door.at - door.outward * 0.3, 0.0, Vector3.ZERO)
		var moving: float = signf(float(door.open) - was)
		if moving != 0.0 and moving != float(door.get("moving", 0.0)):
			opening = opening or moving > 0.0
			closing = closing or (moving < 0.0 and not _locked)
		door.moving = moving
		door.shock = maxf(float(door.get("shock", 0.0)) - delta / SLAM_SETTLE, 0.0)
		# Falls faster and faster, then bounces on the sill.
		var shown: float = 1.0 - pow(1.0 - float(door.open), 2.0)
		shown += 0.05 * float(door.shock) * absf(sin(float(door.shock) * TAU))
		door.door.position = door.closed + Vector3.UP * DOOR_LIFT * shown
		if door.has("rim"):
			var glow: bool = float(door.open) > 0.18
			if glow != bool(door.get("glow_on", false)):
				door.glow_on = glow
				EnvDoorGlow.set_rim_visible(door.rim, glow)
				var leaf_paint := door.door.material_override as ShaderMaterial
				if leaf_paint != null:
					EnvPanels.set_door_ceiling(leaf_paint, glow)
		# Solid from the moment the room locks, so nobody is caught in the doorway.
		door.body.collision_layer = 1 if _locked or float(door.open) < 0.85 else 0
		if door.has("mark"):
			door.mark.visible = wanted or _in_lounge
			if _tutorial_run and _lesson_goal == "doors":
				door.mark.visible = door.dir == _explained_door()
	if opening:
		Sfx.play(self, Sfx.DOOR_OPEN, "DoorOpenSfx")
	if closing:
		Sfx.play(self, Sfx.DOOR_CLOSE, "DoorCloseSfx")
	if shut:
		var bang: AudioStreamPlayer = Sfx.play(self, Sfx.DOOR_BANG, "DoorBangSfx")
		if bang != null and not slammed:
			bang.volume_db = SOFT_BANG
	if slammed:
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
	var out := Vector2(door.dir)
	if push.dot(out) < 0.5:
		return
	var side := Vector2(door.tangent.x, door.tangent.z)
	# Further out, only a push that heads for the doorway counts.
	var heading: float = push.dot(side) * signf(aside)
	if absf(aside) > 0.95 and heading > 0.3:
		return
	if from.dot(door.outward) < -1.1 and (absf(aside) > 0.95 or heading > 0.3):
		return
	var pull: float = clampf(-aside / maxf(delta, 0.001), -GUIDE_SPEED, GUIDE_SPEED)
	_player.call("guide", out, side * pull)

## The south door of the first room only leads back to the lounge.
func _is_way_in(door: Dictionary) -> bool:
	return not _tutorial_run and not _in_lounge and _cell == _layout.start_cell and door.dir == Vector2i(0, 1)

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
	if _lesson >= 0:
		_lesson_dead = 1.4
		return
	if _floor_clear_left >= 0.0 or not _ended.is_empty():
		return
	_end_run(false)
	_music.call("fade_out", 1.5)
	_death_left = 1.8

func _on_room_cleared() -> void:
	FoeFx.clear(get_tree())
	var kind: String = _kind_for(_cell)
	var saved: Dictionary = _room_state()
	Run.stats.add("rooms")
	_play_floor_music()
	Sfx.later(self, 1.1 if kind == "boss" else 0.3, "victory" if kind == "boss" else "room-clear", -4.0 if kind == "boss" else -7.0)
	if kind == "boss":
		Run.stats.add("bosses")
		if not bool(saved.get("boss_drop", false)):
			saved["boss_drop"] = true
			var choices: Array = _roll(1)
			saved["boss_prize"] = choices[0] if not choices.is_empty() else {}
			saved["boss_heart"] = Run.rng.randf() < BOSS_HEART_CHANCE
			saved["boss_paid"] = false
			saved["malware"] = Run.rng.randf() < BOSS_MALWARE_CHANCE
			saved["malware_offer"] = _roll_malware() if bool(saved["malware"]) else {}
			saved["malware_taken"] = false
			_state[_cell] = saved
			_open_boss_case(saved.get("boss_prize", {}))
			return
		_state[_cell] = saved
		_raise_portal(false)
		return
	if kind == "challenge":
		if not bool(saved.get("challenge_drop", false)):
			saved["challenge_drop"] = true
			var prize: Array = _roll(1)
			if not prize.is_empty():
				_spawn_item(_middle, prize[0])
			var coin: Vector3 = _middle + Vector3(0, 0, 1.5)
			for way: Vector3 in [Vector3(0, 0, 1.5), Vector3(1.6, 0, 0), Vector3(-1.6, 0, 0), Vector3(0, 0, -1.5)]:
				coin = _middle + way
				if debris_fits(coin + way * 0.4) and debris_fits(coin):
					break
			_spawn_pickup(coin, "netcoin", Records.challenge_coin(_depth()))
			_flash("CHALLENGE COMPLETE")
			_prompt_left = 2.2
		_maybe_cache_key()
		_state[_cell] = saved
		return
	if kind == "miniboss":
		if not bool(saved.get("rewarded", false)):
			saved["rewarded"] = true
			_spawn_pickup(_middle, "scrap", 4)
			if Run.rng.randf() < 0.35:
				_spawn_pickup(_middle + Vector3(0.8, 0, 0), "container", 1)
		_maybe_cache_key()
		_state[_cell] = saved
		return
	if kind != "combat" or bool(saved.get("rewarded", false)):
		return
	saved["rewarded"] = true
	if _fight_started_msec > 0 and Time.get_ticks_msec() - _fight_started_msec <= 20000:
		_spawn_pickup(_middle + Vector3(0.6, 0, 0.6), "scrap", 2)
		_flash("FAST CLEAR")
		Sfx.later(self, 0.7, "bonus", -8.0)
	if _fight_started_msec > 0 and not _fight_hurt:
		_spawn_pickup(_middle + Vector3(-0.6, 0, 0.6), "scrap", 2)
		_flash("CLEAN CLEAR")
		Sfx.later(self, 0.7, "bonus", -8.0)
		Run.stats.add("clean")
	var roll: Dictionary = REWARDS.roll(Run.rng)
	if (_player.get("parts") as Dictionary).has("lucky") and str(roll.get("kind", "nothing")) == "nothing" and Run.rng.randf() < 0.45:
		roll = {"kind": "scrap" if Run.rng.randf() < 0.6 else "health", "amount": 1}
	var drop_kind: String = str(roll.get("kind", "nothing"))
	if drop_kind == "scrap" or drop_kind == "health":
		_spawn_pickup(_middle, drop_kind, int(roll.get("amount", 1)))
	if (_player.get("parts") as Dictionary).has("lunch") and Run.rng.randf() < float((_player.get("parts") as Dictionary).lunch):
		_spawn_pickup(_middle + Vector3(0.7, 0, -0.4), "health", 1)
	if Run.rng.randf() < 0.08:
		_spawn_pickup(_middle + Vector3(-0.8, 0, 0), "container", 1)
	_maybe_cache_key()
	_state[_cell] = saved

func _spawn_room_content(outline: PackedVector2Array, seed_value: int, kind: String) -> void:
	if _tutorial_run or _lesson >= 0:
		return
	var saved: Dictionary = _room_state()
	if kind == "item":
		_spawn_item_room(saved)
	elif kind == "shop":
		_spawn_shop(saved)
	elif kind == "cache":
		_spawn_cache(saved)
	elif kind == "curse" or kind == "malware":
		_spawn_malware(saved)
	elif kind == "challenge":
		_spawn_challenge(seed_value)
	elif kind == "boss":
		_spawn_boss_malware(saved)
	if not kind in ["shop", "item", "cache", "curse", "malware", "challenge"]:
		_spawn_secret(seed_value, saved)
		_spawn_mimic(outline, seed_value, saved)
	_spawn_breakables(saved)
	if _debris.has(_cell):
		debris_holder()
	_restore_pickups(saved)
	_restore_slicks(saved)
	_state[_cell] = saved

func _room_state() -> Dictionary:
	if not _state.has(_cell):
		_state[_cell] = {"broken": [], "pickups": [], "slicks": [], "sold": [], "taken": -1, "choices": [], "rewarded": false, "boss_drop": false, "boss_paid": false, "boss_prize": {}, "boss_heart": false, "malware": false, "malware_offer": {}, "malware_taken": false, "challenge_drop": false, "opened": false, "market": {}, "market_sold": false}
	return _state[_cell]

## A few tiny floor pieces. They do not block walking, doors or attack tells.
func _dress_clutter(spec: Dictionary, built: Dictionary) -> void:
	if _tutorial_run:
		return
	preload("res://scripts/render/env/env_clutter.gd").dress(self, _biome, spec.outline, spec.doors, built.middle, built.stash, _props, built.blocked, _theme(), int(spec.seed))

## Chooses which of the room's planned prop groups stand in it.
func _plan_props(outline: PackedVector2Array, seed_value: int, fight: bool) -> void:
	_props.clear()
	_debris_outline = outline
	if _tutorial_run:
		return
	if EnvInterior.PROPS.has(_theme()):
		var own: Array = EnvInterior.Special.props(_biome, _theme())
		if not own.is_empty():
			for prop in own:
				_props.append({"kind": prop[0], "at": Vector3(prop[1], 0.0, prop[2]), "turn": prop[3]})
			return
		for prop in EnvInterior.PROPS[_theme()]:
			var kind: String = prop[0]
			if _biome == "undercity":
				if kind.begins_with("boxes"):
					kind = {"boxes-a": "wood-crate", "boxes-b": "wood-stack"}.get(kind, "wood-pile")
				elif kind == "oil-barrel" or kind == "explosive-barrel":
					continue
			elif KIT_PROPS.has(_biome):
				kind = _biome + ("-cases" if kind.begins_with("boxes") and kind != "boxes-a" else ("-case" if kind == "boxes-a" else ("-cart" if _biome == "clinic" else "-ups")))
			_props.append({"kind": kind, "at": Vector3(prop[1], 0.0, prop[2]), "turn": prop[3]})
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value + 91
	if EnvBiome.Layout.has(_biome):
		_props.assign(EnvBiome.Layout.pick({"forge": 12 if _theme() == "boss" else 24, "undercity": 22, "clinic": 18, "vault": 6 if _theme() == "boss" else 18}.get(_biome, (8 if _theme() == "boss" else 18) if EnvPanels.Later.has(_biome) else 8) if fight else 4))
		if fight and _biome == "vault":
			_plan_extinguishers(rng)
		elif fight:
			var most: int = 1 if _biome == "undercity" else (rng.randi_range(2, 3) if _biome == "forge" else rng.randi_range(1, 2))
			for spot in EnvFloor._shuffled(EnvBiome.Layout.hazards, rng).slice(0, most):
				_props.append(spot)

## Extinguishers only hang on walls or stand right beside a server rack.
func _plan_extinguishers(rng: RandomNumberGenerator) -> void:
	var hung: Array = EnvFloor._shuffled(EnvBiome.mounts.filter(func(m: Dictionary) -> bool: return m.kind == "vault-extinguisher-wall"), rng)
	var stood: Array = EnvFloor._shuffled(EnvBiome.mounts.filter(func(m: Dictionary) -> bool: return m.kind == "vault-extinguisher"), rng)
	var first: Array = stood if rng.randf() < 0.5 else hung
	var second: Array = hung if is_same(first, stood) else stood
	for group in [first, second + first]:
		for mount in group:
			if _props.all(func(prop: Dictionary) -> bool: return not str(prop.kind).begins_with("vault-extinguisher") or (prop.at as Vector3).distance_to(mount.at) > 4.0):
				_props.append(mount.duplicate())
				break

## True when a prop or a hole in the floor is closer than `gap`.
func _is_taken(at: Vector3, gap: float) -> bool:
	for prop in _props:
		if at.distance_to(prop["at"]) < gap:
			return true
	for hole in _blocked:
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

func debris_holder() -> Node3D:
	if not _debris.has(_cell):
		var made := Node3D.new()
		made.name = "Debris"
		Graphics.follow(made, Graphics.DEBRIS_GROUP)
		_debris[_cell] = made
	var holder: Node3D = _debris[_cell]
	if holder.get_parent() == null:
		add_child(holder)
	return holder

func debris_inside(at: Vector3) -> bool:
	var flat := Vector2(at.x, at.z)
	return _debris_outline.is_empty() or (_inside(_debris_outline, flat) and EnvShapes.wall_distance(_debris_outline, flat) > 0.25)

## Debris only stays where there is floor under it.
func debris_fits(at: Vector3) -> bool:
	if not _debris_outline.is_empty() and not _inside(_debris_outline, Vector2(at.x, at.z)):
		return false
	for cell in EnvFloor.wet_cells:
		if absf(at.x - cell.x) < 1.15 and absf(at.z - cell.y) < 1.15:
			return false
	for hole in _blocked:
		if Vector2(at.x - hole.at.x, at.z - hole.at.z).length() < float(hole.radius):
			return false
	return true

func _drop_debris() -> void:
	for node in get_tree().get_nodes_in_group("prop_break"):
		node.remove_from_group("prop_break")
		node.free()
	for holder in _debris.values():
		if is_instance_valid(holder):
			holder.free()
	_debris.clear()

func _exit_tree() -> void:
	for holder in _debris.values():
		if is_instance_valid(holder) and holder.get_parent() == null:
			holder.free()
	_debris.clear()

func _on_smashed(at: Vector3, oil: bool, acid: bool, id: String) -> void:
	var saved: Dictionary = _room_state()
	var broken: Array = saved.get("broken", [])
	if not broken.has(id):
		broken.append(id)
		Run.stats.add("props")
	saved["broken"] = broken
	if oil:
		var slicks: Array = saved.get("slicks", [])
		slicks.append(at)
		saved["slicks"] = slicks
		_spawn_slick(at, true)
	if acid:
		_spawn_acid(at)
	_state[_cell] = saved

## The locked door the player stands at, or nothing.
func _locked_door_near() -> Dictionary:
	if _in_lounge or _locked:
		return {}
	for door in _doors:
		if _needs_key(_cell + door.dir) and _player.global_position.distance_to(door.at) < UNLOCK_RANGE:
			return door
	return {}

func _unlock(door: Dictionary) -> void:
	if not Run.spend_key():
		return
	var cell: Vector2i = _cell + door.dir
	var saved: Dictionary = _state.get(cell, {})
	door.unlocking = UNLOCK_TIME
	Sfx.play(self, Sfx.UNLOCK, "UnlockSfx")
	saved["opened"] = true
	saved["broken"] = saved.get("broken", [])
	saved["pickups"] = saved.get("pickups", [])
	saved["slicks"] = saved.get("slicks", [])
	saved["sold"] = saved.get("sold", [])
	_state[cell] = saved


func _maybe_cache_key() -> void:
	if Run.keys > 0 or not _cache_locked() or Run.rng.randf() >= CLEAR_KEY_CHANCE:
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



var _malware: Node3D

func _spawn_malware(saved: Dictionary) -> void:
	if bool(saved.get("rewarded", false)):
		return
	var spec: Dictionary = _room_spec(_cell)
	var spot: Dictionary = MalwareRoom.wheel_spot(_middle, spec.doors)
	_malware = MalwareWheel.new()
	add_child(_malware)
	_malware.global_position = spot.at
	_malware.rotation.y = float(spot.yaw)
	_malware.call("setup", _malware_prizes())
	_malware.connect("landed", _on_malware_landed)
	_content.append(_malware)
	_blocked.append({"at": spot.at, "radius": 1.7})
	var pedestal: Node3D = MalwareRoom.pedestal()
	add_child(pedestal)
	pedestal.global_position = _middle
	_content.append(pedestal)
	_stands.append({"node": pedestal, "kind": "plug", "verb": "SPIN", "reach": 2.2})
	_blocked.append({"at": _middle, "radius": 0.85})
	Sfx.cue(self, "curse", -5.0, 1.0, 0.0)

func _malware_prizes() -> Array[Dictionary]:
	var pool: Array[Dictionary] = []
	for item: Dictionary in POOL.list_items():
		var kind := str(item.get("kind", ""))
		if kind != "chip" and kind != "cybernetic":
			continue
		var data: Resource = item.get("data") as Resource
		if data == null:
			continue
		if data is ChipData and (data as ChipData).part_slot != "":
			continue
		if _owns_cyber(data):
			continue
		pool.append(item)
	pool.shuffle()
	var picks: Array[Dictionary] = []
	for i in mini(8, pool.size()):
		picks.append(pool[i])
	return picks

func _plug_in() -> void:
	if _malware == null or bool(_malware.get("spinning")):
		return
	if int(_player.get("health")) <= 2:
		_flash("NEED MORE HEALTH")
		Sfx.cue(self, "denied", -7.0, 1.0, 0.0, 0.2)
		return
	_player.call("take_damage", 2, Vector2.ZERO)
	_stands.clear()
	for node in _content:
		if node != null and is_instance_valid(node) and node.has_method("hide_cost"):
			node.call("hide_cost")
	_malware.call("spin")

func _on_malware_landed(prize: Dictionary) -> void:
	var saved: Dictionary = _room_state()
	saved["rewarded"] = true
	_state[_cell] = saved
	var data: Resource = prize.get("data") as Resource
	if data is ChipData:
		_player.call("equip_chip", data)
	elif data != null:
		_player.call("equip_cybernetic", data)
	_reveal(prize)


func _spawn_curse(saved: Dictionary) -> void:
	if bool(saved.get("rewarded", false)):
		return
	saved["rewarded"] = true
	_player.call("take_damage", 1, Vector2.ZERO)
	_spawn_pickup(_middle, "scrap", 4)
	_flash("CURSED")
	Sfx.cue(self, "curse", -5.0, 1.0, 0.0)
	_state[_cell] = saved


func _spawn_cache(saved: Dictionary) -> void:
	if bool(saved.get("rewarded", false)):
		return
	saved["rewarded"] = true
	var drop: Array = LOCKED_DROPS[Run.rng.randi_range(0, LOCKED_DROPS.size() - 1)]
	_spawn_pickup(_middle, drop[0], drop[1])
	Sfx.cue(self, "cache", -6.0, 1.0, 0.0)
	_state[_cell] = saved


func _spawn_secret(seed_value: int, saved: Dictionary) -> void:
	if seed_value % 3 != 0:
		return
	var broken: Array = saved.get("broken", [])
	if broken.has("secret"):
		return
	var prop: StaticBody3D = BreakableScript.new() as StaticBody3D
	prop.name = "Secret"
	prop.call("setup", "secret", "secret")
	add_child(prop)
	prop.global_position = _stash
	prop.smashed.connect(_on_smashed.bind("secret"))
	_content.append(prop)


func _spawn_mimic(outline: PackedVector2Array, seed_value: int, saved: Dictionary) -> void:
	if seed_value % 4 != 0:
		return
	# In an arranged room the mimic takes the place of one of its crates.
	var hiding: Dictionary = {}
	if EnvBiome.Layout.has(_biome) and not EnvInterior.PROPS.has(_theme()):
		var masks: Array = EnvPanels.Later.LOOKS[_biome].GROUPS.mimic.map(func(k: String) -> String: return _biome + "-" + k) if EnvPanels.Later.has(_biome) else []
		for i in range(_props.size() - 1, -1, -1):
			if str(_props[i].kind) in ["boxes-a", "boxes-b", "boxes-c", "forge-cargo", "wood-crate", "wood-tall", "wood-stack", "clinic-case", "clinic-cases", "clinic-box", "clinic-boxes", "vault-case", "vault-cases", "vault-boxes", "vault-flight"] or str(_props[i].kind) in masks:
				hiding = _props[i]
				_props.remove_at(i)
				break
	var broken: Array = saved.get("broken", [])
	if broken.has("mimic"):
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value + 11
	# Rewards land in the middle, so the crate stays away from it.
	var spots: Array[Vector3] = [_middle]
	var prop: StaticBody3D = BreakableScript.new() as StaticBody3D
	prop.name = "Mimic"
	prop.call("setup", "mimic", "mimic")
	if _biome == "undercity":
		prop.set("disguise", "wood-crate")
	elif EnvPanels.Later.has(_biome):
		prop.set("disguise", _biome + "-" + EnvPanels.Later.LOOKS[_biome].GROUPS.mimic[0])
	elif KIT_PROPS.has(_biome):
		prop.set("disguise", _biome + "-case")
	if not hiding.is_empty():
		prop.set("disguise", hiding.kind)
	add_child(prop)
	if hiding.is_empty():
		prop.global_position = _enemy_spot(outline, rng, spots)
	else:
		prop.global_position = hiding.at
		prop.rotation.y = float(hiding.turn)
	prop.smashed.connect(_on_smashed.bind("mimic"))
	_content.append(prop)


func reveal_mimic(at: Vector3) -> void:
	var chief: String = FoeData.FLOORS.get(_biome, FoeData.FLOORS.forge).chief
	var enemy: Node3D = SPIDER_SCENE.instantiate() as Node3D if _biome in ["forge", "undercity"] else Foe.make(chief)
	enemy.name = "Mimic"
	add_child(enemy)
	enemy.global_position = at
	_harden(enemy)
	if enemy.has_signal("died"):
		enemy.died.connect(_on_enemy_died.bind(enemy))
	_enemies.append(enemy)
	_locked = true
	_cleared.erase(_cell)
	_flash("MIMIC")
	Sfx.cue(self, "mimic", -4.0)


func spawn_secret_loot(at: Vector3) -> void:
	Sfx.cue(self, "secret", -6.0, 1.0, 0.0)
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
		if offset.length() <= radius + float(body.get_meta("reach", 0.0)):
			body.call("take_damage", BLAST_ENEMY_DAMAGE, offset.normalized(), 160.0)
	if _player != null and _flat_distance(at) <= radius + FoeFx.bulk(_player) and not (_player.get("parts") as Dictionary).has("weld_mask"):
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


func _near_merchant() -> bool:
	var merchant: Node3D = get_node_or_null("EnvInterior/Merchant") as Node3D
	return merchant != null and _flat_distance(merchant.global_position) < TALK_RANGE

func _sync_reroll() -> void:
	if _layout == null or _in_lounge or _kind_for(_cell) != "shop":
		$Hud.hide_reroll()
		return
	if not _near_merchant():
		_reroll_dismissed = false
		$Hud.hide_reroll()
		return
	var saved: Dictionary = _room_state()
	if _reroll_dismissed or bool(saved.get("rerolled", false)):
		$Hud.hide_reroll()
		return
	$Hud.show_reroll(STOCK.reroll_price)

func _dismiss_reroll() -> void:
	_reroll_dismissed = true
	Sfx.cue(self, "ui-back", -6.0)
	$Hud.hide_reroll()

## Swaps the shop's unsold weapon, part and market offer for others. Works once per shop.
## Bought slots stay empty and no new ones appear.
func _reroll_shop() -> void:
	var saved: Dictionary = _room_state()
	if bool(saved.get("rerolled", false)):
		return
	var sold: Array = saved.get("sold", [])
	var weapon_left: bool = int(saved.get("weapon_offer", -1)) >= 0 and not sold.has(STOCK.items.size())
	var part_slot: int = _part_slot()
	var part_left: bool = saved.get("part_offer") != null and not sold.has(part_slot)
	if not weapon_left and not part_left:
		_flash("NOTHING TO REROLL")
		Sfx.cue(self, "denied", -7.0, 1.0, 0.0, 0.2)
		return
	if not Run.spend_scrap(STOCK.reroll_price):
		_flash("NEED %d SCRAP" % STOCK.reroll_price)
		Sfx.cue(self, "denied", -7.0, 1.0, 0.0, 0.2)
		return
	saved["rerolled"] = true
	if part_left:
		saved["part_offer"] = _part_offer((saved["part_offer"] as Resource).get("cybernetic"))
	if weapon_left:
		saved["weapon_offer"] = _pick_shop_weapon(int(saved["weapon_offer"]))
	_state[_cell] = saved
	for stand in _stands:
		var node: Node = stand.get("node") as Node
		if node != null and is_instance_valid(node) and node.get_script() == StandScript:
			node.queue_free()
	_stands.clear()
	_spawn_shop(saved)
	Sfx.cue(self, "reroll", -5.0, 1.0, 0.0)
	_reroll_dismissed = true
	$Hud.hide_reroll()
	_flash("REROLLED")


## The trapdoor a shop pedestal sinks through once bought. A bought slot shows it shut.
func _shop_hatch(slot: int, at: Vector3, sold: bool) -> Node3D:
	# A reroll keeps the hatches already in the floor.
	if _hatches.has(slot):
		return _hatches[slot]
	var hatch: Node3D = HatchScript.new() as Node3D
	add_child(hatch)
	hatch.call("setup", slot, _biome, at)
	_content.append(hatch)
	_hatches[slot] = hatch
	if sold:
		hatch.call("seal")
	return hatch


func _sink_stand(stand: Dictionary) -> void:
	var node: Node = stand.get("node") as Node
	if node != null and is_instance_valid(node):
		node.call("lower", stand.get("hatch"), true, 0.0)
	_stands.erase(stand)


func spawn_break_drop(at: Vector3, always_scrap: bool, barrel: bool = false) -> void:
	if _lesson >= 0:
		always_scrap = true
	var worn: Dictionary = _player.get("parts") as Dictionary if _player != null else {}
	if always_scrap:
		_spawn_pickup(at, "scrap", Run.rng.randi_range(2, 4))
	elif Run.rng.randf() < minf(1.0, FULL_LOOT_PROPS / maxf(1.0, _props.size())):
		var drops: Array = BREAK_DROPS.roll(Run.rng)
		for drop in drops:
			_spawn_pickup(at, _drop_kind(drop), int(drop.get("amount", 1)))
	if worn.has("scrap_break") or (barrel and worn.has("barrel_scrap")):
		_spawn_pickup(at + Vector3(0.25, 0, 0.15), "scrap", 1)

func _spawn_item_room(saved: Dictionary, centre: Vector3 = Vector3.ZERO) -> void:
	var choices: Array = saved.get("choices", [])
	if choices.is_empty():
		choices = _roll(2)
		saved["choices"] = choices
	var taken: int = int(saved.get("taken", -1))
	if taken < 0:
		for i in choices.size():
			var fresh := _freshen(choices[i], choices.map(func(c: Dictionary) -> Variant: return c.get("data")))
			if not fresh.is_empty():
				choices[i] = fresh
	var spots: Array[Vector3] = [centre + Vector3.LEFT * EnvInterior.ITEM_SPREAD, centre + Vector3.RIGHT * EnvInterior.ITEM_SPREAD]
	for i in range(mini(choices.size(), spots.size())):
		var choice: Dictionary = choices[i]
		var hatch: Node3D = HatchScript.new() as Node3D
		add_child(hatch)
		hatch.call("setup", i, _biome, spots[i])
		_content.append(hatch)
		if taken >= 0:
			hatch.call("seal")
			continue
		var stand: Node3D = StandScript.new() as Node3D
		stand.set("biome", _biome)
		stand.set("biome", _biome)
		var weapon_id: String = ""
		var data: Resource = choice.get("data") as Resource
		if data != null:
			weapon_id = data.resource_path.get_file().get_basename()
		stand.call("setup", "weapon" if str(choice.get("kind", "")) == "weapon" else "chip", str(choice.get("display_name", "ITEM")), weapon_id)
		add_child(stand)
		stand.global_position = spots[i]
		_content.append(stand)
		_stands.append({"node": stand, "kind": "item", "index": i, "choice": choice, "hatch": hatch})

func _roll_stock() -> Array:
	var rolled: Array = []
	for i in STOCK.items.size():
		if STOCK.items[i] != null and Run.rng.randf() < float(STOCK.items[i].get("chance")):
			rolled.append(i)
	return rolled

## Rolls gear the player has not equipped this run, steering clear of what is on offer elsewhere.
func _roll(count: int) -> Array:
	_note_offers()
	var picks: Array = POOL.pick_choices(count, Run.rng)
	Run.offered.clear()
	return picks

func _note_offers(also: Array = []) -> void:
	Run.offered.clear()
	var seen: Array = also.duplicate()
	for cell in _state:
		var saved: Dictionary = _state[cell]
		if int(saved.get("taken", -1)) < 0:
			for choice in saved.get("choices", []):
				seen.append(choice.get("data"))
		if not bool(saved.get("malware_taken", false)):
			seen.append((saved.get("malware_offer", {}) as Dictionary).get("data"))
		var sold: Array = saved.get("sold", [])
		var gun := int(saved.get("weapon_offer", -1))
		if gun >= 0 and not sold.has(STOCK.items.size()):
			seen.append(STOCK.weapons[gun].weapon)
		if saved.get("part_offer") != null and not sold.has(_part_slot()):
			seen.append((saved["part_offer"] as Resource).get("cybernetic"))
		if cell != _cell:
			for drop in saved.get("pickups", []):
				var item: Dictionary = drop.get("item", {})
				if not item.get("dropped", false):
					seen.append(item.get("data"))
	for node in _content:
		if node != null and is_instance_valid(node) and node.get_script() == PickupScript and not node.get("taken"):
			var item: Dictionary = node.get("item")
			if not item.get("dropped", false):
				seen.append(item.get("data"))
	for data in seen:
		if data != null:
			Run.offered[(data as Resource).resource_path] = true

## Swaps an offer left behind for a fresh one when its gear was equipped elsewhere since.
func _freshen(choice: Dictionary, also: Array = []) -> Dictionary:
	if choice.is_empty() or choice.get("dropped", false) or not Run.was_equipped(choice.get("data")):
		return choice
	_note_offers(also)
	var picks: Array = POOL.pick_choices(1, Run.rng)
	Run.offered.clear()
	return picks[0] if not picks.is_empty() else {}

## Index of a weapon not held at any point this run, or -1. Never picks `skip`.
func _pick_shop_weapon(skip: int = -1) -> int:
	_note_offers()
	var options: Array[int] = []
	var unseen: Array[int] = []
	for i in STOCK.weapons.size():
		var gun: Resource = STOCK.weapons[i].weapon
		if i != skip and gun != $Player/Weapon.weapon and not Run.was_equipped(gun):
			options.append(i)
			if not Run.offered.has(gun.resource_path):
				unseen.append(i)
	Run.offered.clear()
	if not unseen.is_empty():
		options = unseen
	if options.is_empty():
		return -1
	return options[Run.rng.randi_range(0, options.size() - 1)]

## The shop's cybernetic stand sells a random robot part.
func _part_slot() -> int:
	for i in STOCK.items.size():
		if STOCK.items[i] != null and int(STOCK.items[i].get("kind")) == 2:
			return i
	return -1

func _part_offer(skip: Resource = null) -> Resource:
	_note_offers()
	var part: Resource = POOL.pick_part(Run.rng, skip)
	Run.offered.clear()
	if part == null:
		return null
	var offer := ShopItemData.new()
	offer.kind = ShopItemData.Kind.CYBERNETIC
	offer.display_name = str(part.get("display_name"))
	offer.price = STOCK.part_price
	offer.cybernetic = part
	return offer

func _spawn_shop(saved: Dictionary) -> void:
	var sold: Array = saved.get("sold", [])
	if not saved.has("part_offer"):
		saved["part_offer"] = _part_offer()
	if not saved.has("stocked"):
		saved["stocked"] = _roll_stock()
	if not saved.has("weapon_offer"):
		saved["weapon_offer"] = _pick_shop_weapon()
	# Stock left behind gives way to something new once the same gear was equipped elsewhere.
	var gun := int(saved["weapon_offer"])
	if gun >= 0 and not sold.has(STOCK.items.size()) and Run.was_equipped(STOCK.weapons[gun].weapon):
		saved["weapon_offer"] = _pick_shop_weapon()
	if saved["part_offer"] != null and not sold.has(_part_slot()) and Run.was_equipped((saved["part_offer"] as Resource).get("cybernetic")):
		saved["part_offer"] = _part_offer()
	var stocked: Array = saved["stocked"].duplicate()
	if int(saved["weapon_offer"]) >= 0:
		stocked.append(STOCK.items.size())
	for entry in stocked:
		var i: int = int(entry)
		var hatch: Node3D = _shop_hatch(i, EnvInterior.shop_slot(i), sold.has(i))
		if sold.has(i):
			continue
		var data: Resource = STOCK.items[i] if i < STOCK.items.size() else STOCK.weapons[int(saved["weapon_offer"])]
		if i == _part_slot() and saved["part_offer"] != null:
			data = saved["part_offer"]
		elif i == _part_slot() and Run.was_equipped(data.get("cybernetic")):
			hatch.call("seal")
			continue
		var stand: Node3D = StandScript.new() as Node3D
		stand.set("biome", _biome)
		stand.set("biome", _biome)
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
		var cost: int = _shop_price(int(data.get("price")))
		stand.call("setup", look_kind, "%s  %d SCRAP" % [str(data.get("display_name")).to_upper(), cost], weapon_id)
		stand.call("set_price", cost)
		add_child(stand)
		stand.global_position = EnvInterior.shop_slot(i)
		_content.append(stand)
		_stands.append({"node": stand, "kind": "shop", "index": i, "data": data, "hatch": hatch})
	_stands.append({"node": get_node("EnvInterior/Merchant"), "kind": "merchant", "reach": TALK_RANGE})
	_reroll_dismissed = false
	_sync_reroll()

func _update_stands() -> void:
	var best: Dictionary = {}
	var best_dist: float = INF
	for stand in _stands:
		var node: Node3D = stand.get("node") as Node3D
		if node == null or not is_instance_valid(node):
			continue
		var dist: float = _flat_distance(node.global_position)
		if stand.has("half"):
			var off: Vector3 = (_player.global_position - node.global_position).abs()
			dist = (Vector2(off.x, off.z) - (stand.half as Vector2)).max(Vector2.ZERO).length()
		if dist < best_dist and dist < float(stand.get("reach", TAKE_RANGE)):
			best_dist = dist
			best = stand
	var pressed: bool = Input.is_action_just_pressed("interact")
	stand_in_reach = not best.is_empty()
	for stand in _stands:
		var shown: Node = stand.get("node")
		if shown != null and is_instance_valid(shown) and shown.has_method("set_ready"):
			shown.call("set_ready", stand == best and not bool(shown.get("sold")))
	_touch.clear_offer()
	_sync_reroll()
	if str(best.get("kind", "")) != "merchant":
		$Hud.hush()
	elif $Hud.talking():
		_touch.offer((best.get("node") as Node3D).global_position, "CLOSE")
		$Hud.show_prompt("")
		if pressed:
			$Hud.advance_talk()
		return
	if stand_in_reach:
		_touch.offer((best.get("node") as Node3D).global_position, best.get("verb", STAND_VERBS.get(str(best.get("kind", "")), "BUY")))
		_offer(_stand_prompt(best, best.get("node") as Node3D))
		if pressed:
			_use_stand(best)
		return
	var door: Dictionary = _locked_door_near()
	if not door.is_empty():
		if Run.keys <= 0:
			_flash("NEED A KEY")
			if pressed:
				Sfx.cue(self, "locked", -6.0, 1.0, 0.05, 0.3)
		else:
			_touch.offer(door.at, "UNLOCK")
			if _prompt_left <= 0.0:
				$Hud.show_head_prompt("UNLOCK", "interact")
			if pressed:
				_unlock(door)
		return
	for node in get_tree().get_nodes_in_group("floor_item"):
		if node.get("require_interact") and node.get("player_inside") and not node.get("taken"):
			var item: Dictionary = node.get("item")
			_touch.offer((node as Node3D).global_position, "TAKE")
			_offer("%s\n%s" % [str(item.get("display_name", "ITEM")).to_upper(), str(item.get("description", ""))])
			return
	if _prompt_left <= 0.0:
		$Hud.show_prompt(_lounge_prompt() if _in_lounge else "")

## A prompt for the interact button. A message that was just flashed stays up first.
func _offer(text: String) -> void:
	if _prompt_left <= 0.0:
		$Hud.show_prompt(text.strip_edges(), "interact")

func _stand_prompt(stand: Dictionary, node: Node3D) -> String:
	var stand_kind: String = str(stand.get("kind", ""))
	if stand_kind == "merchant":
		return "TALK"
	if stand_kind == "challenge":
		return node.call("prompt")
	if stand_kind == "plug":
		return "SPIN\nCosts 1 heart. The wheel gives a cybernetic."
	if stand_kind in ["hub", "bench", "assembly"]:
		return str(stand.name).to_upper()
	if stand_kind in ["archive", "showcase", "armoury"]:
		var lines := str(stand.name).split("\n", true, 1)
		lines[0] = lines[0].to_upper()
		return "\n".join(lines)
	var text: String = str(node.get("label_text"))
	var detail: String = ""
	if stand_kind == "item" or stand_kind == "malware":
		detail = str(stand.get("choice", {}).get("description", ""))
		if stand_kind == "malware":
			detail = ("%s\nCosts 1 heart. That heart slot is gone." % detail).strip_edges()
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
	if data == null or _in_lounge or _layout == null or _lesson >= 0:
		return
	var choice: Dictionary = {
		"kind": "weapon",
		"display_name": str(data.get("display_name")),
		"description": POOL._weapon_text(data),
		"dropped": true,
		"data": data,
	}
	_spawn_item(at + Vector3(0.8, 0, 0.4), choice)
	Sfx.later(self, 0.15, "prop-hit-metal", -10.0, 1.3)


func _use_stand(stand: Dictionary) -> void:
	if _popup.is_open() or _case.is_open() or _notice.is_open() or _archive.is_open() or _armoury.is_open() or _bench.is_open():
		return
	var stand_kind: String = str(stand.get("kind", ""))
	if stand_kind in ["archive", "showcase", "armoury"]:
		$Hud.visible = false
		if stand_kind == "armoury":
			_armoury.open()
		else:
			_archive.open(int(stand.get("pad", -1)))
		return
	if stand_kind == "bench" or stand_kind == "assembly":
		$Hud.visible = false
		_bench.open(stand_kind == "assembly")
		return
	if stand_kind == "hub":
		$Hud.set_messages_shown(false)
		_notice.open(str(stand.name))
	elif stand_kind == "challenge":
		_start_challenge(stand)
	elif stand_kind == "shop":
		_buy(stand)
	elif stand_kind == "merchant":
		$Hud.say(Merchant.line())
	elif stand_kind == "plug":
		_plug_in()
	elif stand_kind == "malware":
		_take_malware(stand)
	else:
		_take_choice(stand)

func _shop_price(price: int) -> int:
	var discount: float = maxf(float(_player.get("shop_discount")), 0.0)
	return maxi(1, int(round(float(price) * FoeData.price_scale(_depth()) * (1.0 - discount))))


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
		Sfx.cue(self, "denied", -7.0, 1.0, 0.0, 0.2)
		return
	if kind_id == 3 and not _player.can_add_heart():
		_flash("MAX HEARTS")
		Sfx.cue(self, "denied", -7.0, 1.0, 0.0, 0.2)
		return
	var cyber: Resource = data.get("cybernetic") as Resource
	if kind_id == 2 and _owns_cyber(cyber):
		_flash("ALREADY OWNED")
		Sfx.cue(self, "denied", -7.0, 1.0, 0.0, 0.2)
		return
	if not Run.spend_scrap(price):
		_flash("NEED %d SCRAP" % price)
		Sfx.cue(self, "denied", -7.0, 1.0, 0.0, 0.2)
		return
	var granted: bool = false
	if health_item:
		_player.heal(int(data.get("heal_amount")))
		granted = true
	elif kind_id == 1 and data.get("weapon") != null:
		$Player/Weapon.call("set_weapon", data.get("weapon"), true)
		granted = true
	elif kind_id == 2 and cyber is ChipData:
		_player.call("equip_chip", cyber)
		granted = true
	elif kind_id == 2 and cyber != null and _player.has_method("equip_cybernetic"):
		_player.call("equip_cybernetic", cyber)
		Run.add_cybernetic(cyber)
		granted = true
	elif kind_id == 3:
		granted = _player.add_health_module()
	if not granted:
		Run.add_scrap(price)
		Run.scrap_earned -= price
		Run.stats.add("scrap", -price)
		Run.stats.add("spent", -price)
		_flash("CAN'T BUY")
		Sfx.cue(self, "denied", -7.0, 1.0, 0.0, 0.2)
		return
	Sfx.cue(self, "buy", -5.0)
	var saved: Dictionary = _room_state()
	var sold: Array = saved.get("sold", [])
	sold.append(index)
	saved["sold"] = sold
	_state[_cell] = saved
	_sink_stand(stand)
	if kind_id == 1:
		_reveal({"kind": "weapon", "display_name": str(data.get("display_name")), "data": data.get("weapon")})
	elif kind_id == 2:
		_reveal({"kind": "chip" if cyber is ChipData else "cybernetic", "display_name": str(data.get("display_name")), "description": str(cyber.get("description")), "data": cyber})
	else:
		_flash("BOUGHT %s" % str(data.get("display_name")).to_upper())

func _take_choice(stand: Dictionary) -> void:
	var choice: Dictionary = stand.get("choice", {})
	var index: int = int(stand.get("index", -1))
	var pickup: Area3D = PickupScript.new() as Area3D
	pickup.call("setup", "item", 1, true, choice)
	if not pickup.call("_grant", _player):
		pickup.free()
		_flash("CAN'T TAKE")
		Sfx.cue(self, "denied", -7.0, 1.0, 0.0, 0.2)
		return
	pickup.free()
	Sfx.cue(self, "get-item", -6.0)
	if _lesson >= 0:
		# The tutorial lets the player try both.
		_sink_stand(stand)
		_lesson_count += 1
		var left := "Now take the other one." if _lesson_count == 1 else "You have both."
		_tutorial.call("show_step", _lesson, "ITEMS", left, "interact" if _lesson_count == 1 else "", HudKey.touch, str(LESSONS[_lesson].note))
		_reveal(choice)
		return
	var saved: Dictionary = _room_state()
	saved["taken"] = index
	_state[_cell] = saved
	for other in _stands:
		var node: Node = other.get("node") as Node
		if node != null and is_instance_valid(node):
			var chosen: bool = int(other.get("index", -1)) == index
			node.call("lower", other.get("hatch"), chosen, 0.0 if chosen else 0.3)
	_stands.clear()
	_reveal(choice)

func on_item_taken(item: Dictionary) -> void:
	# Swapping back to a weapon already held this run needs no second reveal.
	if not bool(item.get("dropped", false)) and not bool(item.get("shown", false)):
		_reveal(item)

## Opens the boss case, then the usual collect screen.
func _open_boss_case(prize: Dictionary) -> void:
	_boss_payout = true
	_hush()
	_pause.call("set_allow_pause", false)
	$Hud.visible = false
	if prize.get("data") == null:
		_finish_boss_payout()
		return
	_case.open(prize, POOL.list_items())


func _on_boss_case_finished() -> void:
	if not _boss_payout:
		return
	var prize: Dictionary = _room_state().get("boss_prize", {})
	if prize.get("data") != null:
		_reveal(prize)
		if _popup.is_open():
			return
	_finish_boss_payout()


## Drops the boss prize, a possible heart, data, and a rare malware pedestal.
func _finish_boss_payout() -> void:
	_boss_payout = false
	_pause.call("set_allow_pause", true)
	if not _on_main_menu and not _pause.visible:
		$Hud.visible = true
	var saved: Dictionary = _room_state()
	if bool(saved.get("boss_paid", false)):
		_raise_portal(false)
		return
	saved["boss_paid"] = true
	var prize: Dictionary = saved.get("boss_prize", {})
	if prize.get("data") != null:
		prize["shown"] = true
		saved["boss_prize"] = prize
		if str(prize.get("kind", "")) == "weapon":
			var prize_at: Vector3 = _player.global_position + Vector3(1.2, 0, 0)
			for way: Vector3 in [Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK, Vector3.LEFT]:
				prize_at = _player.global_position + way * 1.2
				if debris_fits(prize_at + way * 0.4) and debris_fits(prize_at):
					break
			_spawn_item(prize_at, prize)
		elif not _grant_choice(prize):
			_spawn_item(_player.global_position + Vector3(1.2, 0, 0), prize)
	if bool(saved.get("boss_heart", false)):
		var spot: Vector3 = _player.global_position + Vector3(-1.2, 0, 0)
		for way: Vector3 in [Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]:
			spot = _player.global_position + way * 1.2
			if debris_fits(spot + way * 0.4) and debris_fits(spot):
				break
		_spawn_pickup(spot, "container", 1)
	# Leave the data where the boss fell. Walking over it picks it up.
	var core: Vector3 = saved.get("boss_death", _middle)
	_spawn_pickup(core, "data", Records.boss_data(_depth()))
	_state[_cell] = saved
	_spawn_boss_malware(saved)
	_raise_portal(false)


func _grant_choice(choice: Dictionary) -> bool:
	var pickup: Area3D = PickupScript.new() as Area3D
	pickup.call("setup", "item", 1, true, choice)
	var granted: bool = bool(pickup.call("_grant", _player))
	pickup.free()
	return granted


## Body mod, weapon or circuit. Pulse implants stay out of this offer.
func _roll_malware() -> Dictionary:
	for _i in 16:
		var picks: Array = _roll(1)
		if picks.is_empty():
			return {}
		var choice: Dictionary = picks[0]
		var data: Resource = choice.get("data") as Resource
		if str(choice.get("kind", "")) == "weapon" or data is ChipData:
			return choice
	return {}


func _spawn_boss_malware(saved: Dictionary) -> void:
	if not bool(saved.get("boss_paid", false)) or not bool(saved.get("malware", false)):
		return
	if bool(saved.get("malware_taken", false)):
		return
	var choice: Dictionary = saved.get("malware_offer", {})
	if choice.get("data") == null:
		return
	for stand in _stands:
		if str(stand.get("kind", "")) == "malware":
			return
	# South of the arena centre, clear of the boss portals.
	var at := _middle + Vector3(-4.2, 0.0, 3.6)
	if not debris_fits(at):
		at = _middle + Vector3(4.2, 0.0, 3.6)
	var hatch: Node3D = HatchScript.new() as Node3D
	# The take reveal pauses the tree. The hatch still has to sink the pedestal.
	hatch.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(hatch)
	hatch.call("setup", 0, _biome, at)
	_content.append(hatch)
	var stand: Node3D = StandScript.new() as Node3D
	stand.set("biome", _biome)
	stand.set("malware", true)
	var look: String = "weapon" if str(choice.get("kind", "")) == "weapon" else "chip"
	var weapon_id: String = ""
	var data: Resource = choice.get("data") as Resource
	if data != null:
		weapon_id = data.resource_path.get_file().get_basename()
	stand.call("setup", look, "MALWARE  %s  -1 HEART" % str(choice.get("display_name", "ITEM")).to_upper(), weapon_id)
	stand.call("set_price", -1, true)
	var cost := Label3D.new()
	cost.text = "-1 HEART"
	cost.font = preload("res://scripts/render/hud/hud_art.gd").FONT_BOLD
	cost.font_size = 64
	cost.pixel_size = 0.008
	cost.modulate = Color(1.0, 0.28, 0.55)
	cost.outline_size = 12
	cost.outline_modulate = Color(0.02, 0.01, 0.04)
	cost.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	cost.position = Vector3(0, 2.85, 0)
	var lift: Node3D = stand.get("_lift") as Node3D
	if lift != null:
		lift.add_child(cost)
	else:
		stand.add_child(cost)
	add_child(stand)
	stand.global_position = at
	_content.append(stand)
	_stands.append({"node": stand, "kind": "malware", "choice": choice, "hatch": hatch, "verb": "TAKE"})


func _take_malware(stand: Dictionary) -> void:
	if int(_player.get("health")) <= 2 or int(_player.get("max_health")) <= 2:
		_flash("NEED MORE HEALTH")
		Sfx.cue(self, "denied", -7.0, 1.0, 0.0, 0.2)
		return
	var choice: Dictionary = stand.get("choice", {})
	if not _grant_choice(choice):
		_flash("CAN'T TAKE")
		Sfx.cue(self, "denied", -7.0, 1.0, 0.0, 0.2)
		return
	_player.call("lose_heart_slot")
	var saved: Dictionary = _room_state()
	saved["malware_taken"] = true
	_state[_cell] = saved
	_sink_stand(stand)
	_reveal(choice)


## Pauses the run on a big look at what was just picked up.
func _reveal(item: Dictionary) -> void:
	if _in_lounge or _on_main_menu or _death_left >= 0.0 or item.get("data") == null:
		return
	var taken: Resource = item.get("data") as Resource
	if taken is WeaponData:
		Run.stats.add("weapons")
	elif taken is ChipData and (taken as ChipData).part_slot != "":
		Run.stats.add("body_mods")
	else:
		Run.stats.add("cybernetics")
	if _layout != null:
		_refresh_map()
	_hush()
	_popup.open(item)

func _hush() -> void:
	_prompt_left = 0.0
	$Hud.show_prompt("")
	$Hud.set_messages_shown(false)
	_music.process_mode = Node.PROCESS_MODE_ALWAYS

func _on_popup_closed() -> void:
	if not _on_main_menu and not _pause.visible:
		$Hud.visible = true
	_music.process_mode = Node.PROCESS_MODE_INHERIT
	$Hud.set_messages_shown(true)
	_lesson_wait = 0.0
	if _boss_payout:
		_finish_boss_payout()
	if not _owed_reveals.is_empty():
		_reveal_currency.call_deferred()

## Two portals rise side by side after a boss: one home to the workshop and one on to the next floor.
## After the last floor only the way home is left.
func _raise_portal(instant: bool) -> void:
	if _portal != null and is_instance_valid(_portal):
		return
	var onward := not _floors_left().is_empty()
	var at := _portal_spot(onward)
	if onward:
		_portal = _make_portal("ExitPortal", at + Vector3.RIGHT * PORTAL_GAP, instant, false)
		_portal.call("label", "NEXT FLOOR", "CONTINUE\nWITH YOUR GEAR", PortalScript.NEXT_FLOOR[0], PortalScript.NEXT_FLOOR[1])
		_home = _make_portal("HomePortal", at + Vector3.LEFT * PORTAL_GAP, instant, true)
	else:
		_portal = _make_portal("ExitPortal", at, instant, false)
		_home = _portal
	_home.call("label", "WORKSHOP", _home_note(), PortalScript.WORKSHOP[0], PortalScript.WORKSHOP[1])
	_portal.connect("opened", _on_portal_opened)
	if instant:
		_on_portal_opened()
	elif $Camera.has_method("frame_rise"):
		$Camera.call("frame_rise", at, Vector3.BACK, 4.2)

func _make_portal(title: String, at: Vector3, instant: bool, quiet: bool) -> Node3D:
	var portal: Node3D = PortalScript.new() as Node3D
	portal.name = title
	portal.set("quiet", quiet)
	add_child(portal)
	portal.global_position = at
	portal.scale = Vector3.ONE * PORTAL_SIZE
	portal.call("setup", instant)
	# Nobody is carried off by a portal that rose under their feet.
	portal.set("armed", not portal.call("covers", _player.global_position, 0.5))
	return portal

func _home_note() -> String:
	var kept := Run.data + _loose_data()
	var coin := Run.netcoin + _loose_data(false, "netcoin")
	var note := "EXTRACT"
	if kept > 0:
		note += "\nKEEP %d DATA" % kept
	if coin > 0:
		note += "\nKEEP %d NETCOIN" % coin
	return note

## The open floor nearest the top of the arena that fits the portals.
## The camera looks from the south, so the top is the north side. Entry side does not move them.
func _portal_spot(pair: bool) -> Vector3:
	var outline := _outline_for(_cell)
	var bounds: Rect2 = _outline_bounds(outline)
	var back := Vector2(0.0, -1.0)
	var half := bounds.size * 0.5
	var wide := (PORTAL_GAP if pair else 0.0) + PortalScript.SPAN * PORTAL_SIZE * 0.5 + 0.6
	var goal := bounds.get_center() + back * Vector2(maxf(half.x - wide - 3.0, 0.0), maxf(half.y - 5.5, 0.0))
	var best := _best_portal_spot(outline, bounds, goal, wide, true)
	if best.x == INF:
		best = _best_portal_spot(outline, bounds, goal, wide, false)
	if best.x == INF:
		best = bounds.get_center()
	return Vector3(best.x, 0.0, best.y)


## Nearest fitting spot to the top goal. The first pass stays in the north half so the pair never sits on the bottom.
func _best_portal_spot(outline: PackedVector2Array, bounds: Rect2, goal: Vector2, wide: float, north_only: bool) -> Vector2:
	var best := Vector2(INF, INF)
	var best_cost := INF
	var north_limit := bounds.get_center().y
	var x := ceilf(bounds.position.x + wide)
	while x <= bounds.end.x - wide:
		var y := ceilf(bounds.position.y + 2.0)
		while y <= bounds.end.y - 2.0:
			var spot := Vector2(x, y)
			if north_only and spot.y > north_limit:
				y += 1.0
				continue
			var cost := spot.distance_to(goal)
			if cost < best_cost and _portal_fits(outline, spot, wide):
				best = spot
				best_cost = cost
			y += 1.0
		x += 1.0
	return best

func _portal_fits(outline: PackedVector2Array, spot: Vector2, wide: float) -> bool:
	var dx := -wide
	while dx <= wide + 0.01:
		for dy: float in [-1.2, 0.0, 1.8]:
			var p := spot + Vector2(dx, dy)
			if not _inside(outline, p) or EnvShapes.wall_distance(outline, p) < 1.2:
				return false
			if not debris_fits(Vector3(p.x, 0.0, p.y)) or not _drop_fits(Vector3(p.x, 0.0, p.y), 0.6):
				return false
		dx += wide / 6.0
	return true

func _on_portal_opened() -> void:
	_flash("CHOOSE A PORTAL" if _home != _portal else "WALK INTO THE PORTAL")
	_prompt_left = 3.0

func _drop_portal() -> void:
	for portal in [_portal, _home]:
		if portal != null and is_instance_valid(portal):
			portal.free()
	_portal = null
	_home = null
	for title in ["ExitPortal", "HomePortal"]:
		var leftover: Node = get_node_or_null(title)
		if leftover != null:
			leftover.free()

func _check_portal() -> void:
	if _portal == null or not is_instance_valid(_portal) or _floor_clear_left >= 0.0:
		return
	var onward: bool = _home != _portal and bool(_portal.call("contains", _player.global_position))
	var homeward: bool = bool(_home.call("contains", _player.global_position))
	if not onward and not homeward:
		return
	Sfx.cue(self, "portal-enter", -4.0, 1.0, 0.0)
	# Data left lying in the arena comes along.
	Run.add_data(_loose_data(true))
	Run.add_netcoin(_loose_data(true, "netcoin"))
	if onward:
		_next_floor(true)
		return
	Sfx.cue(self, "run-complete", -3.0, 1.0, 0.0)
	_end_run(_floors_left().is_empty(), true)
	_floor_clear_left = 2.0

func _loose_data(take: bool = false, kind: String = "data") -> int:
	var sum := 0
	for node in _content:
		if node != null and is_instance_valid(node) and node.get_script() == PickupScript and node.get("kind") == kind and not node.get("taken"):
			sum += int(node.get("amount"))
			if take:
				node.set("taken", true)
				node.queue_free()
	return sum

func on_data_taken(amount: int) -> void:
	_flash("+%d DATA    EXTRACT TO KEEP IT" % amount)
	_prompt_left = 2.5
	if _home != null and is_instance_valid(_home):
		_home.call("retitle", _home_note())
	_owed_reveals.append(["data", amount])
	_reveal_currency()

func on_netcoin_taken(amount: int) -> void:
	_flash("+%d NETCOIN    EXTRACT TO KEEP IT" % amount)
	_prompt_left = 2.5
	if _home != null and is_instance_valid(_home):
		_home.call("retitle", _home_note())
	_owed_reveals.append(["netcoin", amount])
	_reveal_currency()

## Data and netcoin picked up and still to be shown, as [kind, amount].
var _owed_reveals: Array = []

## Every pickup of data or netcoin gets its reveal, waiting its turn behind any other.
func _reveal_currency() -> void:
	if _in_lounge or _on_main_menu or _death_left >= 0.0:
		_owed_reveals.clear()
	if _owed_reveals.is_empty() or _popup.is_open():
		return
	var next: Array = _owed_reveals.pop_front()
	var first := not bool(Run.records.get("met_" + str(next[0])))
	if first:
		Run.records.call("meet_" + str(next[0]))
	_hush()
	_popup.call("open_" + str(next[0]), int(next[1]), first)

func _owns_cyber(cyber: Resource) -> bool:
	if cyber == null:
		return false
	if cyber is ChipData:
		return Run.has_chip((cyber as ChipData).id)
	for owned in Run.cybernetics:
		if owned == cyber or (owned != null and not str(owned.resource_path).is_empty() and owned.resource_path == cyber.resource_path):
			return true
	return false

## The floor's calm track, or its fight track while a boss, miniboss or challenge is on.
func _play_floor_music() -> void:
	if _music != null:
		_music.call("play_floor", _biome, _locked and _layout != null and _kind_for(_cell) in FIGHT_MUSIC)

## Logs the run the moment it ends, so quitting during the summary loses nothing.
func _end_run(won: bool, extracted: bool = false) -> void:
	_pause.call("set_allow_pause", false)
	var carried := Run.data
	var safe := won or extracted
	var title := "RUN COMPLETE" if won else ("EXTRACTED" if extracted else "DEAD")
	if carried > 0:
		title += "\nDATA %s %d" % ["KEPT" if safe else "LOST", carried]
	var coin := Run.netcoin
	if coin > 0:
		title += "\nNETCOIN %s %d" % ["KEPT" if safe else "LOST", coin]
	if Run.stats.active and float(Run.stats.run.get("shots", 0.0)) <= 0.0:
		title += "\nNO SHOTS OR SWINGS"
	$Hud.show_summary(title)
	if not Run.stats.active:
		return
	var record := Sheet.snapshot(_player)
	record["data"] = carried
	record["netcoin"] = coin
	record["extracted"] = extracted and not won
	if carried > 0 or coin > 0:
		Sfx.later(self, 0.6 if safe else 0.9, "data-banked" if safe else "data-lost", -6.0)
	if safe:
		Run.stats.add("data", Run.bank_data())
		Run.stats.add("netcoin", Run.bank_netcoin())
	else:
		Run.data = 0
		Run.netcoin = 0
	Run.stats.finish("wins" if won else ("extracts" if extracted else "deaths"))
	var floors: Array = []
	for biome in _floors_done:
		floors.append(EnvBiome.title(biome))
	record["won"] = won
	record["stats"] = Run.stats.run.duplicate()
	record["floors"] = floors
	record["floor_count"] = _all_floors().size()
	if not won:
		record["fell"] = _fell_at()
	_ended = Run.records.add(record)

func _fell_at() -> String:
	var kind := _kind_for(_cell)
	if kind == "boss":
		for enemy in _enemies:
			if is_instance_valid(enemy) and enemy.get("title") is String and enemy.get("title") != "":
				return str(enemy.get("title")).to_upper()
		return "BOSS"
	return "" if kind == "combat" else kind.to_upper()

func _show_ending() -> void:
	if _boss_test or _level_test:
		_show_main_menu()
		return
	if _ended.is_empty():
		_pause.call("set_allow_pause", true)
		_enter_lounge()
		return
	$Hud.hide_summary()
	$Hud.visible = false
	_music.process_mode = Node.PROCESS_MODE_ALWAYS
	_archive.open_summary(_ended)

var _again := false

func _on_archive_again() -> void:
	_again = true

func _on_archive_closed() -> void:
	_on_popup_closed()
	if _again and not _ended.is_empty() and not _on_main_menu:
		_again = false
		_restart_run()
		return
	_again = false
	if not _ended.is_empty() and not _on_main_menu:
		_pause.call("set_allow_pause", true)
		_enter_lounge()

## Skip the lobby. After a death the next thing is another run.
func _restart_run() -> void:
	_ended = {}
	_death_left = -1.0
	_locked = false
	_layout = null
	_state.clear()
	_drop_debris()
	_cleared.clear()
	_visited.clear()
	_kinds.clear()
	Run.reset()
	_player.call("revive")
	_wear({})
	_player.set("foe_extra", 0.0)
	_player.set("_foe_owed", 0.0)
	$Hud.hide_summary()
	_pause.call("set_allow_pause", true)
	_start_floor(true)


func _flash(text: String) -> void:
	_prompt_left = 1.4
	$Hud.show_prompt(text)

func _spawn_pickup(at: Vector3, kind: String, amount: int, item: Dictionary = {}, needs_interact: bool = false) -> Area3D:
	var pickup: Area3D = PickupScript.new() as Area3D
	pickup.call("setup", kind, amount, needs_interact, item)
	add_child(pickup)
	pickup.global_position = _beside_solid(Vector3(at.x, 0, at.z))
	_content.append(pickup)
	if not _restoring:
		var rare: bool = kind in ["data", "netcoin", "key", "container", "module"] or (kind == "item" and not item.get("dropped", false))
		Sfx.cue(self, "drop-rare" if rare else "drop", -8.0 if rare else -10.0, 1.0, 0.05, 0.25)
	if kind in ["key", "container", "module"]:
		_flash({"module": "HEALTH MODULE", "container": "HEART CONTAINER"}.get(kind, kind.to_upper()))
	return pickup

## Flyers can die over a hole or a counter. Their drops land beside it, where the player can reach them.
## Searches outward for the nearest open floor, leaning toward the player.
func _beside_solid(at: Vector3) -> Vector3:
	if _drop_fits(at, RIM_DROP_GAP):
		return at
	var lean: Vector3 = _player.global_position - at
	var start: float = atan2(lean.z, lean.x)
	var reach := 0.3
	while reach < 14.0:
		var steps: int = maxi(12, ceili(TAU * reach / 0.4))
		for i in steps:
			var turn: float = start + TAU * ceili(i * 0.5) / steps * (1.0 if i % 2 == 0 else -1.0)
			var spot: Vector3 = at + Vector3(cos(turn), 0.0, sin(turn)) * reach
			if _drop_fits(spot, RIM_DROP_GAP):
				return spot
		reach += 0.3
	return at

func _drop_fits(at: Vector3, gap: float) -> bool:
	for hole in _blocked:
		var dx: float = at.x - hole.at.x
		var dz: float = at.z - hole.at.z
		var rim: float = float(hole.radius) + gap
		if dx * dx + dz * dz < rim * rim:
			return false
	if _in_lounge or _debris_outline.is_empty():
		return true
	var flat := Vector2(at.x, at.z)
	return _inside(_debris_outline, flat) and EnvShapes.wall_distance(_debris_outline, flat) >= DROP_WALL_GAP

func _spawn_item(at: Vector3, choice: Dictionary) -> void:
	_spawn_pickup(at, "item", 1, choice, true)

func _spawn_acid(at: Vector3) -> void:
	var acid: Area3D = AcidScript.new() as Area3D
	add_child(acid)
	acid.call("place", at)
	_content.append(acid)

func _spawn_slick(at: Vector3, fresh: bool = false) -> void:
	var slick: Area3D = SlickScript.new() as Area3D
	slick.set("fresh", fresh)
	add_child(slick)
	slick.call("place", at)
	_content.append(slick)

var _restoring := false

func _restore_pickups(saved: Dictionary) -> void:
	_restoring = true
	for drop in saved.get("pickups", []):
		var item: Dictionary = drop.get("item", {})
		if str(drop.kind) == "item":
			item = _freshen(item)
			if item.is_empty():
				continue
		_spawn_pickup(drop.at, str(drop.kind), int(drop.amount), item, bool(drop.get("interact", false)))
	_restoring = false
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
	for node in get_tree().get_nodes_in_group("prop_break"):
		node.remove_from_group("prop_break")
		node.call("finish")
	for holder in _debris.values():
		if holder.get_parent() == self:
			remove_child(holder)
	for node in _content:
		if node != null and is_instance_valid(node):
			node.free()
	_content.clear()
	_challenge = null
	_malware = null
	_stands.clear()
	_hatches.clear()
	$Hud.hush()
	$Hud.hide_reroll()

func _flat_distance(at: Vector3) -> float:
	var delta: Vector3 = _player.global_position - at
	return Vector2(delta.x, delta.z).length()

func _refresh_map() -> void:
	if _tutorial_run:
		$Hud.set_minimap([], {}, Vector2i.ZERO, [], false)
		return
	var cells: Array = []
	for cell in _layout.cells:
		cells.append(cell)
	var visited: Array = _visited.keys()
	var shown: bool = not _in_lounge and not _locked
	$Hud.set_minimap(visited, _kinds, _cell, cells, shown, (_player.get("parts") as Dictionary).has("map"))

# Tutorial. The assembly cutscene, then a short guided run through every mechanic in the same room.

const TutorialCard := preload("res://scripts/render/hud/tutorial_card.gd")
const Cutscene := preload("res://scripts/render/assembly_cutscene.gd")
const Factory := preload("res://scripts/render/cutscene/factory.gd")
const HudKey := preload("res://scripts/render/hud/hud_key.gd")
## Each step: title, words, the input it asks for, and what finishes it.
const LESSONS: Array[Dictionary] = [
	{"title": "MOVE", "text": "Move with WASD or the left stick. Walk into the glowing ring.", "touch": "Drag on the left side of the screen to move. Walk into the glowing ring.", "action": "move_up", "goal": "ring"},
	{"title": "SHOOT", "text": "Aim with the mouse or right stick and shoot down the training drone.", "touch": "Drag on the right side of the screen to aim and fire. Shoot down the training drone.", "action": "shoot", "goal": "dummy"},
	{"title": "DODGE", "text": "Dodge to dash straight through attacks. Your dodge comes back after a few seconds.", "touch": "Tap DODGE to dash straight through attacks. Your dodge comes back after a few seconds.", "action": "dodge", "goal": "dodge"},
	{"title": "SHOVE", "text": "Press Shove to knock a nearby enemy away. It is useful if you get boxed in.", "touch": "Tap SHOVE to knock a nearby enemy away. It is useful if you get boxed in.", "action": "shove", "goal": "shove"},
	{"title": "RELOAD", "text": "Guns reload by themselves when empty. Reload now to top up early.", "touch": "Guns reload by themselves when empty. Tap RELOAD to top up early.", "action": "reload", "goal": "reload"},
	{"title": "BURST", "text": "Burst is your ability. It blasts every enemy close to you, then recharges. Cybernetics can change Burst into something else. Get between the drones and fire it.", "touch": "Burst is your ability. It blasts every enemy close to you, then recharges. Cybernetics can change Burst. Get between the drones and tap BURST.", "action": "ability", "goal": "pulse"},
	{"title": "OTHER BURSTS", "text": "Pick up Beam Cast. The Burst icon changes, and Burst becomes a laser in the direction you aim. Aim at the drone and fire.", "touch": "Pick up Beam Cast. The Burst icon changes. Aim at the drone and tap BURST.", "action": "interact", "goal": "burst"},
	{"title": "HEARTS AND SHIELD", "text": "Hits cost hearts. Lose them all and the run is over. A shield blocks one hit. Pick up the heart to heal.", "action": "", "goal": "heart"},
	{"title": "SCRAP AND KEYS", "text": "Scrap buys gear and healing in shops. A key opens a locked room. Pick up both.", "action": "", "goal": "loot"},
	{"title": "BREAKABLES", "text": "Crates can drop loot. Red barrels explode, so keep your distance. Break something.", "action": "shoot", "goal": "break"},
	{"title": "ITEMS", "text": "Item rooms offer two choices: weapons, body mods, chips or Burst cybernetics. A new weapon replaces yours. Take both here.", "note": "IN A REAL RUN YOU CAN ONLY PICK ONE", "action": "interact", "goal": "item"},
	{"title": "DOORS", "text": "Floor arrows mark the door into the next room. Walk through the marked door.", "touch": "Floor arrows mark the door into the next room. Walk through the marked door.", "action": "move_up", "goal": "doors"},
	{"title": "FIGHT", "text": "Entering a room with enemies locks the doors until they are all destroyed. Clear the room.", "action": "", "goal": "fight"},
	{"title": "DATA AND NETCOIN", "text": "Bosses drop Data for body mods. Challenge rooms pay Netcoin for weapons. Take both, then escape to keep them.", "action": "", "goal": "coins"},
	{"title": "PORTALS", "text": "After a boss, the green portal takes you home with your Data and Netcoin. The cyan one leads to the next floor. Step into the green portal.", "action": "", "goal": "portal"},
]
var _tutorial: CanvasLayer
var _cutscene: Node3D
var _lesson := -1
var _lesson_goal := ""
var _lesson_mark := Vector3.ZERO
var _lesson_count := 0
var _lesson_wait := 0.0
var _lesson_done := -1.0
var _lesson_dead := -1.0
var _lesson_from := Vector3.ZERO
var _lesson_shield := false
var _lesson_bits: Array[Node] = []
var _lesson_foes: Array[Node3D] = []
var _tutorial_run := false
var _tutorial_exit := false
const TUTORIAL_HALL := Vector2i(0, 1)
const TUTORIAL_FIGHT := Vector2i(0, 2)
const TUTORIAL_SIDE := Vector2i(1, 1)

## Plays the assembly in the tutorial room, then starts the lessons without a reload.
func play_cutscene() -> void:
	_stage_tutorial()
	$Hud.visible = false
	_touch.held = true
	_cutscene = Cutscene.new()
	_cutscene.name = "Cutscene"
	add_child(_cutscene)
	_cutscene.connect("finished", _on_cutscene_done)
	_music.call("fade_out", 0.6)
	_cutscene.call("begin", self, _music)

func _on_cutscene_done() -> void:
	_stop_cutscene()
	$Hud.visible = true
	_music.call("play_floor", "forge", false)
	_begin_lessons()

func _stop_cutscene() -> void:
	if _cutscene == null:
		return
	var show := _cutscene
	_cutscene = null
	_touch.held = false
	if is_instance_valid(show):
		show.call("finish_now")

## Builds the factory. The cutscene and the lessons share it.
func _stage_tutorial() -> void:
	Sfx.cue(self, "ui-start", -5.0, 1.0, 0.0)
	_menu.call("hide_menu")
	_on_main_menu = false
	_player.visible = true
	_player.process_mode = Node.PROCESS_MODE_INHERIT
	$Hud.visible = true
	_pause.call("set_allow_pause", false)
	_in_lounge = false
	_wing = ""
	_drop_debris()
	_player.set("safe", false)
	Sfx.muted = true
	Run.reset()
	_player.call("revive")
	$Player/Weapon.call("set_weapon", PISTOL)
	Sfx.muted = false
	_run_seed = 7
	Run.set_run_seed(_run_seed)
	_biome = "plant"
	_floors_done = ["plant"]
	_tutorial_run = true
	_tutorial_exit = false
	var layout := FloorLayout.new()
	layout.cells = [Vector2i(0, 0), TUTORIAL_HALL, TUTORIAL_FIGHT, TUTORIAL_SIDE] as Array[Vector2i]
	layout.room_kinds = ["combat", "combat", "combat", "combat"] as Array[String]
	layout.room_seeds = [2, 3, 4, 5] as Array[int]
	layout.room_shapes = ["wide", "hall", "wide", "small"] as Array[String]
	layout.start_cell = Vector2i(0, 0)
	_layout = layout
	_cell = Vector2i(0, 0)
	_read_layout()
	_cleared.clear()
	_state.clear()
	_visited.clear()
	$Hud.set_data_home(false)
	$Hud.hide_summary()
	_lesson = 0
	_enter_room(Vector2i(0, 1), false)
	_lesson = -1
	_player.set("foe_extra", 0.0)
	_clear_enemies()
	_wipe_content()
	_props.clear()
	_wipe_lesson()
	_locked = false
	_lesson_dead = -1.0
	_player.global_position = Factory.start()
	$Camera.call("_snap")
	if _tutorial == null:
		_tutorial = TutorialCard.new()
		_tutorial.name = "Tutorial"
		add_child(_tutorial)
		_tutorial.connect("skip_requested", _end_tutorial.bind(false))
		$Player/Weapon.connect("reload_finished", func() -> void:
			if _lesson >= 0 and _lesson_goal == "reload":
				_lesson_count = 1)
	_tutorial.set("total", LESSONS.size())
	_tutorial.visible = false

func _begin_lessons() -> void:
	_tutorial.visible = true
	_lesson = -1
	_pause.call("set_allow_pause", true)
	_next_lesson()

## A death in the tutorial puts the player back at the start of the lesson they died in.
func _respawn_lesson() -> void:
	var gun: Resource = $Player/Weapon.get("weapon")
	var worn: Array = Run.chips.duplicate()
	var shield: bool = _lesson_goal == "fight" and _lesson_shield
	Sfx.muted = true
	Run.chips.clear()
	_player.call("revive")
	for chip in worn:
		_player.call("equip_chip", chip)
	$Player/Weapon.call("set_weapon", gun)
	if shield:
		_player.call("grant_shield")
	Sfx.muted = false
	_player.global_position = _lesson_from
	_clear_enemies()
	_wipe_lesson()
	_drop_debris()
	_locked = false
	_lesson_wait = 0.0
	_lesson_done = -1.0
	_begin_lesson(_lesson_goal)
	Sfx.cue(self, "recovered", -6.0, 1.0, 0.0)

func _tutorial_physics(delta: float) -> void:
	_prompt_left = maxf(_prompt_left - delta, 0.0)
	_grace = maxf(_grace - delta, 0.0)
	_move_doors(delta)
	if _lesson_dead >= 0.0:
		_lesson_dead -= delta
		if _lesson_dead < 0.0:
			_respawn_lesson()
		return
	_update_stands()
	if _popup.is_open():
		return
	if _try_tutorial_door(delta):
		return
	_tick_tutorial(delta)

## Walk through an open tutorial door into the next room.
func _try_tutorial_door(delta: float) -> bool:
	for door in _doors:
		_guide_through(door, delta)
		if _grace > 0.0 or _locked or float(door.open) < 0.85:
			continue
		var outward: Vector3 = door.outward
		var from: Vector3 = _player.global_position - door.at
		var depth: float = from.dot(outward)
		if depth > 0.15 or (depth > -DOOR_STEP and absf(from.dot(door.tangent)) < EnvPanels.DOOR_OPENING * 0.5):
			if _has_room(_cell + door.dir):
				_cell += door.dir
				_enter_room(-door.dir, false)
				Sfx.cue(self, "room-enter", -8.0, 1.0, 0.1)
				return true
	return false

## During the door lesson, only the door being explained and the way back stand open.
func _tutorial_door_open(door: Dictionary) -> bool:
	if door.dir == _explained_door():
		return true
	return _cell == TUTORIAL_HALL and door.dir == Vector2i(0, -1)

## The door the current lesson is pointing at.
func _explained_door() -> Vector2i:
	if _lesson_goal != "doors":
		return Vector2i(99, 0)
	if _cell == _layout.start_cell or _cell == TUTORIAL_HALL:
		return Vector2i(0, 1)
	return Vector2i(99, 0)

func _next_lesson() -> void:
	_lesson += 1
	_lesson_wait = 0.0
	_lesson_done = -1.0
	if _lesson >= LESSONS.size():
		_end_tutorial(true)
		return
	var lesson: Dictionary = LESSONS[_lesson]
	_lesson_goal = str(lesson.goal)
	_lesson_from = _player.global_position
	_lesson_shield = bool(_player.get("shielded"))
	var words := str(lesson.get("touch", lesson.text)) if HudKey.touch else str(lesson.text)
	_tutorial.call("show_step", _lesson, str(lesson.title), words, str(lesson.action), HudKey.touch, str(lesson.get("note", "")))
	_begin_lesson(_lesson_goal)

## Open floor near `away` from the middle, and never under the player's feet.
func _lesson_spot(away: Vector3, clear: float = 3.0) -> Vector3:
	var at := _middle + away
	if _flat_distance(at) < clear:
		var out := at - _player.global_position
		out.y = 0.0
		if out.length() < 0.2:
			out = (_middle - _player.global_position) if _flat_distance(_middle) > 0.5 else Vector3.FORWARD
		at = _player.global_position + out.normalized() * clear
	return _lesson_floor(at)

## Keeps a spot on the open factory floor, clear of the corners the bays cut out.
func _lesson_floor(at: Vector3) -> Vector3:
	if not _tutorial_factory():
		at.y = 0.0
		return _beside_solid(at)
	at.x = clampf(at.x, _middle.x - 10.5, _middle.x + 10.5)
	at.z = clampf(at.z, _middle.z - 6.5, _middle.z + 7.0)
	if at.x < -7.0 and at.z < -2.2:
		at.z = -2.2
	elif at.x < -6.8 and at.z > 3.2:
		at.z = 3.2
	elif at.x > 6.8 and at.z < -2.8:
		at.z = -2.8
	at.y = 0.0
	return _beside_solid(at)

func _lesson_drop(away: Vector3, kind: String, amount: int) -> void:
	_spawn_pickup(_lesson_spot(away, 3.5), kind, amount)
	_lesson_bits.append(_content.back())

func _begin_lesson(goal: String) -> void:
	_lesson_count = 0
	match goal:
		"ring":
			_lesson_mark = _lesson_spot(Vector3(0, 0, 0))
			_lesson_bits.append(_mark(_lesson_mark, Color(0.2, 0.95, 1.0), 1.0))
		"dummy":
			_dummy(_lesson_spot(Vector3(5.0, 0, -2.5), 4.0), 3.0)
		"shove":
			_lesson_count = int(_player.get("_part_fx").get("shove_count"))
			_dummy(_lesson_floor(_player.global_position + Vector3(1.15, 0.0, 0.0)), 999.0)
		"reload":
			var gun: Node = $Player/Weapon
			gun.call("fill_magazine")
			_lesson_count = 0
			gun.set("ammo", 2)
			gun.emit_signal("ammo_changed", 2, gun.call("_capacity"))
		"burst":
			var form: Resource = load("res://data/cybernetics/beam_cast.tres")
			_spawn_pickup(_lesson_spot(Vector3(2.2, 0, 0.4), 3.2), "item", 1, {"kind": "cybernetic", "display_name": "Beam Cast", "description": str(form.get("description")), "data": form}, true)
			_lesson_bits.append(_content.back())
			_dummy(_lesson_spot(Vector3(-2.4, 0, -0.8), 2.4), 999.0)
		"pulse":
			_lesson_mark = _lesson_spot(Vector3(-3.5, 0, 0.5), 3.5)
			_lesson_bits.append(_mark(_lesson_mark, Color(0.2, 0.95, 1.0), 0.9))
			var across := (_lesson_mark - _player.global_position).normalized().cross(Vector3.UP)
			for side: float in [-1.0, 1.0]:
				# Too tough for the pistol, so only the pulse finishes them.
				_dummy(_lesson_floor(_lesson_mark + across * 1.7 * side), 999.0)
			_ready_pulse()
		"heart":
			_player.call("grant_shield")
			_player.set("health", maxi(int(_player.get("health")) - 2, 1))
			_player.emit_signal("health_changed", _player.get("health"), _player.get("max_health"))
			_lesson_drop(Vector3(2.5, 0, 1.0), "health", 2)
		"loot":
			_lesson_drop(Vector3(-2.0, 0, -1.5), "scrap", 5)
			_lesson_drop(Vector3(-3.5, 0, 1.5), "key", 1)
		"break":
			var base := _lesson_spot(Vector3(1.5, 0, -1.5), 5.0)
			var kinds: Array[String] = ["boxes-c", "boxes-a", "explosive-barrel"]
			var offs: Array[Vector3] = [Vector3(-2.2, 0, 0), Vector3(-1.2, 0, 0.9), Vector3(2.4, 0, -0.4)]
			for i in kinds.size():
				var prop: StaticBody3D = BreakableScript.new() as StaticBody3D
				prop.name = "LessonCrate%d" % i
				prop.call("setup", kinds[i], "lesson%d" % i)
				add_child(prop)
				prop.global_position = _lesson_floor(base + offs[i])
				prop.connect("smashed", func(_at: Vector3, _oil: bool, _acid: bool) -> void: _lesson_count += 1)
				_lesson_bits.append(prop)
		"item":
			_lesson_items()
		"doors":
			_open_tutorial_hall()
		"fight":
			_locked = true
			_slam_wait = 0.0
			if _player.call("can_heal"):
				_player.call("heal", 99)
			var i := 0
			for scene: PackedScene in [SPIDER_SCENE, DRONE_SCENE, SPIDER_SCENE]:
				var foe: Node3D = scene.instantiate() as Node3D
				foe.name = "LessonFoe%d" % i
				add_child(foe)
				var turn := -PI * 0.5 + (i - 1) * 1.3
				var at := _player.global_position + Vector3(cos(turn), 0, sin(turn)) * 6.0
				if _lesson_floor(at).distance_to(_player.global_position) < 4.0:
					at = _player.global_position - Vector3(cos(turn), 0, sin(turn)) * 6.0
				foe.global_position = _lesson_floor(at)
				foe.connect("died", _on_enemy_died.bind(foe))
				_enemies.append(foe)
				i += 1
			Sfx.cue(self, "fight-start", -7.0, 1.0, 0.0)
			_music.call("play_floor", "forge", true)
		"coins":
			_lesson_drop(Vector3(-2.0, 0, 0.5), "data", 5)
			_lesson_drop(Vector3(2.0, 0, 0.5), "netcoin", 5)
		"portal":
			_raise_lesson_portal()

func _ready_pulse() -> void:
	_player.set("_ability_charge", 99.0)
	_player.set("ability_ready", true)
	_player.emit_signal("ability_changed", 1.0, true)

func _tick_tutorial(delta: float) -> void:
	if _lesson < 0 or _tutorial == null or not _tutorial.visible:
		return
	_lesson_wait += delta
	for foe in _lesson_foes:
		if is_instance_valid(foe) and float(foe.get("health")) > 0.0:
			foe.set("_hover_time", float(foe.get("_hover_time")) + delta * 3.2)
			foe.call("_face_dir", _player.global_position - foe.global_position)
	if _lesson_done >= 0.0:
		_lesson_done -= delta
		if _lesson_done < 0.0:
			_wipe_lesson()
			_next_lesson()
		return
	var done := false
	var rest := 0.5
	match _lesson_goal:
		"ring":
			done = _flat_distance(_lesson_mark) < 1.1
		"dummy":
			done = _foes_down()
			rest = 0.8
		"dodge":
			done = bool(_player.get("invulnerable"))
			rest = 0.8
		"shove":
			done = int(_player.get("_part_fx").get("shove_count")) > _lesson_count
			rest = 0.8
		"reload":
			done = _lesson_count == 1
		"burst":
			var taken: bool = _lesson_bits.all(func(n: Variant) -> bool: return not is_instance_valid(n) or bool(n.get("taken")))
			var hit := false
			for foe in _lesson_foes:
				if is_instance_valid(foe) and float(foe.get("health")) < 999.0:
					hit = true
			if taken and hit:
				for foe in _lesson_foes:
					if is_instance_valid(foe) and float(foe.get("health")) > 0.0:
						foe.call("take_damage", 9999.0, Vector2.RIGHT, 0.0)
				done = true
			elif taken and not bool(_player.get("ability_ready")) and _lesson_wait > 0.7:
				_flash("AIM AT THE DRONE")
				_ready_pulse()
			elif taken and bool(_player.get("ability_ready")):
				pass
			rest = 0.9
		"pulse":
			if not bool(_player.get("ability_ready")):
				for foe in _lesson_foes:
					if is_instance_valid(foe) and float(foe.get("health")) > 0.0 and _flat_distance(foe.global_position) <= Scale.metres(100.0) + 0.3:
						foe.call("take_damage", 9999.0, Vector2(foe.global_position.x - _player.global_position.x, foe.global_position.z - _player.global_position.z).normalized(), 100.0)
						_lesson_count += 1
				if _lesson_count == 0:
					_flash("GET CLOSER")
				_ready_pulse()
			done = _lesson_count > 0
			rest = 0.9
		"heart", "loot", "coins":
			done = _lesson_bits.all(func(n: Variant) -> bool: return not is_instance_valid(n) or bool(n.get("taken")))
			rest = 1.0 if _lesson_goal == "coins" else 0.6
		"break":
			done = _lesson_count >= 1
			rest = 1.4
		"item":
			done = _lesson_count >= 2
			rest = 2.5
		"doors":
			done = _cell == TUTORIAL_FIGHT
			rest = 0.6
		"fight":
			done = _enemies_down()
			if done:
				_locked = false
				FoeFx.clear(get_tree())
				Sfx.cue(self, "room-clear", -7.0, 1.0, 0.0)
				_music.call("play_floor", "forge", false)
				rest = 1.5
		"portal":
			if _portal != null and is_instance_valid(_portal) and bool(_portal.call("contains", _player.global_position)):
				Sfx.cue(self, "portal-enter", -4.0, 1.0, 0.0)
				Sfx.cue(self, "run-complete", -4.0, 1.0, 0.0)
				_end_tutorial(true)
			return
	if done:
		_lesson_done = rest

func _foes_down() -> bool:
	for foe in _lesson_foes:
		if is_instance_valid(foe) and float(foe.get("health")) > 0.0:
			return false
	return true

func _wipe_lesson() -> void:
	_stands.clear()
	for node in _lesson_bits:
		if is_instance_valid(node):
			node.queue_free()
	_lesson_bits.clear()
	for foe in _lesson_foes:
		if is_instance_valid(foe) and float(foe.get("health")) > 0.0:
			foe.call("take_damage", 9999.0)
	_lesson_foes.clear()

## A training drone that hovers in place and never fires.
func _dummy(at: Vector3, health: float) -> void:
	var dummy: Node3D = DRONE_SCENE.instantiate() as Node3D
	dummy.name = "LessonDrone%d" % _lesson_foes.size()
	add_child(dummy)
	dummy.global_position = at
	dummy.set_physics_process(false)
	dummy.set("health", health)
	dummy.connect("died", func() -> void: preload("res://scripts/render/test_death_fx.gd").blow(self, dummy))
	_enemies.append(dummy)
	_lesson_foes.append(dummy)
	Sfx.cue(self, "dummy-up", -8.0, 1.0, 0.05, 0.2)

func _mark(at: Vector3, colour: Color, size: float) -> Node3D:
	var ring := MeshInstance3D.new()
	ring.name = "LessonMark"
	var mesh := TorusMesh.new()
	mesh.inner_radius = size * 0.86
	mesh.outer_radius = size
	ring.mesh = mesh
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = colour
	ring.material_override = paint
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)
	ring.global_position = at + Vector3(0, 0.08, 0)
	ring.scale = Vector3(1, 0.3, 1)
	var beat := ring.create_tween().set_loops()
	beat.tween_property(ring, "scale", Vector3(1.12, 0.3, 1.12), 0.5).set_trans(Tween.TRANS_SINE)
	beat.tween_property(ring, "scale", Vector3(1, 0.3, 1), 0.5).set_trans(Tween.TRANS_SINE)
	return ring

## Opens the factory door and rebuilds the bay so the hallway can be entered.
func _open_tutorial_hall() -> void:
	if _tutorial_exit:
		return
	_tutorial_exit = true
	var keep := _player.global_position
	_enter_room(Vector2i(0, -1), false)
	_player.global_position = keep
	$Camera.call("_snap")

## The same pair of pedestals an item room has: one weapon and one body mod.
func _lesson_items() -> void:
	var choices: Array = []
	for want: String in ["res://data/weapons/shotgun.tres", "res://data/parts/bulwark_plating.tres"]:
		for it in POOL.list_items():
			if (it.data as Resource).resource_path == want:
				choices.append(it)
	if choices.size() < 2:
		choices = _roll(2)
	var saved := _room_state()
	saved["choices"] = choices
	saved["taken"] = -1
	var before := _content.size()
	var here := _player.global_position
	var centre := Vector3(clampf(here.x, -4.5, 4.5), 0.0, here.z - 3.8 if here.z > -2.0 else here.z + 3.8)
	_spawn_item_room(saved, centre)
	for i in range(before, _content.size()):
		_lesson_bits.append(_content[i])
	Sfx.cue(self, "hatch-open", -7.0, 1.0, 0.0)

func _raise_lesson_portal() -> void:
	# Locked to the tutorial fight-room spot shown on the finish screenshots.
	var at := Vector3(0.0, 0.0, -3.0)
	_portal = _make_portal("ExitPortal", at, false, false)
	_home = _portal
	_portal.call("label", "WORKSHOP", "FINISH TUTORIAL", PortalScript.WORKSHOP[0], PortalScript.WORKSHOP[1])
	$Camera.call("frame_rise", at, Vector3.BACK, 3.0)

func _end_tutorial(finished: bool) -> void:
	_stop_cutscene()
	if _tutorial != null:
		_tutorial.visible = false
	for foe in _lesson_foes:
		if is_instance_valid(foe):
			foe.free()
	_lesson_foes.clear()
	_wipe_lesson()
	_drop_portal()
	_clear_enemies()
	if finished:
		Run.records.finish_tutorial()
	_lesson = -1
	_lesson_dead = -1.0
	_locked = false
	_tutorial_run = false
	_tutorial_exit = false
	_show_main_menu()
