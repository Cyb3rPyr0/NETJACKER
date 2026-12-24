extends Node3D
## Test room host. Gameplay stays here. The environment kit builds the room.
## Keys 1 to 4 switch the milestone 2 shapes.

var _door: MeshInstance3D
var _door_body: StaticBody3D
var _door_closed: Vector3 = Vector3.ZERO
var _door_at: Vector3 = Vector3(0, 0, 7.2)
var _door_open: float = 0.0
var _player: Node3D
var _shape: int = 0
var _shape_label: Label

func _ready() -> void:
	var hud: CanvasLayer = $Hud
	hud.bind($Player, $Player/Weapon)
	_player = $Player
	_shape_label = Label.new()
	_shape_label.position = Vector2(24, 48)
	_shape_label.add_theme_font_size_override("font_size", 18)
	hud.add_child(_shape_label)
	_build_shape(0)

func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var key := event as InputEventKey
	var next := -1
	match key.physical_keycode:
		KEY_1:
			next = 0
		KEY_2:
			next = 1
		KEY_3:
			next = 2
		KEY_4:
			next = 3
	if next < 0:
		return
	_build_shape(next)
	get_viewport().set_input_as_handled()

func _build_shape(index: int) -> void:
	_shape = index
	EnvRoom.clear(self)
	_door = null
	_door_body = null
	_door_open = 0.0
	var spec: Dictionary = EnvRoom.shape(index)
	var doors: Array = spec.doors
	var built: Dictionary = EnvRoom.build(self, spec.outline, doors, $Player.global_position, int(spec.seed))
	_door = built.door
	_door_body = built.body
	_door_closed = built.closed
	var door_pos: Vector2 = doors[0].position
	_door_at = Vector3(door_pos.x, 0, door_pos.y - 0.8)
	if _player != null:
		_player.global_position = Vector3(0, _player.global_position.y, 0)
	var spider: Node3D = get_node_or_null("Spider")
	if spider != null:
		spider.global_position = Vector3(3.2, spider.global_position.y, -2.2)
	_shape_label.text = "1 rect   2 large   3 square   4 L"

func _physics_process(delta: float) -> void:
	if _door == null or _player == null:
		return
	var near: bool = _player.global_position.distance_to(_door_at) < 1.25
	var target: float = 1.0 if near else 0.0
	_door_open = move_toward(_door_open, target, delta * 2.4)
	_door.position = _door_closed + Vector3(-2.35 * _door_open, 0, 0)
	if _door_body != null:
		_door_body.position = _door.position
		_door_body.collision_layer = 0 if _door_open > 0.85 else 1
