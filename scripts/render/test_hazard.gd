extends Area3D
## Floor plate. Standing on it costs a full heart, then it sleeps briefly.

const DAMAGE: int = 2
const SLEEP: float = 1.1

var _sleep: float = 0.0
var _player_inside: bool = false

func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	monitoring = true
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.3, 0.3, 1.3)
	shape.shape = box
	shape.position = Vector3(0, 0.15, 0)
	add_child(shape)
	var mesh := MeshInstance3D.new()
	var plate := BoxMesh.new()
	plate.size = Vector3(1.2, 0.04, 1.2)
	mesh.mesh = plate
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.15, 0.7, 0.85)
	mat.emission_enabled = true
	mat.emission = Color(0.1, 0.8, 1.0)
	mat.emission_energy_multiplier = 1.4
	mesh.material_override = mat
	mesh.position = Vector3(0, 0.03, 0)
	add_child(mesh)

func _physics_process(delta: float) -> void:
	_sleep = maxf(_sleep - delta, 0.0)
	if _player_inside and _sleep <= 0.0:
		_shock()

func _on_body_entered(body: Node) -> void:
	if body.name == "Player":
		_player_inside = true
		_shock()

func _on_body_exited(body: Node) -> void:
	if body.name == "Player":
		_player_inside = false

func _shock() -> void:
	if _sleep > 0.0:
		return
	var player: Node = get_tree().get_first_node_in_group("player")
	if player == null or not player.has_method("take_damage"):
		return
	player.call("take_damage", DAMAGE, Vector2.ZERO)
	_sleep = SLEEP
