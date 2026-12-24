extends Node3D
## Test room host. Gameplay stays here. The environment kit builds the room.

var _door: MeshInstance3D
var _door_body: StaticBody3D
var _door_closed: Vector3 = Vector3.ZERO
var _door_open: float = 0.0
var _player: Node3D

func _ready() -> void:
	var hud: CanvasLayer = $Hud
	hud.bind($Player, $Player/Weapon)
	_player = $Player
	var outline: PackedVector2Array = EnvRoom.rectangle(24.0, 16.0)
	var doors: Array = [{"position": Vector2(0, 8), "width": 2.3}]
	var built: Dictionary = EnvRoom.build(self, outline, doors, $Player.global_position, 11)
	_door = built.door
	_door_body = built.body
	_door_closed = built.closed

func _physics_process(delta: float) -> void:
	if _door == null or _player == null:
		return
	var near: bool = _player.global_position.distance_to(Vector3(0, 0, 7.2)) < 1.25
	var target: float = 1.0 if near else 0.0
	_door_open = move_toward(_door_open, target, delta * 2.4)
	_door.position = _door_closed + Vector3(-2.35 * _door_open, 0, 0)
	if _door_body != null:
		_door_body.position = _door.position
		_door_body.collision_layer = 0 if _door_open > 0.85 else 1
