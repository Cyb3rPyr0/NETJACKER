class_name FloorManager
extends Node2D
## Builds a floor from a FloorLayout. Every room is instantiated once and kept alive so its
## state (dead enemies, open doors) persists. Only the current room is in the tree.
## This node is a Node2D so rooms share the same 2D canvas as the player. A plain Node
## parent makes Godot draw the room on top of the player and other world objects.

signal room_changed(cell: Vector2i, room: Room)

const FADE_TIME: float = 0.15
const FADE_LAYER: int = 20
const DIRECTIONS: Array[Vector2i] = [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]

var current_cell: Vector2i = Vector2i.ZERO
var current_room: Room

var _rooms: Dictionary = {}
## Cells the player has entered this floor. The minimap reads this and nothing else.
var _visited: Dictionary = {}
## Cell -> "shop", "boss" or "room", recorded when the floor is built.
var _kinds: Dictionary = {}
var _player: Node2D
var _transitioning: bool = false
var _frozen: bool = false
var _saved_weapons_mode: Node.ProcessMode = Node.PROCESS_MODE_INHERIT
# Bumped by start() so a transition still running from an older floor stops quietly.
var _epoch: int = 0
var _fade_tween: Tween

var _holder: Node2D
var _fade: ColorRect


func _ready() -> void:
	_holder = Node2D.new()
	_holder.name = "Rooms"
	add_child(_holder)
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = FADE_LAYER
	add_child(layer)
	_fade = ColorRect.new()
	_fade.color = Color(0.0, 0.0, 0.0, 0.0)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_fade)


## Builds (or rebuilds) the floor and puts the player in the first room.
## `entry_from` is the door side the player arrives through, such as Vector2i.DOWN
## after walking north out of the lounge. Zero uses the room's PlayerSpawn.
func start(layout: Resource, player: Node2D, entry_from: Vector2i = Vector2i.ZERO) -> void:
	# Read through get() so this works even before Godot has refreshed its class cache.
	var cells: Array = layout.get("cells")
	var scenes: Array = layout.get("rooms")
	var start_cell: Vector2i = layout.get("start_cell")
	var kinds: Array = layout.get("room_kinds") if layout.get("room_kinds") != null else []
	var seeds: Array = layout.get("room_seeds") if layout.get("room_seeds") != null else []
	var shapes: Array = layout.get("room_shapes") if layout.get("room_shapes") != null else []
	_epoch += 1
	_transitioning = false
	_player = player
	_unfreeze_player()
	_free_projectiles()
	_clear_rooms()
	_visited.clear()
	_kinds.clear()

	for i: int in cells.size():
		var cell: Vector2i = cells[i]
		var scene: PackedScene = scenes[i]
		var room: Room = scene.instantiate() as Room
		var open: Array[Vector2i] = []
		for direction: Vector2i in DIRECTIONS:
			if cells.has(cell + direction):
				open.append(direction)
		if room.has_method("build_scrapyard"):
			var kind: String = str(kinds[i]) if i < kinds.size() else "combat"
			var seed_value: int = int(seeds[i]) if i < seeds.size() else i + 1
			var shape: String = str(shapes[i]) if i < shapes.size() else "wide"
			room.call("build_scrapyard", kind, seed_value, shape, open, cell == start_cell)
		room.configure(open)
		room.door_entered.connect(_on_door_entered.bind(cell))
		_rooms[cell] = room
		_kinds[cell] = _kind_of(room)

	current_cell = start_cell
	current_room = _rooms[current_cell]
	_holder.add_child(current_room)
	if entry_from != Vector2i.ZERO:
		_player.teleport_to(current_room.get_entry_position(entry_from))
	else:
		_player.teleport_to(current_room.get_player_spawn())
	_player.call("set_camera_limits", current_room.get_bounds())
	current_room.activate()
	_visited[current_cell] = true
	room_changed.emit(current_cell, current_room)


