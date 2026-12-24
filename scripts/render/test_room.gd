extends Node3D
## First visual test room. Floor, walls, light, shadows, and player systems.

const WALL_TEX: Texture2D = preload("res://assets/textures/wall_panel.png")
const WALL_N: Texture2D = preload("res://assets/textures/wall_panel_n.png")
const GLOW := Color(1.0, 0.55, 0.16)

var _door: MeshInstance3D
var _door_body: StaticBody3D
var _door_open: float = 0.0
var _player: Node3D

func _ready() -> void:
	var hud: CanvasLayer = $Hud
	hud.bind($Player, $Player/Weapon)
	_player = $Player
	_dress_walls()
	_cut_south_door()

func _physics_process(delta: float) -> void:
	if _door == null or _player == null:
		return
	var near: bool = _player.global_position.distance_to(Vector3(0, 0, 7.2)) < 1.25
	var target: float = 1.0 if near else 0.0
	_door_open = move_toward(_door_open, target, delta * 2.4)
	_door.position.x = -2.35 * _door_open
	if _door_body != null:
		_door_body.position.x = _door.position.x
		_door_body.collision_layer = 0 if _door_open > 0.85 else 1

func _dress_walls() -> void:
	var trim := _metal(Color(0.42, 0.44, 0.48), false)
	var plate := _metal(Color(0.94, 0.94, 0.96), true)
	_add_run("WallNorth", Vector3(0, 0, -8), true, 24.4, trim, plate)
	_add_run("WallSouth", Vector3(0, 0, 8), true, 24.4, trim, plate, 1.35)
	_add_run("WallWest", Vector3(-12, 0, 0), false, 16.0, trim, plate)
	_add_run("WallEast", Vector3(12, 0, 0), false, 16.0, trim, plate)
	for corner in [Vector3(-12, 0, -8), Vector3(12, 0, -8), Vector3(-12, 0, 8), Vector3(12, 0, 8)]:
		_box(corner + Vector3(0, 1.6, 0), Vector3(0.55, 3.2, 0.55), trim)

func _add_run(wall_name: String, center: Vector3, along_x: bool, length: float, trim: Material, plate: Material, gap: float = 0.0) -> void:
	var inward := Vector3(0, 0, 1) if center.z < 0.0 else Vector3(0, 0, -1)
	if not along_x:
		inward = Vector3(1, 0, 0) if center.x < 0.0 else Vector3(-1, 0, 0)
	if gap <= 0.0:
		var base_size := Vector3(length, 0.28, 0.62) if along_x else Vector3(0.62, 0.28, length)
		_box(center + inward * 0.12 + Vector3(0, 0.14, 0), base_size, trim)
	else:
		var side: float = (length - gap * 2.0) * 0.5
		var offset: float = gap + side * 0.5
		_box(center + inward * 0.12 + Vector3(-offset, 0.14, 0), Vector3(side, 0.28, 0.62), trim)
		_box(center + inward * 0.12 + Vector3(offset, 0.14, 0), Vector3(side, 0.28, 0.62), trim)
	var cap_size := Vector3(length, 0.16, 0.58) if along_x else Vector3(0.58, 0.16, length)
	_box(center + inward * 0.1 + Vector3(0, 3.12, 0), cap_size, trim)
	var count: int = int(length / 4.0)
	for i in range(count + 1):
		var t: float = -length * 0.5 + float(i) * (length / float(count))
		if gap > 0.0 and absf(t) < gap:
			continue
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

func _cut_south_door() -> void:
	var wall: Node3D = $WallSouth
	wall.visible = false
	var old_col: CollisionShape3D = wall.get_node("Collision")
	old_col.disabled = true
	var plate := _metal(Color(0.94, 0.94, 0.96), true)
	var frame := _metal(Color(0.5, 0.52, 0.56), true)
	_solid(Vector3(-6.65, 1.6, 8), Vector3(11.1, 3.2, 0.4), plate)
	_solid(Vector3(6.65, 1.6, 8), Vector3(11.1, 3.2, 0.4), plate)
	_solid(Vector3(0, 3.02, 8), Vector3(2.2, 0.36, 0.4), plate)
	_box(Vector3(-1.22, 1.45, 8.28), Vector3(0.22, 2.9, 0.28), frame)
	_box(Vector3(1.22, 1.45, 8.28), Vector3(0.22, 2.9, 0.28), frame)
	_box(Vector3(0, 2.98, 8.28), Vector3(2.66, 0.2, 0.28), frame)
	_box(Vector3(0, 0.05, 8.22), Vector3(2.3, 0.1, 0.36), frame)
	_door = MeshInstance3D.new()
	var panel := BoxMesh.new()
	panel.size = Vector3(2.15, 2.85, 0.1)
	_door.mesh = panel
	_door.material_override = _door_mat()
	_door.position = Vector3(0, 1.45, 8.34)
	add_child(_door)
	_door_body = StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.15, 2.85, 0.16)
	shape.shape = box
	_door_body.add_child(shape)
	_door_body.position = Vector3(0, 1.45, 8.34)
	add_child(_door_body)
	var lamp := MeshInstance3D.new()
	var lamp_mesh := BoxMesh.new()
	lamp_mesh.size = Vector3(0.28, 0.08, 0.06)
	lamp.mesh = lamp_mesh
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = GLOW
	glow.emission_enabled = true
	glow.emission = GLOW
	glow.emission_energy_multiplier = 2.2
	lamp.material_override = glow
	lamp.position = Vector3(0, 2.98, 8.46)
	add_child(lamp)
	var fill := OmniLight3D.new()
	fill.light_color = Color(0.75, 0.82, 0.95)
	fill.light_energy = 2.4
	fill.omni_range = 4.5
	fill.shadow_enabled = false
	fill.position = Vector3(0, 2.1, 9.6)
	add_child(fill)

func _solid(pos: Vector3, size: Vector3, material: Material) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.material_override = material
	body.add_child(mesh)
	var shape := CollisionShape3D.new()
	var col := BoxShape3D.new()
	col.size = size
	shape.shape = col
	body.add_child(shape)
	add_child(body)

func _door_mat() -> StandardMaterial3D:
	var mat := _metal(Color(1.15, 1.16, 1.2), true)
	mat.albedo_texture = load("res://assets/textures/door_panel.png")
	mat.normal_texture = load("res://assets/textures/door_panel_n.png")
	mat.metallic = 0.45
	mat.roughness = 0.55
	mat.uv1_scale = Vector3(1, 1, 1)
	return mat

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
