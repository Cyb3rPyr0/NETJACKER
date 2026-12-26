class_name EnvProps
extends RefCounted
## Seeded props. Same seed rebuilds the same clutter.

static func build(parent: Node3D, outline: PackedVector2Array, doors: Array, spawn: Vector3, seed_value: int) -> void:
	var root := Node3D.new()
	root.name = "EnvProps"
	parent.add_child(root)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var spots: Array[Vector3] = []
	var min_p := outline[0]
	var max_p := outline[0]
	for p in outline:
		min_p = Vector2(minf(min_p.x, p.x), minf(min_p.y, p.y))
		max_p = Vector2(maxf(max_p.x, p.x), maxf(max_p.y, p.y))
	var x := min_p.x + 1.6
	while x < max_p.x - 1.4:
		var z := min_p.y + 1.6
		while z < max_p.y - 1.4:
			var at := Vector3(x, 0, z)
			if _allowed(at, outline, doors, spawn):
				spots.append(at)
			z += 2.4
		x += 2.4
	for i in range(spots.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var swap: Vector3 = spots[i]
		spots[i] = spots[j]
		spots[j] = swap
	var kinds := ["cabinet", "barrel", "crate", "pipe", "vent", "generator", "scrap", "cables"]
	var count := rng.randi_range(4, 7)
	var placed := 0
	for at in spots:
		if placed >= count:
			break
		var kind: String = kinds[rng.randi_range(0, kinds.size() - 1)]
		_place(root, kind, at, rng)
		_sprite(root, kind, at)
		placed += 1

static func _sprite(root: Node3D, kind: String, at: Vector3) -> void:
	var Prop := preload("res://scripts/render/test_prop_sprite.gd")
	var height: float = 0.85
	var pixel: float = 0.010
	match kind:
		"cabinet":
			height = 1.35
			pixel = 0.0123
		"barrel":
			height = 0.9
			pixel = 0.0114
		"crate":
			height = 0.7
			pixel = 0.0097
		"pipe":
			height = 0.35
			pixel = 0.0064
		"vent":
			height = 1.7
			pixel = 0.0082
		"generator":
			height = 0.75
			pixel = 0.0105
		"scrap":
			height = 0.35
			pixel = 0.0066
		"cables":
			height = 0.2
			pixel = 0.0054
	var sprite: Sprite3D = Prop.make(kind, pixel, height)
	sprite.position += at
	root.add_child(sprite)
	_hide_meshes(root)

static func _allowed(at: Vector3, outline: PackedVector2Array, doors: Array, spawn: Vector3) -> bool:
	if Vector2(at.x, at.z).distance_to(Vector2(spawn.x, spawn.z)) < 3.2:
		return false
	if absf(at.x) < 2.4 and absf(at.z) < 2.4:
		return false
	for door in doors:
		var pos: Vector2 = door.position
		if Vector2(at.x, at.z).distance_to(pos) < 3.0:
			return false
	return Geometry2D.is_point_in_polygon(Vector2(at.x, at.z), outline)

static func _place(root: Node3D, kind: String, at: Vector3, rng: RandomNumberGenerator) -> void:
	match kind:
		"cabinet":
			_cabinet(root, at, rng.randf_range(-0.2, 0.2))
		"barrel":
			_barrel(root, at)
		"crate":
			_crate(root, at, rng.randf_range(0.0, 0.6))
		"pipe":
			_pipe(root, at)
		"vent":
			_vent(root, at)
		"generator":
			_generator(root, at)
		"scrap":
			_scrap(root, at, rng)
		"cables":
			_cables(root, at)

static func _cabinet(root: Node3D, at: Vector3, yaw: float) -> void:
	_solid(root, at + Vector3(0, 0.85, 0), Vector3(0.9, 1.7, 0.55), yaw, EnvMaterials.paint(Color(0.22, 0.28, 0.34)))
	_box(root, at + Vector3(0, 1.15, 0.29), Vector3(0.22, 0.08, 0.04), yaw, EnvMaterials.glow(Color(0.2, 0.85, 0.9), 1.6))

static func _barrel(root: Node3D, at: Vector3) -> void:
	var body := StaticBody3D.new()
	body.position = at + Vector3(0, 0.45, 0)
	var mesh := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.32
	cyl.bottom_radius = 0.32
	cyl.height = 0.9
	mesh.mesh = cyl
	mesh.material_override = EnvMaterials.rust()
	body.add_child(mesh)
	var shape := CollisionShape3D.new()
	var cyl_shape := CylinderShape3D.new()
	cyl_shape.radius = 0.32
	cyl_shape.height = 0.9
	shape.shape = cyl_shape
	body.add_child(shape)
	root.add_child(body)

static func _crate(root: Node3D, at: Vector3, yaw: float) -> void:
	_solid(root, at + Vector3(0, 0.4, 0), Vector3(0.8, 0.8, 0.8), yaw, EnvMaterials.paint(Color(0.34, 0.3, 0.24)))

static func _pipe(root: Node3D, at: Vector3) -> void:
	var mesh := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.12
	cyl.bottom_radius = 0.12
	cyl.height = 2.4
	mesh.mesh = cyl
	mesh.material_override = EnvMaterials.trim()
	mesh.position = at + Vector3(0, 0.12, 0)
	mesh.rotation.z = PI * 0.5
	root.add_child(mesh)

static func _generator(root: Node3D, at: Vector3) -> void:
	_solid(root, at + Vector3(0, 0.7, 0), Vector3(1.4, 1.4, 0.9), 0.0, EnvMaterials.paint(Color(0.25, 0.27, 0.3)))
	_box(root, at + Vector3(0.4, 1.15, 0.46), Vector3(0.12, 0.12, 0.04), 0.0, EnvMaterials.glow(Color(1.0, 0.45, 0.12), 1.8))

static func _scrap(root: Node3D, at: Vector3, rng: RandomNumberGenerator) -> void:
	for i in range(3):
		var bit := at + Vector3(rng.randf_range(-0.4, 0.4), 0.12 + float(i) * 0.08, rng.randf_range(-0.3, 0.3))
		_box(root, bit, Vector3(rng.randf_range(0.4, 0.9), 0.12, rng.randf_range(0.2, 0.5)), rng.randf_range(0, 1.2), EnvMaterials.rust())

static func _cables(root: Node3D, at: Vector3) -> void:
	_box(root, at + Vector3(0, 0.06, 0), Vector3(1.6, 0.08, 0.18), 0.4, EnvMaterials.paint(Color(0.08, 0.08, 0.09)))

static func _vent(root: Node3D, at: Vector3) -> void:
	_box(root, at + Vector3(0, 1.7, 0), Vector3(1.1, 0.7, 0.18), 0.0, EnvMaterials.trim())

static func _solid(root: Node3D, pos: Vector3, size: Vector3, yaw: float, mat: Material) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	body.rotation.y = yaw
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.material_override = mat
	body.add_child(mesh)
	var shape := CollisionShape3D.new()
	var col := BoxShape3D.new()
	col.size = size
	shape.shape = col
	body.add_child(shape)
	root.add_child(body)

static func _hide_meshes(root: Node3D) -> void:
	for child in root.get_children():
		if child is MeshInstance3D:
			(child as MeshInstance3D).visible = false
		elif child is StaticBody3D:
			for part in child.get_children():
				if part is MeshInstance3D:
					(part as MeshInstance3D).visible = false

static func _box(root: Node3D, pos: Vector3, size: Vector3, yaw: float, mat: Material) -> void:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.material_override = mat
	mesh.position = pos
	mesh.rotation.y = yaw
	root.add_child(mesh)
