extends Node
## Stages one hit-feel clip. Pass -- clip=<name> after --.

const ROOM: PackedScene = preload("res://scenes/render/test_room.tscn")
const DRONE: PackedScene = preload("res://scenes/render/test_drone.tscn")
const HitFeel := preload("res://scripts/render/hit_feel.gd")
const ShotFx := preload("res://scripts/render/test_shot_fx.gd")
const Slash := preload("res://scripts/render/test_slash.gd")
const DeathFx := preload("res://scripts/render/test_death_fx.gd")
const KATANA: Resource = preload("res://data/weapons/katana.tres")

var _room: Node3D
var _clip := "flash"
var _t := 0.0
var _foe: Node3D
var _phase := 0
var _staged := false
var _walk_from := 0.0
var _done := false

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("clip="):
			_clip = arg.substr(5)
	_room = ROOM.instantiate() as Node3D
	add_child(_room)
	await get_tree().process_frame
	_room.call("_on_menu_level", "forge")
	var waited := 0.0
	while waited < 25.0:
		var menu := _room.get_node_or_null("MainMenu")
		var loader := _room.get_node_or_null("Loader")
		var loading := loader != null and bool(loader.get("busy"))
		if bool(_room.get_node("Player").visible) and (menu == null or not bool(menu.visible)) and not loading:
			break
		await get_tree().process_frame
		waited += get_process_delta_time()
	await get_tree().create_timer(0.4).timeout
	_stage()
	_staged = true
	print("HIT_FEEL_STAGED clip=", _clip)

func _stage() -> void:
	var player: Node3D = _room.get_node("Player")
	player.set("safe", false)
	_room.set("_on_main_menu", false)
	_clear_foes(player)
	_t = 0.0
	_phase = 0
	_walk_from = player.global_position.x
	if _clip == "boss":
		_foe = DRONE.instantiate() as Node3D
		_room.add_child(_foe)
		_foe.global_position = player.global_position + Vector3(3.0, 0, 0)
		_foe.add_to_group("boss")
		_foe.set("health", 8.0)
		_foe.died.connect(func() -> void: DeathFx.blow(_room, _foe))
	elif _clip == "debris" or _clip == "check":
		_foe = DRONE.instantiate() as Node3D
		_room.add_child(_foe)
		_foe.global_position = player.global_position + Vector3(2.4, 0, 0)
		_foe.set_physics_process(false)
		_foe.died.connect(func() -> void: DeathFx.blow(_room, _foe))
	else:
		_foe = DRONE.instantiate() as Node3D
		_room.add_child(_foe)
		_foe.global_position = player.global_position + Vector3(2.6, 0, 0)
		_foe.set_physics_process(false)
		_foe.set("health", 40.0)
	if _clip == "stop" and _foe is CollisionObject3D:
		# The walk has to keep going, or a blocked step hides the hit-stop.
		(_foe as CollisionObject3D).collision_layer = 0
		(_foe as CollisionObject3D).collision_mask = 0
	if _clip == "melee":
		player.get_node("Weapon").call("set_weapon", KATANA)
	var settings := get_node_or_null("/root/GameSettings")
	if settings != null:
		var zoom := 130
		if _clip == "debris" or _clip == "check":
			zoom = 160
		elif _clip == "sparks":
			zoom = 180
		elif _clip == "boss":
			zoom = 110
		settings.get("graphics").values.zoom = zoom
		settings.get("graphics").values.debris = true
		settings.call("graphics_changed")
	# Demo clips must not depend on the saved screen-shake option.
	if settings != null:
		settings.get("graphics").values.shake = _clip != "shake-off"
		settings.call("apply_graphics")

func _process(delta: float) -> void:
	if not _staged or _room == null or _done:
		return
	_t += delta
	var player: Node3D = _room.get_node_or_null("Player") as Node3D
	if player == null:
		return
	if is_instance_valid(_foe):
		_clear_foes(_foe)
	elif _clip != "debris" and _clip != "boss" and _clip != "check":
		return
	match _clip:
		"flash", "sparks":
			if _phase == 0 and _t > 0.35:
				_phase = 1
				print("HIT_FEEL_ACTION ", _clip, " t=", _t)
				_hit_foe(player, 1.0, false)
			if _phase == 1 and _t > 0.7:
				_phase = 2
				_hit_foe(player, 1.0, false)
		"stop":
			Input.action_press("move_right")
			if _phase == 0 and _t > 0.45:
				_phase = 1
				print("HIT_FEEL_ACTION stop t=", _t, " x=", player.global_position.x)
				_hit_foe(player, 1.0, false)
			if _phase == 1 and _t > 0.95:
				_phase = 2
				print("HIT_FEEL_ACTION stop-heavy t=", _t, " x=", player.global_position.x)
				_hit_foe(player, 2.5, false)
		"shake", "shake-off":
			if _phase == 0 and _t > 0.3:
				_phase = 1
				_hit_foe(player, 2.5, false)
		"melee":
			if _phase == 0 and _t > 0.3:
				_phase = 1
				player.set("aim_direction", Vector2.RIGHT)
				_foe.global_position = player.global_position + Vector3(1.4, 0, 0)
				_hit_foe(player, 2.5, true)
		"boss":
			if _phase == 0 and _t > 0.45:
				_phase = 1
				if is_instance_valid(_foe) and _foe.has_method("take_damage"):
					_foe.call("take_damage", 9999.0, Vector2.RIGHT, 0.0)
		"hurt":
			if _phase == 0 and _t > 0.3:
				_phase = 1
				player.call("take_damage", 1, Vector2.LEFT, 0.0, _foe)
		"debris", "check":
			if _phase == 0 and _t > 0.25:
				_phase = 1
				print("HIT_FEEL_ACTION ", _clip, " t=", _t)
				if is_instance_valid(_foe):
					_foe.global_position = player.global_position + Vector3(2.4, 0, 0)
					_foe.call("take_damage", 9999.0, Vector2.RIGHT, 80.0)
			if _phase == 1 and _t > 3.6:
				_phase = 2
				_walk_from = player.global_position.x
				player.set_physics_process(false)
				if _clip == "check":
					_report_debris()
			if _phase == 2:
				# Walk through the settled parts so the clip shows they do not block movement.
				if player.global_position.x < _walk_from + 4.0:
					player.global_position.x += 3.4 * delta
					player.global_position.y = 0.0
				elif _clip == "check" and _phase == 2:
					_phase = 3
					print("PLAYER_X ", _walk_from, " -> ", player.global_position.x)
					print("CHECK_DONE")
					get_tree().quit()
		_:
			pass
	_finish_when_shown()

