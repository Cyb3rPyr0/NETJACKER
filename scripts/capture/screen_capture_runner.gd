extends Node
## Drives the real game and saves 1280x720 stills. See screen_capture.gd for the run command.

const ROOM: PackedScene = preload("res://scenes/render/test_room.tscn")
const FloorGenerator := preload("res://scripts/floor/floor_generator.gd")
const WIDTH := 1280
const HEIGHT := 720
const LAYOUT_SEED := 17
const SEED_TRIES := 240
const FLOORS: Array[String] = ["forge", "market", "vault", "clinic", "undercity", "transit", "casino", "station", "dojo", "plant"]
const ROOM_KINDS: Array[String] = ["start", "combat", "shop", "item", "cache", "boss", "challenge", "malware", "miniboss"]
const DOOR_DIRS: Array[Vector2i] = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
const OWN_SHAPE: Array[String] = ["shop", "item", "boss", "cache", "challenge", "malware"]

var _out := ""
var _room: Node3D
var _saved: Array[String] = []
var _failed: Array[String] = []
var _notes: Array[String] = []
var _forced: Array[String] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_out = ProjectSettings.globalize_path("res://captures/screens")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			_out = arg.substr(4)
	DirAccess.make_dir_recursive_absolute(_out)
	_clear_old()
	DisplayServer.window_set_size(Vector2i(WIDTH, HEIGHT))
	_hide_fps()
	_room = ROOM.instantiate() as Node3D
	add_child(_room)
	await _frames(4)
	await _capture_menus()
	await _capture_tutorial()
	await _capture_workshop()
	await _capture_floors()
	_write_index()
	print("CAPTURE_DONE saved=%d failed=%d out=%s" % [_saved.size(), _failed.size(), _out])
	get_tree().quit(0 if _failed.is_empty() and not _saved.is_empty() else 1)


func _clear_old() -> void:
	var dir := DirAccess.open(_out)
	if dir == null:
		return
	dir.list_dir_begin()
	var name := dir.get_next()
	while name != "":
		if not dir.current_is_dir() and (name.ends_with(".png") or name == "INDEX.txt"):
			dir.remove(name)
		name = dir.get_next()
	dir.list_dir_end()


func _hide_fps() -> void:
	var settings := get_node_or_null("/root/GameSettings")
	if settings == null:
		return
	var fps: CanvasItem = settings.get("_fps")
	if fps != null:
		fps.visible = false


func _capture_menus() -> void:
	var menu: CanvasLayer = _room.get_node("MainMenu")
	await _seconds(1.0)
	await _shot("menu-main")
	var wrap: Control = menu.get("_menu_wrap")
	wrap.visible = false
	menu.get("_stats").open(false)
	await _seconds(0.45)
	await _shot("menu-stats")
	menu.get("_stats").close()
	await _frames(4)
	menu.call("_show_options")
	await _seconds(0.45)
	await _shot("menu-settings")
	menu.call("_close_options")
	await _frames(4)
	menu.call("_show_bosses")
	await _seconds(0.35)
	await _shot("menu-boss-test")
	menu.call("_close_bosses")
	await _frames(4)
	menu.call("_show_levels")
	await _seconds(0.35)
	await _shot("menu-level-select")
	menu.call("_close_levels")
	await _frames(4)


func _capture_tutorial() -> void:
	_room.call("play_cutscene")
	await _seconds(12.0)
	await _shot("tutorial-cutscene")
	var show: Node = _room.get("_cutscene")
	if show != null:
		show.call("finish_now")
		_room.call("_on_cutscene_done")
	else:
		_notes.append("tutorial cutscene was already gone before skip")
	await _seconds(0.6)
	await _shot("tutorial-move")
	_jump_lesson(10)
	await _seconds(0.5)
	await _shot("tutorial-items")
	_jump_lesson(11)
	await _seconds(0.45)
	_room.set("_cell", _room.TUTORIAL_HALL)
	_room.call("_enter_room", Vector2i(0, -1), false)
	await _seconds(0.55)
	await _shot("tutorial-hall")
	_room.set("_cell", _room.TUTORIAL_FIGHT)
	_room.call("_enter_room", Vector2i(0, -1), false)
	await _seconds(0.55)
	await _shot("tutorial-fight-room")
	_room.set("_cell", _room.TUTORIAL_SIDE)
	_room.call("_enter_room", Vector2i(-1, 0), false)
	await _seconds(0.55)
	await _shot("tutorial-side-room")
	_room.set("_cell", _room.TUTORIAL_FIGHT)
	_room.call("_enter_room", Vector2i(0, -1), false)
	await _seconds(0.4)
	_jump_lesson(12)
	await _seconds(0.5)
	await _shot("tutorial-fight")
	_jump_lesson(14)
	await _seconds(1.4)
	await _shot("tutorial-portals")
	_room.call("_end_tutorial", false)
	await _seconds(0.7)