## Removes the current floor so the player can return to the lounge.
func stop() -> void:
	_epoch += 1
	_transitioning = false
	_unfreeze_player()
	_free_projectiles()
	if current_room != null and current_room.is_inside_tree():
		current_room.deactivate()
		_holder.remove_child(current_room)
	_clear_rooms()
	_visited.clear()
	_kinds.clear()


## Every cell on this floor. The minimap uses these only to place visited rooms.
## It must not draw a cell that the player has not entered.
func get_floor_cells() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for cell: Variant in _rooms.keys():
		cells.append(cell)
	return cells



## Rooms entered so far. Unvisited rooms are left out on purpose.
func get_visited_cells() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for cell: Variant in _visited.keys():
		cells.append(cell)
	return cells


## Map label for a visited room. Unknown or unvisited cells read as a normal room.
func get_room_kind(cell: Vector2i) -> String:
	if not _visited.has(cell):
		return "room"
	return str(_kinds.get(cell, "room"))


## Fades the screen to black. Await it to wait for the fade to finish.
func fade_out(time: float = FADE_TIME) -> void:
	await _start_fade(1.0, time).finished


## Fades the screen back in from black.
func fade_in(time: float = FADE_TIME) -> void:
	await _start_fade(0.0, time).finished


func is_transitioning() -> bool:
	return _transitioning


func _on_door_entered(direction: Vector2i, cell: Vector2i) -> void:
	if _transitioning or cell != current_cell or _player == null:
		return
	if _player.get("dead") == true or not _rooms.has(cell + direction):
		return
	_change_room(direction)


func _change_room(direction: Vector2i) -> void:
	_transitioning = true
	var epoch: int = _epoch
	_freeze_player()
	await fade_out()
	if epoch != _epoch:
		return

	current_room.deactivate()
	_holder.remove_child(current_room)
	_free_projectiles()
	current_cell += direction
	current_room = _rooms[current_cell]
	# Move the player before the room enters the tree, so no door trigger ever overlaps the old position.
	_player.teleport_to(current_room.get_entry_position(-direction))
	_holder.add_child(current_room)
	_player.call("set_camera_limits", current_room.get_bounds())

	var fade: Tween = _start_fade(0.0, FADE_TIME)
	current_room.activate()
	_visited[current_cell] = true
	room_changed.emit(current_cell, current_room)
	await fade.finished
	if epoch != _epoch:
		return
	_unfreeze_player()
	_transitioning = false


func _start_fade(alpha: float, time: float) -> Tween:
	if _fade_tween != null:
		_fade_tween.kill()
	_fade_tween = create_tween()
	_fade_tween.tween_property(_fade, "color:a", alpha, time)
	return _fade_tween


## Stops the player's movement and weapons and clears any velocity. The player keeps its
## process mode on purpose: a PROCESS_MODE_DISABLED body leaves the physics space, so
## teleporting it would leave a stale position that re-triggers doors when it returns.
func _freeze_player() -> void:
	if _frozen or _player == null:
		return
	_frozen = true
	_player.set_physics_process(false)
	_player.set("velocity", Vector2.ZERO)
	_player.set("_move_velocity", Vector2.ZERO)
	var weapons: Node = _player.get_node_or_null("WeaponController")
	if weapons != null:
		_saved_weapons_mode = weapons.process_mode
		weapons.process_mode = Node.PROCESS_MODE_DISABLED


func _unfreeze_player() -> void:
	if not _frozen or _player == null:
		return
	_frozen = false
	_player.set_physics_process(true)
	var weapons: Node = _player.get_node_or_null("WeaponController")
	if weapons != null:
		weapons.process_mode = _saved_weapons_mode

func _free_projectiles() -> void:
	for node: Node in get_tree().get_nodes_in_group("projectiles"):
		node.queue_free()


func _clear_rooms() -> void:
	for room: Room in _rooms.values():
		if room.is_inside_tree():
			room.get_parent().remove_child(room)
		room.free()
	_rooms.clear()
	current_room = null


func _kind_of(room: Room) -> String:
	if room.is_in_group("boss_room"):
		return "boss"
	if room.is_in_group("shop_room"):
		return "shop"
	if room.is_in_group("item_room"):
		return "item"
	return "room"