## Movie recording counts every frame, including a slow room load. Quit once the clip has played.
func _finish_when_shown() -> void:
	if _clip == "check":
		return
	var end := 1.5
	match _clip:
		"stop":
			end = 2.6
		"boss":
			end = 2.4
		"debris":
			end = 6.4
		"flash":
			end = 1.4
		"sparks":
			end = 1.7
	if _t < end:
		return
	_done = true
	if _clip == "stop":
		Input.action_release("move_right")
		var player: Node3D = _room.get_node_or_null("Player") as Node3D
		if player != null:
			print("HIT_FEEL_WALK ", _walk_from, " -> ", player.global_position.x)
	print("HIT_FEEL_DONE clip=", _clip, " t=", _t)
	get_tree().quit()

func _clear_foes(keep: Node) -> void:
	for node in get_tree().get_nodes_in_group("enemy"):
		if node != keep and is_instance_valid(node):
			# Hide them. Freeing them clears the room and covers the clip.
			node.set("visible", false)
			node.set_process(false)
			node.set_physics_process(false)
			if node is CollisionObject3D:
				(node as CollisionObject3D).collision_layer = 0

func _hit_foe(player: Node3D, damage: float, melee: bool) -> void:
	var dir := Vector3.RIGHT
	if _clip == "sparks" or _clip == "stop":
		ShotFx.strike(_room, _foe.global_position + Vector3(0, 0.8, 0), dir, _foe, ShotFx.PLAYER, 1.2)
	if is_instance_valid(_foe) and _foe.has_method("take_damage"):
		_foe.call("take_damage", damage, Vector2(dir.x, dir.z), 40.0)
	HitFeel.struck(_room, _foe, player, dir, damage, melee)
	if melee:
		Slash.spawn(player, Vector2.RIGHT, 1.0, 2.2)

func _report_debris() -> void:
	var holder: Node3D = _room.call("debris_holder") as Node3D
	var count := 0
	var worst_sink := 0.0
	var worst_float := 0.0
	var has_collider := false
	var worst_land := 0.0
	print("FLOOR_Y 0.0")
	for child in holder.get_children():
		# The scorch mark is a floor decal, not a settled part.
		if child is MeshInstance3D:
			continue
		if child is CollisionObject3D:
			has_collider = true
		for nested in child.find_children("*", "CollisionObject3D", true, false):
			has_collider = true
		var node := child as Node3D
		var low := _lowest(node)
		var land := DeathFx.landing_height(_room, node.global_position)
		var gap := low - land
		print("PIECE low=", low, " land=", land, " gap=", gap, " pos=", node.global_position)
		worst_sink = maxf(worst_sink, maxf(-gap, 0.0))
		worst_float = maxf(worst_float, gap)
		worst_land = maxf(worst_land, land)
		count += 1
	print("DEBRIS_COUNT ", count)
	print("WORST_SINK ", worst_sink)
	print("WORST_FLOAT ", worst_float)
	print("WORST_LAND ", worst_land)
	print("HAS_COLLIDER ", has_collider)
	print("CHECK_OK ", count > 0 and worst_sink <= 0.01 and worst_float <= 0.02 and worst_land <= 1.2 and not has_collider)

func _lowest(node: Node3D) -> float:
	var low := INF
	var meshes: Array = node.find_children("*", "GeometryInstance3D", true, false)
	if node is GeometryInstance3D:
		meshes.append(node)
	for item in meshes:
		var drawn := item as GeometryInstance3D
		if drawn == null or drawn.mesh == null:
			continue
		var xf := drawn.global_transform
		var counted := false
		for surface in drawn.mesh.get_surface_count():
			var arrays: Array = drawn.mesh.surface_get_arrays(surface)
			if arrays.is_empty() or arrays[Mesh.ARRAY_VERTEX] == null:
				continue
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			for point in points:
				low = minf(low, (xf * point).y)
				counted = true
		if not counted:
			var box: AABB = xf * drawn.mesh.get_aabb()
			low = minf(low, box.position.y)
	if low == INF:
		return node.global_position.y
	return low