func _jump_lesson(index: int) -> void:
	_room.set("_lesson", index - 1)
	_room.call("_next_lesson")


func _capture_workshop() -> void:
	_room.call("_on_menu_start")
	await _seconds(0.8)
	await _shot("workshop")
	_room.get_node("Hud").visible = false
	_room.get("_bench").open(true)
	await _seconds(0.55)
	await _shot("workshop-assembly")
	_room.get("_bench").close()
	_room.get_node("Hud").visible = true
	await _frames(6)
	_room.get_node("Hud").visible = false
	_room.get("_bench").open(false)
	await _seconds(0.55)
	await _shot("workshop-bench")
	_room.get("_bench").close()
	_room.get_node("Hud").visible = true
	await _frames(6)
	_room.call("_build_wing", "armoury")
	await _seconds(0.7)
	await _shot("workshop-armoury")
	_room.get_node("Hud").visible = false
	_room.get("_armoury").open()
	await _seconds(0.5)
	await _shot("workshop-armoury-screen")
	_room.get("_armoury").close()
	_room.get_node("Hud").visible = true
	await _frames(6)
	_room.call("_build_lounge")
	await _frames(8)
	_room.call("_build_wing", "archive")
	await _seconds(0.7)
	await _shot("workshop-archive")
	_room.get_node("Hud").visible = false
	_room.get("_archive").open(-1)
	await _seconds(0.5)
	await _shot("workshop-archive-screen")
	_room.get("_archive").close()
	_room.get_node("Hud").visible = true
	await _frames(4)
	_room.call("_show_main_menu")
	await _seconds(0.7)


func _capture_floors() -> void:
	var pause_done := false
	for biome in FLOORS:
		_room.call("_on_menu_level", biome)
		if not await _wait_floor(biome):
			_failed.append("floor-%s (loader timeout)" % biome)
			_room.call("_show_main_menu")
			await _seconds(0.4)
			continue
		_pin_layout(biome)
		for kind in ROOM_KINDS:
			var cell := _cell_for(kind)
			if cell == Vector2i(999, 999):
				_notes.append("%s %s missing after layout pin" % [biome, kind])
				continue
			await _enter_cell(cell)
			_settle_room()
			await _seconds(0.55)
			await _shot("room-%s-%s" % [biome, kind])
			if not pause_done and biome == "forge" and kind == "combat":
				await _capture_pause()
				pause_done = true
		await _capture_curse(biome)
		_room.call("_show_main_menu")
		await _seconds(0.45)
	if not pause_done:
		_notes.append("pause was not opened; no forge combat room captured")


func _wait_floor(biome: String) -> bool:
	var waited := 0.0
	while waited < 90.0:
		var menu := _room.get_node_or_null("MainMenu")
		var loader := _room.get_node_or_null("Loader")
		var loading := loader != null and bool(loader.get("busy"))
		var player: Node = _room.get_node("Player")
		var layout = _room.get("_layout")
		if bool(player.visible) and (menu == null or not bool(menu.visible)) and not loading and layout != null and not bool(_room.get("_in_lounge")):
			print("FLOOR_READY ", biome)
			return true
		await get_tree().process_frame
		waited += get_process_delta_time()
	push_error("loader timeout for %s" % biome)
	return false


func _pin_layout(biome: String) -> void:
	var layout: Resource = _best_layout()
	_ensure_kinds(layout, biome)
	_room.set("_layout", layout)
	_room.call("_read_layout")
	_room.get("_cleared").clear()
	_room.get("_visited").clear()
	_room.get("_state").clear()
	_room.get("_kinds").clear()
	_room.call("_read_layout")


func _best_layout() -> Resource:
	var wanted: Array[String] = ["shop", "item", "cache", "boss", "challenge", "malware", "miniboss"]
	var best: Resource = null
	var best_score := -1
	for seed_value in range(LAYOUT_SEED, LAYOUT_SEED + SEED_TRIES):
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value
		var layout: Resource = FloorGenerator.generate(rng, true)
		var have: Dictionary = {}
		var extra_combat := 0
		var start: Vector2i = layout.start_cell
		var cells: Array = layout.cells
		var kinds: Array = layout.room_kinds
		for i in cells.size():
			have[str(kinds[i])] = true
			if str(kinds[i]) == "combat" and cells[i] != start:
				extra_combat += 1
		var score := extra_combat
		for kind in wanted:
			if have.has(kind):
				score += 10
		if score > best_score:
			best_score = score
			best = layout
		if extra_combat >= 1 and score >= wanted.size() * 10 + 1:
			return layout
	return best


