extends Area3D
## Floor pickup in the test room. Scrap is taken on touch. Health stays until the player can heal.
## Item rewards wait for interact.

const Look := preload("res://scripts/render/test_item_look.gd")
const Sfx := preload("res://scripts/render/test_sfx.gd")

var kind: String = "scrap"
var amount: int = 1
var require_interact: bool = false
var item: Dictionary = {}
var taken: bool = false

var _player_inside: bool = false

func setup(drop_kind: String, drop_amount: int, needs_interact: bool = false, choice: Dictionary = {}) -> void:
	kind = drop_kind
	amount = drop_amount
	require_interact = needs_interact
	item = choice

func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	monitoring = true
	monitorable = false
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
		look_kind = "cyber" if str(item.get("kind", "")) == "cybernetic" else "weapon"
		var data: Resource = item.get("data") as Resource
		if data != null:
			weapon_id = data.resource_path.get_file().get_basename()
	var look: Node3D = Look.build(look_kind, weapon_id)
	look.position = Vector3(0, 0.45, 0)
	add_child(look)

func _physics_process(_delta: float) -> void:
	if taken or not _player_inside:
		return
	if require_interact:
		if Input.is_action_just_pressed("interact"):
			_try_take(_player())
		return
	if kind == "health":
		_try_take(_player())

func _on_body_entered(body: Node) -> void:
	if body.name != "Player":
		return
	_player_inside = true
	if not require_interact:
		_try_take(body)

func _on_body_exited(body: Node) -> void:
	if body.name == "Player":
		_player_inside = false

func _player() -> Node:
	return get_tree().get_first_node_in_group("player")

func _try_take(body: Node) -> void:
	if taken or body == null:
		return
	if kind == "health":
		if not body.has_method("can_heal") or not body.can_heal():
			return
		body.heal(amount)
	elif kind == "item":
		if not _grant(body):
			return
	else:
		Run.add_scrap(amount)
	taken = true
	var host: Node = get_parent()
	if host != null:
		Sfx.play(host, Sfx.PICKUP, "PickupSfx")
		if kind == "item" and host.has_method("on_item_taken"):
			host.call("on_item_taken", item)
	queue_free()

func _grant(body: Node) -> bool:
	var data: Resource = item.get("data") as Resource
	if str(item.get("kind", "")) == "weapon":
		var weapon: Node = body.get_node_or_null("Weapon")
		if weapon == null or not weapon.has_method("set_weapon") or data == null:
			return false
		weapon.call("set_weapon", data, true)
		return true
	if str(item.get("kind", "")) == "cybernetic":
		if data == null or not body.has_method("equip_cybernetic"):
			return false
		body.call("equip_cybernetic", data)
		Run.add_cybernetic(data)
		return true
	return false
