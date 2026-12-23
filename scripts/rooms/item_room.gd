class_name ItemRoom
extends Room
## Enemy-free reward room. Two plinths spawn when the player enters.
## Each plinth offers one weapon or cybernetic. Picking one removes the other.
## Doors stay open.

const DEFAULT_POOL: ItemPool = preload("res://data/items/floor_1_item_pool.tres")
const CHOICE_SCRIPT: Script = preload("res://scripts/rooms/item_choice.gd")

@export var pool: ItemPool = DEFAULT_POOL

var _choices: Array[ItemChoice] = []
var _prompt: Label
var _message_left: float = 0.0
var _picked: bool = false
var _spawned: bool = false


func _ready() -> void:
	super._ready()
	add_to_group("item_room")
	if pool == null:
		pool = DEFAULT_POOL
	_prompt = Label.new()
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.position = Vector2(276, 118)
	_prompt.size = Vector2(600, 28)
	_prompt.add_theme_color_override("font_color", Color(0.85, 1.0, 0.95, 1.0))
	_prompt.add_theme_color_override("font_outline_color", Color.BLACK)
	_prompt.add_theme_constant_override("outline_size", 5)
	_prompt.add_theme_font_size_override("font_size", 18)
	_prompt.text = ""
	_prompt.visible = false
	add_child(_prompt)


## Spawns the two plinths the first time the player walks in.
func activate() -> void:
	super.activate()
	if _spawned:
		return
	_spawned = true
	_spawn_choices()
	_prompt.text = ""
	_prompt.visible = false


func _physics_process(delta: float) -> void:
	if _message_left > 0.0:
		_message_left -= delta
		if _message_left <= 0.0:
			_prompt.text = ""
			_prompt.visible = false
	var player: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	for choice: ItemChoice in _choices:
		if choice != null and is_instance_valid(choice):
			choice.set_name_visible(choice.is_player_close(player))
	var choice: ItemChoice = _closest_choice(player)
	if choice != null and not choice.taken and _message_left <= 0.0:
		_prompt.text = "E / A  TAKE %s" % str(choice.item.get("display_name", "ITEM")).to_upper()
		_prompt.visible = true
	elif _message_left <= 0.0:
		_prompt.text = ""
		_prompt.visible = false
	if choice != null and Input.is_action_just_pressed("interact"):
		_message_left = 1.4
		_prompt.text = _take(choice, player)
		_prompt.visible = _prompt.text != ""


func _spawn_choices() -> void:
	var slots: Array[Vector2] = [Vector2(456, 310), Vector2(696, 310)]
	if has_method("get_choice_slots"):
		var generated: Variant = call("get_choice_slots")
		if generated is Array and generated.size() >= 2:
			slots.clear()
			for slot: Variant in generated:
				slots.append(slot)
	var rng: RandomNumberGenerator = Run.rng
	var rolled: Array[Dictionary] = pool.pick_choices(2, rng)
	for i: int in rolled.size():
		var choice: ItemChoice = CHOICE_SCRIPT.new() as ItemChoice
		choice.name = "Choice%d" % (i + 1)
		choice.position = slots[i]
		add_child(choice)
		choice.setup(rolled[i])
		if has_meta("painted_room"):
			choice.scale = Vector2(1.4, 1.4)
		choice.chosen.connect(_on_choice_made)
		choice.play_spawn(0.08 * float(i))
		_choices.append(choice)


func _take(choice: ItemChoice, player: Node) -> String:
	if _picked or choice == null:
		return ""
	var message: String = choice.try_take(player)
	return message


func _on_choice_made(taken: ItemChoice) -> void:
	_picked = true
	for choice: ItemChoice in _choices:
		if choice != taken and is_instance_valid(choice):
			choice.discard()
	_choices = [taken]


func _closest_choice(player: Node2D) -> ItemChoice:
	if player == null:
		return null
	var best: ItemChoice = null
	var best_dist: float = INF
	for choice: ItemChoice in _choices:
		if choice == null or not is_instance_valid(choice) or not choice.is_player_close(player):
			continue
		var dist: float = choice.global_position.distance_to(player.global_position)
		if dist < best_dist:
			best = choice
			best_dist = dist
	return best