func _ensure_kinds(layout: Resource, biome: String) -> void:
	var start: Vector2i = layout.start_cell
	var cells: Array = layout.cells
	var kinds: Array = layout.room_kinds
	var shapes: Array = layout.room_shapes
	var have: Dictionary = {}
	for k in kinds:
		have[str(k)] = true
	var wanted: Array[String] = ["shop", "item", "cache", "boss", "challenge", "malware", "miniboss"]
	for kind in wanted:
		if have.has(kind):
			continue
		var at := _spare_combat(cells, kinds, start, 2)
		if at < 0:
			_notes.append("%s has no spare combat room for %s" % [biome, kind])
			continue
		kinds[at] = kind
		if kind in OWN_SHAPE:
			shapes[at] = kind
		have[kind] = true
		_forced.append("%s %s" % [biome, kind])
	layout.set("room_kinds", kinds)
	layout.set("room_shapes", shapes)


func _spare_combat(cells: Array, kinds: Array, start: Vector2i, keep: int) -> int:
	var combat_left := 0
	for i in cells.size():
		if str(kinds[i]) == "combat" and cells[i] != start:
			combat_left += 1
	if combat_left < keep:
		return -1
	for i in cells.size():
		if str(kinds[i]) == "combat" and cells[i] != start:
			return i
	return -1


func _capture_curse(biome: String) -> void:
	var layout: Resource = _room.get("_layout")
	var start: Vector2i = layout.start_cell
	var cells: Array = layout.cells
	var kinds: Array = layout.room_kinds
	var at := _spare_combat(cells, kinds, start, 1)
	if at < 0:
		_notes.append("%s curse could not be opened: no leftover combat room" % biome)
		return
	kinds[at] = "curse"
	layout.set("room_kinds", kinds)
	_room.set("_layout", layout)
	_room.call("_read_layout")
	_forced.append("%s curse" % biome)
	await _enter_cell(cells[at])
	_settle_room()
	await _seconds(0.55)
	await _shot("room-%s-curse" % biome)


func _cell_for(kind: String) -> Vector2i:
	var layout = _room.get("_layout")
	var start: Vector2i = layout.start_cell
	if kind == "start":
		return start
	var cells: Array = layout.cells
	var kinds: Array = layout.room_kinds
	for i in cells.size():
		if kind == "combat":
			if str(kinds[i]) == "combat" and cells[i] != start:
				return cells[i]
		elif str(kinds[i]) == kind:
			return cells[i]
	return Vector2i(999, 999)


func _enter_cell(cell: Vector2i) -> void:
	_room.set("_cell", cell)
	var from_dir := Vector2i(0, 1)
	for dir in DOOR_DIRS:
		if _room.call("_has_room", cell + dir):
			from_dir = dir
			break
	_room.call("_enter_room", from_dir, false)
	await _frames(3)


func _settle_room() -> void:
	var intro: Node = _room.get("_intro")
	if intro != null and intro.has_method("is_open") and bool(intro.call("is_open")):
		intro.call("close")
	if get_tree().paused:
		get_tree().paused = false
	_room.get("_pause").call("set_allow_pause", true)
	_room.get_node("Player").visible = true
	_room.get_node("Hud").visible = true


func _capture_pause() -> void:
	var pause: CanvasLayer = _room.get("_pause")
	pause.call("set_allow_pause", true)
	pause.call("pause")
	await _seconds(0.4)
	await _shot("pause")
	pause.call("resume")
	await _frames(4)


func _shot(stem: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img == null or img.is_empty():
		_failed.append(stem)
		push_error("empty capture %s" % stem)
		return
	if img.get_width() != WIDTH or img.get_height() != HEIGHT:
		img.resize(WIDTH, HEIGHT, Image.INTERPOLATE_BILINEAR)
	var path := "%s/%s.png" % [_out, stem]
	var err := img.save_png(path)
	if err != OK:
		_failed.append(stem)
		push_error("save_png failed %s err=%s" % [path, err])
		return
	_saved.append(stem)
	print("CAPTURED ", stem, " ", path)


func _write_index() -> void:
	var lines: PackedStringArray = []
	lines.append("NETJACKER screen capture")
	lines.append("size %dx%d" % [WIDTH, HEIGHT])
	lines.append("count %d" % _saved.size())
	for stem in _saved:
		lines.append(stem)
	if not _forced.is_empty():
		lines.append("forced-kinds")
		for row in _forced:
			lines.append(row)
	if not _notes.is_empty():
		lines.append("notes")
		for row in _notes:
			lines.append(row)
	if not _failed.is_empty():
		lines.append("failed")
		for row in _failed:
			lines.append(row)
	var path := "%s/INDEX.txt" % _out
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file != null:
		file.store_string("\n".join(lines) + "\n")


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _seconds(t: float) -> void:
	await get_tree().create_timer(t, true, false, true).timeout
