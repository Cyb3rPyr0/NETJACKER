extends Node3D
## First visual test room. Floor, walls, light, shadows, and player systems.

const WALL_TEX: Texture2D = preload("res://assets/textures/wall_panel.png")
const WALL_N: Texture2D = preload("res://assets/textures/wall_panel_n.png")
const GLOW := Color(1.0, 0.55, 0.16)

func _ready() -> void:
	var hud: CanvasLayer = $Hud
	hud.bind($Player, $Player/Weapon)
	_dress_walls()

func _dress_walls() -> void:
	var trim := _metal(Color(0.42, 0.44, 0.48), false)
	var plate := _metal(Color(0.94, 0.94, 0.96), true)
	_add_run("WallNorth", Vector3(0, 0, -8), true, 24.4, trim, plate)
	_add_run("WallSouth", Vector3(0, 0, 8), true, 24.4, trim, plate)
	_add_run("WallWest", Vector3(-12, 0, 0), false, 16.0, trim, plate)
	_add_run("WallEast", Vector3(12, 0, 0), false, 16.0, trim, plate)
	for corner in [Vector3(-12, 0, -8), Vector3(12, 0, -8), Vector3(-12, 0, 8), Vector3(12, 0, 8)]:
		_box(corner + Vector3(0, 1.6, 0), Vector3(0.55, 3.2, 0.55), trim)

func _add_run(wall_name: String, center: Vector3, along_x: bool, length: float, trim: Material, plate: Material) -> void:
	var inward := Vector3(0, 0, 1) if center.z < 0.0 else Vector3(0, 0, -1)
	if not along_x:
		inward = Vector3(1, 0, 0) if center.x < 0.0 else Vector3(-1, 0, 0)
	var base_size := Vector3(length, 0.28, 0.62) if along_x else Vector3(0.62, 0.28, length)
	var cap_size := Vector3(length, 0.16, 0.58) if along_x else Vector3(0.58, 0.16, length)
	_box(center + inward * 0.12 + Vector3(0, 0.14, 0), base_size, trim)
	_box(center + inward * 0.1 + Vector3(0, 3.12, 0), cap_size, trim)
	var count: int = int(length / 4.0)
	for i in range(count + 1):
		var t: float = -length * 0.5 + float(i) * (length / float(count))
		var pos := center + inward * 0.16
		if along_x:
			pos.x += t
		else:
			pos.z += t
		pos.y = 1.6
		var rib := Vector3(0.16, 2.7, 0.12) if along_x else Vector3(0.12, 2.7, 0.16)
		_box(pos, rib, plate)
		if i % 2 == 1:
			_glow_strip(pos, inward, along_x)

func _box(pos: Vector3, size: Vector3, material: Material) -> void:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.material_override = material
	mesh.position = pos
	add_child(mesh)

func _glow_strip(pos: Vector3, inward: Vector3, along_x: bool) -> void:
	var strip := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.08, 0.7, 0.04) if along_x else Vector3(0.04, 0.7, 0.08)
	strip.mesh = box
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = GLOW
	mat.emission_enabled = true
	mat.emission = GLOW
	mat.emission_energy_multiplier = 1.8
	strip.material_override = mat
	strip.position = pos + inward * 0.1 + Vector3(0, 0.15, 0)
	add_child(strip)

func _metal(color: Color, textured: bool) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.metallic = 0.18
	mat.metallic_specular = 0.22
	mat.roughness = 0.7
	if textured:
		mat.albedo_texture = WALL_TEX
		mat.normal_enabled = true
		mat.normal_texture = WALL_N
		mat.uv1_scale = Vector3(1, 2, 1)
	return mat
