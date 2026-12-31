extends Area3D
## Peel dropped when the banana reloads. An enemy that steps on it is stunned.

const Kit := preload("res://scripts/render/weapons/arsenal_kit.gd")
var _used := false

func _ready() -> void:
	monitoring = true
	monitorable = false
	collision_layer = 0
	collision_mask = 1
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.45, 0.2, 0.28)
	shape.shape = box
	shape.position.y = 0.08
	add_child(shape)
	var mesh := MeshInstance3D.new()
	var plate := BoxMesh.new()
	plate.size = Vector3(0.38, 0.03, 0.16)
	mesh.mesh = plate
	mesh.position.y = 0.03
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.95, 0.82, 0.18)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material_override = mat
	add_child(mesh)
	body_entered.connect(_touch)
	get_tree().create_timer(8.0).timeout.connect(queue_free)

func _touch(body: Node) -> void:
	if _used or not body.is_in_group("enemy"):
		return
	_used = true
	var st := Kit.status(body)
	if st != null:
		st.stun(1.1, Color(0.95, 0.82, 0.18))
	queue_free()
