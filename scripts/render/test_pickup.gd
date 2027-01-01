extends Area3D
## Floor pickup in the test room. Scrap is taken on touch. Health stays until the player can heal.
## Item rewards wait for interact.

const Look := preload("res://scripts/render/test_item_look.gd")
const Glow := preload("res://scripts/render/pickup_glow.gd")
const Outline := preload("res://scripts/render/interact_outline.gd")
const Sfx := preload("res://scripts/render/test_sfx.gd")
## Healing, hearts and robot parts make their own sound on the player.
const SOUNDS: Dictionary = {"scrap": "get-scrap", "key": "get-key", "item": "get-item", "data": "get-data", "netcoin": "get-netcoin"}

var kind: String = "scrap"
var amount: int = 1
var require_interact: bool = false
var item: Dictionary = {}
var taken: bool = false

var player_inside: bool = false
var _look: Node3D

## Set before the pickup enters the scene: a drop spawned by a hit arrives mid physics signal,
## when Godot refuses the change.
func _init() -> void:
	monitorable = false

func setup(drop_kind: String, drop_amount: int, needs_interact: bool = false, choice: Dictionary = {}) -> void:
	kind = drop_kind
	amount = drop_amount
	require_interact = needs_interact
	item = choice

func _ready() -> void:
	# Enemy shots stop at items. Scrap is too small to give cover.
	if kind != "scrap" and kind != "data" and kind != "netcoin":
		add_to_group("floor_item")
	collision_layer = 0
	collision_mask = 1
	monitoring = true
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.55
	shape.shape = sphere
	shape.position = Vector3(0, 0.4, 0)
	add_child(shape)
	var look_kind: String = "scrap"
	var weapon_id: String = ""
	if kind == "health":
		look_kind = "half" if amount < 2 else "heart"
	elif kind == "item":
		var item_kind: String = str(item.get("kind", ""))
		look_kind = "weapon"
		var data: Resource = item.get("data") as Resource
		if item_kind == "cybernetic" or item_kind == "chip":
			if data != null and str(data.get("part_slot")) not in ["", "<null>"]:
				look_kind = "part"
			elif item_kind == "cybernetic":
				look_kind = "cyber"
			else:
				look_kind = "chip"
		if data != null:
			weapon_id = data.resource_path.get_file().get_basename()
	elif kind in ["key", "container", "module", "data", "netcoin"]:
		look_kind = kind
	_look = Look.build("chip" if look_kind == "part" else look_kind, weapon_id)
	_look.position = Vector3(0, 0.45, 0)
	add_child(_look)
	add_child(Glow.new(look_kind, _look, weapon_id))

func _physics_process(delta: float) -> void:
	if (kind == "scrap" or kind == "health" or kind == "data" or kind == "netcoin") and not taken:
		_magnet(delta)
	if taken or not player_inside:
		_ready_rim(false)
		return
	if require_interact:
		_ready_rim(get_parent().get("stand_in_reach") != true)
		if Input.is_action_just_pressed("interact") and get_parent().get("stand_in_reach") != true:
			_try_take(_player())
		return
	_ready_rim(false)
	if kind == "health":
		_try_take(_player())

func _on_body_entered(body: Node) -> void:
	if body.name != "Player":
		return
	player_inside = true
	if not require_interact:
		_try_take(body)

func _on_body_exited(body: Node) -> void:
	if body.name == "Player":
		player_inside = false

func _player() -> Node:
	return get_tree().get_first_node_in_group("player")

func _try_take(body: Node) -> void:
	if taken or body == null or (kind == "item" and get_tree().paused):
		return
	if kind == "health":
		if not body.has_method("can_heal") or not body.can_heal():
			return
		body.heal(amount)
	elif kind == "item":
		if not _grant(body):
			return
	elif kind == "key":
		Run.add_key()
	elif kind == "data":
		Run.add_data(amount)
	elif kind == "netcoin":
		Run.add_netcoin(amount)
	elif kind == "container":
		if not body.has_method("add_heart_container") or not body.add_heart_container():
			return
	elif kind == "module":
		if not body.has_method("add_health_module") or not body.add_health_module():
			return
	else:
		Run.add_scrap(amount)
	taken = true
	var host: Node = get_parent()
	if host != null:
		var heard: String = SOUNDS.get(kind, "" if kind in ["health", "container", "module"] else "get-scrap")
		if kind == "item" and bool(item.get("dropped", false)):
			heard = ""
		if heard != "":
			Sfx.cue(host, heard, -6.0, 1.0, 0.04, 0.05)
		if kind == "data" and host.has_method("on_data_taken"):
			host.call("on_data_taken", amount)
		if kind == "netcoin" and host.has_method("on_netcoin_taken"):
			host.call("on_netcoin_taken", amount)
		if kind == "item" and host.has_method("on_item_taken"):
			host.call("on_item_taken", item)
	queue_free()

func _ready_rim(on: bool) -> void:
	if _look != null:
		Outline.set_on(_look, on)


func _grant(body: Node) -> bool:
	var data: Resource = item.get("data") as Resource
	if str(item.get("kind", "")) == "weapon":
		var weapon: Node = body.get_node_or_null("Weapon")
		if weapon == null or not weapon.has_method("set_weapon") or data == null:
			return false
		weapon.call("set_weapon", data, true)
		return true
	if str(item.get("kind", "")) == "chip":
		if data == null or not body.has_method("equip_chip"):
			return false
		if Run.has_chip(str(data.get("id"))):
			return false
		body.call("equip_chip", data)
		return true
	if str(item.get("kind", "")) == "cybernetic":
		if data == null or not body.has_method("equip_cybernetic"):
			return false
		body.call("equip_cybernetic", data)
		Run.add_cybernetic(data)
		return true
	return false

func _magnet(delta: float) -> void:
	var player: Node3D = _player() as Node3D
	if player == null:
		return
	var offset := Vector3(player.global_position.x - global_position.x, 0.0, player.global_position.z - global_position.z)
	var dist: float = offset.length()
	var grips: float = float(player.get("magnet_reach"))
	if kind == "health" and (grips <= 0.0 or not player.can_heal()):
		return
	if dist > maxf(2.4, grips) or dist < 0.05:
		return
	global_position += offset.normalized() * minf(dist, (9.0 if grips > 0.0 else 4.5) * delta)
	if dist < 0.7:
		player_inside = true
		_try_take(player)
