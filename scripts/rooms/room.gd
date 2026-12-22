class_name Room
extends Node2D
## Base script for a hand-built room (see scenes/rooms/room_base.tscn). Rooms have their
## top-left at (0, 0). Doors sit under `Doors`, enemies under `Enemies` (disabled until the
## room is activated), crates under `Breakables` and cover under `Obstacles`.
##
## Flow: configure() once with the neighbour directions, activate() when the player enters,
## deactivate() when the player leaves. Combat rooms lock every door until all enemies are dead.

## Emitted once when the last enemy has died and the doors unlock.
signal cleared
## Re-emitted from the doors when the player walks into an open doorway.
signal door_entered(direction: Vector2i)

const DoorScript = preload("res://scripts/rooms/door.gd")
const DEFAULT_CLEAR_REWARDS: RoomClearRewards = preload("res://data/rewards/room_clear.tres")
## Distance from a door's centre to where the player appears when entering through it.
const ENTRY_DISTANCE: float = 110.0

@export var size: Vector2 = Vector2(1152, 704)
## First-clear drop table. Leave empty to use data/rewards/room_clear.tres.
@export var clear_rewards: RoomClearRewards = DEFAULT_CLEAR_REWARDS

## True once the room has no living enemies (immediately for enemy-free rooms after activate()).
## Note: named `is_cleared` because GDScript does not allow a variable and a signal both called `cleared`.
var is_cleared: bool = false

var _active: bool = false
var _tracked: Dictionary = {}
var _dead: Dictionary = {}
var _check_queued: bool = false
## True if this room started with at least one enemy. Empty rooms never roll a clear reward.
var _had_enemies: bool = false
## First-clear reward is rolled at most once, even if the player leaves and returns.
var _clear_reward_claimed: bool = false


func _ready() -> void:
	var enemies: Node = get_node("Enemies")
	enemies.process_mode = Node.PROCESS_MODE_DISABLED
	for door: DoorScript in _get_doors():
		door.entered.connect(_on_door_entered)
	for enemy: Node in enemies.get_children():
		_track_enemy(enemy)
	_had_enemies = enemies.get_child_count() > 0
	enemies.child_entered_tree.connect(_track_enemy)


## Returns the room's rectangle in global coordinates.
func get_bounds() -> Rect2:
	return Rect2(global_position, size)


## Returns the global position where the player should start in this room.
func get_player_spawn() -> Vector2:
	var spawn: Marker2D = get_node("PlayerSpawn") as Marker2D
	return spawn.global_position


## Enables only the doors facing `open_directions`; every other door becomes a plain wall.
## Enabled doors start unlocked unless the room is active and still has enemies.
func configure(open_directions: Array[Vector2i]) -> void:
	var lock: bool = _should_lock()
	for door: DoorScript in _get_doors():
		door.set_enabled(open_directions.has(door.direction))
		door.set_locked(lock)


## Global position where the player appears after arriving through the door on side
## `entering_from` (arriving via the west door means Vector2i.LEFT).
func get_entry_position(entering_from: Vector2i) -> Vector2:
	var door: DoorScript = _find_door(entering_from)
	if door == null:
		return get_player_spawn()
	return door.global_position + Vector2(-entering_from) * ENTRY_DISTANCE


## Called when the player has entered. Locks the doors and wakes the enemies if any are alive.
func activate() -> void:
	_active = true
	if is_cleared:
		_set_doors_locked(false)
		return
	if _alive_count() == 0:
		is_cleared = true
		_set_doors_locked(false)
		return
	get_node("Enemies").process_mode = Node.PROCESS_MODE_INHERIT
	_set_doors_locked(true)


## Called when the player leaves. Freezes the enemies again and opens the doors.
func deactivate() -> void:
	_active = false
	get_node("Enemies").process_mode = Node.PROCESS_MODE_DISABLED
	_set_doors_locked(false)


func _should_lock() -> bool:
	return _active and not is_cleared and _alive_count() > 0


func _get_doors() -> Array[DoorScript]:
	var doors: Array[DoorScript] = []
	for child: Node in get_node("Doors").get_children():
		var door: DoorScript = child as DoorScript
		if door != null:
			doors.append(door)
	return doors


func _find_door(direction: Vector2i) -> DoorScript:
	for door: DoorScript in _get_doors():
		if door.direction == direction:
			return door
	return null


func _set_doors_locked(value: bool) -> void:
	for door: DoorScript in _get_doors():
		door.set_locked(value)


func _track_enemy(enemy: Node) -> void:
	var id: int = enemy.get_instance_id()
	if _tracked.has(id):
		return
	_tracked[id] = true
	if enemy.has_signal("died"):
		enemy.connect("died", _on_enemy_died.bind(id))
	enemy.tree_exiting.connect(_queue_check)


func _on_enemy_died(id: int) -> void:
	_dead[id] = true
	_queue_check()


func _queue_check() -> void:
	if _check_queued:
		return
	_check_queued = true
	_check_cleared.call_deferred()


func _check_cleared() -> void:
	_check_queued = false
	if not _active or is_cleared:
		return
	if _alive_count() > 0:
		return
	is_cleared = true
	_set_doors_locked(false)
	_try_spawn_clear_reward()
	cleared.emit()


## Combat rooms may drop scrap, health, or nothing the first time they are cleared.
## Lounge, shop, item and boss rooms are skipped. The boss keeps its own heart and scrap drop.
func _try_spawn_clear_reward() -> void:
	if _clear_reward_claimed:
		return
	_clear_reward_claimed = true
	if not _had_enemies:
		return
	if is_in_group("boss_room") or is_in_group("shop_room") or is_in_group("item_room") or is_in_group("lounge"):
		return
	var table: RoomClearRewards = clear_rewards if clear_rewards != null else DEFAULT_CLEAR_REWARDS
	if table == null:
		return
	table.spawn(self, get_reward_position(), Run.rng)


## Local spot for a first-clear drop. Generated rooms override this so the pickup
## lands on open floor instead of a cut-away wall.
func get_reward_position() -> Vector2:
	return size * 0.5


## Enemies that are still in the tree, not queued for deletion and have not reported `died`.
func _alive_count() -> int:
	var alive: int = 0
	for enemy: Node in get_node("Enemies").get_children():
		if enemy.is_queued_for_deletion() or _dead.has(enemy.get_instance_id()):
			continue
		alive += 1
	return alive


func _on_door_entered(direction: Vector2i) -> void:
	door_entered.emit(direction)
