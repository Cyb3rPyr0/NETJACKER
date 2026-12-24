extends Node3D
## Metal plinth for a shop offer or an item-room choice.

const Look := preload("res://scripts/render/test_item_look.gd")

var label_text: String = ""
var sold: bool = false

var _item: Node3D
var _bob: float = 0.0

func setup(kind: String, text: String, weapon_id: String = "") -> void:
	label_text = text
	_box(Vector3(0, 0.08, 0), Vector3(0.72, 0.16, 0.72), EnvMaterials.paint(Color(0.16, 0.18, 0.2)))
	_box(Vector3(0, 0.42, 0), Vector3(0.42, 0.52, 0.42), EnvMaterials.trim())
	_box(Vector3(0, 0.72, 0), Vector3(0.62, 0.08, 0.62), EnvMaterials.paint(Color(0.22, 0.24, 0.28)))
	_box(Vector3(0, 0.5, 0.22), Vector3(0.18, 0.04, 0.03), EnvMaterials.glow(Color(0.15, 0.9, 0.95), 1.5))
	_item = Look.build(kind, weapon_id)
	_item.position = Vector3(0, 1.05, 0)
	_item.scale = Vector3(2.2, 2.2, 2.2)
	add_child(_item)
	_bob = randf() * TAU

func _process(delta: float) -> void:
	if _item == null:
		return
	_bob += delta * 2.4
	_item.position.y = 1.05 + sin(_bob) * 0.05
	_item.rotate_y(delta * 0.8)

func _box(at: Vector3, size: Vector3, mat: Material) -> void:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.material_override = mat
	mesh.position = at
	add_child(mesh)

func mark_sold() -> void:
	sold = true
	visible = false
