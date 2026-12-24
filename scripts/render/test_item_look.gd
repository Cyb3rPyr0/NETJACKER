extends RefCounted
## Flat metal item shapes. Same panel look as the room props.

static func build(kind: String, weapon_id: String = "") -> Node3D:
	var root := Node3D.new()
	root.name = "Item"
	match kind:
		"heart":
			_heart(root, 1.0)
		"half":
			_heart(root, 0.62)
		"cyber":
			_chip(root)
		"weapon":
			_gun(root, weapon_id)
		_:
			_scrap(root)
	return root

static func _mat(color: Color, glow: float = 0.0) -> StandardMaterial3D:
	if glow > 0.0:
		return EnvMaterials.glow(color, glow)
	return EnvMaterials.paint(color)

static func _box(root: Node3D, at: Vector3, size: Vector3, color: Color, glow: float = 0.0) -> void:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.material_override = _mat(color, glow)
	mesh.position = at
	root.add_child(mesh)

static func _sphere(root: Node3D, at: Vector3, radius: float, color: Color) -> void:
	var mesh := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = radius
	ball.height = radius * 2.0
	mesh.mesh = ball
	mesh.material_override = _mat(color, 0.8)
	mesh.position = at
	root.add_child(mesh)

static func _heart(root: Node3D, scale: float) -> void:
	var pink := Color(0.95, 0.22, 0.42)
	_sphere(root, Vector3(-0.08, 0.06, 0) * scale, 0.11 * scale, pink)
	_sphere(root, Vector3(0.08, 0.06, 0) * scale, 0.11 * scale, pink)
	_box(root, Vector3(0, -0.04, 0) * scale, Vector3(0.2, 0.16, 0.12) * scale, pink, 0.6)

static func _scrap(root: Node3D) -> void:
	var gold := Color(0.95, 0.72, 0.18)
	_box(root, Vector3(0, 0.04, 0), Vector3(0.22, 0.08, 0.16), gold, 0.5)
	_box(root, Vector3(0.08, 0.1, 0.02), Vector3(0.12, 0.06, 0.1), Color(1.0, 0.86, 0.4), 0.4)

static func _chip(root: Node3D) -> void:
	_box(root, Vector3(0, 0.04, 0), Vector3(0.28, 0.05, 0.2), Color(0.16, 0.2, 0.24))
	_box(root, Vector3(0, 0.08, 0), Vector3(0.16, 0.03, 0.1), Color(0.2, 0.9, 0.95), 1.6)
	_box(root, Vector3(-0.16, 0.04, 0), Vector3(0.05, 0.02, 0.04), Color(0.7, 0.75, 0.8))
	_box(root, Vector3(0.16, 0.04, 0), Vector3(0.05, 0.02, 0.04), Color(0.7, 0.75, 0.8))

static func _gun(root: Node3D, weapon_id: String) -> void:
	var metal := Color(0.78, 0.8, 0.84)
	var dark := Color(0.28, 0.3, 0.34)
	var barrel: float = 0.28
	if weapon_id == "repeater":
		barrel = 0.36
	elif weapon_id == "rivet":
		barrel = 0.44
	_box(root, Vector3(0, 0.1, 0), Vector3(0.42, 0.1, 0.1), dark)
	_box(root, Vector3(0.02, 0.12, 0), Vector3(0.34, 0.06, 0.07), metal)
	_box(root, Vector3(0.22 + barrel * 0.25, 0.1, 0), Vector3(barrel, 0.045, 0.045), metal)
	_box(root, Vector3(-0.08, -0.02, 0), Vector3(0.1, 0.18, 0.07), dark)
	_box(root, Vector3(0.18, 0.17, 0), Vector3(0.04, 0.04, 0.04), Color(0.15, 0.95, 1.0), 2.2)
