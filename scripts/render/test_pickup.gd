extends Area3D
## Floor pickup in the test room. Scrap is taken on touch. Health stays until the player can heal.
## Item rewards wait for interact.

const HEART: Texture2D = preload("res://assets/sprites/heart.png")
const SCRAP_TEX: Texture2D = preload("res://assets/sprites/scrapyard/scrap_pile.png")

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
	var sprite := Sprite3D.new()
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.shaded = false
	sprite.pixel_size = 0.02
	sprite.position = Vector3(0, 0.45, 0)
	if kind == "health":
		sprite.texture = HEART
		sprite.modulate = Color(1, 0.35, 0.45) if amount < 2 else Color(1, 0.2, 0.35)
		sprite.pixel_size = 0.035 if amount < 2 else 0.045
	elif kind == "item":
		sprite.texture = preload("res://assets/sprites/pistol.png")
		sprite.modulate = Color(0.45, 0.95, 1.0) if str(item.get("kind", "")) == "cybernetic" else Color(1.0, 0.75, 0.35)
	else:
		sprite.texture = SCRAP_TEX
		sprite.pixel_size = 0.012
	add_child(sprite)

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
	queue_free()

func _grant(body: Node) -> bool:
	var data: Resource = item.get("data") as Resource
	if str(item.get("kind", "")) == "weapon":
		var weapon: Node = body.get_node_or_null("Weapon")
		if weapon == null or not weapon.has_method("set_weapon") or data == null:
			return false
		weapon.call("set_weapon", data)
		return true
	if str(item.get("kind", "")) == "cybernetic":
		if data == null or not body.has_method("equip_cybernetic"):
			return false
		body.call("equip_cybernetic", data)
		Run.add_cybernetic(data)
		return true
	return false
