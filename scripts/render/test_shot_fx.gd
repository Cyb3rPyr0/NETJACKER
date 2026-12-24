extends Object
## Short pistol flash and brief hit sparks. GPU particles only.

const FLASH_LIFE: float = 0.08
const SPARK_LIFE: float = 0.22


static func muzzle(host: Node, at: Vector3, direction: Vector3) -> void:
	_burst(host, at, direction, "MuzzleFlash", 6, FLASH_LIFE, 0.10, Color(1.0, 0.92, 0.55, 1.0), 1.2, 2.4, Vector3(0.0, -1.5, 0.0), 18.0)


static func sparks(host: Node, at: Vector3, shot_dir: Vector3) -> void:
	var bounce: Vector3 = (-shot_dir + Vector3(0.0, 0.95, 0.0)).normalized()
	if bounce == Vector3.ZERO:
		bounce = Vector3.UP
	_spark_burst(host, at + bounce * 0.08, bounce)


static func is_metal_wall(body: Node) -> bool:
	if body == null:
		return false
	var node_name: String = str(body.name)
	if node_name == "Floor" or node_name.begins_with("EnvFloor"):
		return false
	var node: Node = body
	while node != null:
		var n: String = str(node.name)
		if n == "EnvWalls" or n.begins_with("Wall") or n.begins_with("EnvDoor"):
			return true
		node = node.get_parent()
	return false


static func _burst(host: Node, at: Vector3, direction: Vector3, node_name: String, amount: int, lifetime: float, size: float, color: Color, speed_min: float, speed_max: float, gravity: Vector3, spread: float) -> void:
	if host == null or not host.is_inside_tree():
		return
	var particles := GPUParticles3D.new()
	particles.name = node_name
	particles.amount = amount
	particles.lifetime = lifetime
	particles.one_shot = true
	particles.explosiveness = 1.0
	particles.local_coords = false
	particles.visibility_aabb = AABB(Vector3(-1.5, -1.5, -1.5), Vector3(3.0, 3.0, 3.0))
	particles.process_material = _process(speed_min, speed_max, gravity, spread, color)
	particles.draw_pass_1 = _spark_mesh(size, color)
	host.add_child(particles)
	particles.global_position = at
	var aim: Vector3 = direction.normalized()
	if aim == Vector3.ZERO:
		aim = Vector3.RIGHT
	var up: Vector3 = Vector3.UP if absf(aim.dot(Vector3.UP)) < 0.95 else Vector3.RIGHT
	particles.look_at(at + aim, up)
	particles.emitting = true
	particles.restart()
	particles.finished.connect(particles.queue_free)


static func _spark_burst(host: Node, at: Vector3, direction: Vector3) -> void:
	if host == null or not host.is_inside_tree():
		return
	var color := Color(1.0, 0.86, 0.38, 1.0)
	var particles := GPUParticles3D.new()
	particles.name = "HitSparks"
	particles.amount = 30
	particles.lifetime = SPARK_LIFE
	particles.one_shot = true
	particles.explosiveness = 1.0
	particles.local_coords = false
	particles.visibility_aabb = AABB(Vector3(-3.0, -3.0, -3.0), Vector3(6.0, 6.0, 6.0))
	particles.process_material = _spark_process(color)
	particles.draw_pass_1 = _spark_streak(color)
	host.add_child(particles)
	particles.global_position = at
	var aim: Vector3 = direction.normalized()
	if aim == Vector3.ZERO:
		aim = Vector3.UP
	var up: Vector3 = Vector3.UP if absf(aim.dot(Vector3.UP)) < 0.95 else Vector3.RIGHT
	particles.look_at(at + aim, up)
	particles.emitting = true
	particles.restart()
	particles.finished.connect(particles.queue_free)


static func _process(speed_min: float, speed_max: float, gravity: Vector3, spread: float, color: Color) -> ParticleProcessMaterial:
	var process := ParticleProcessMaterial.new()
	process.direction = Vector3(0.0, 0.0, -1.0)
	process.spread = spread
	process.initial_velocity_min = speed_min
	process.initial_velocity_max = speed_max
	process.gravity = gravity
	process.scale_min = 0.55
	process.scale_max = 0.9
	process.color = color
	var fade := Curve.new()
	fade.add_point(Vector2(0.0, 1.0))
	fade.add_point(Vector2(1.0, 0.0))
	var fade_tex := CurveTexture.new()
	fade_tex.curve = fade
	process.scale_curve = fade_tex
	return process


static func _spark_process(color: Color) -> ParticleProcessMaterial:
	var process := ParticleProcessMaterial.new()
	process.direction = Vector3(0.0, 0.0, -1.0)
	process.spread = 68.0
	process.initial_velocity_min = 5.2
	process.initial_velocity_max = 8.6
	process.gravity = Vector3(0.0, -17.0, 0.0)
	process.damping_min = 1.1
	process.damping_max = 2.1
	process.scale_min = 0.9
	process.scale_max = 1.3
	process.color = color
	process.particle_flag_align_y = true
	var fade := Curve.new()
	fade.add_point(Vector2(0.0, 1.0))
	fade.add_point(Vector2(0.55, 0.85))
	fade.add_point(Vector2(1.0, 0.0))
	var fade_tex := CurveTexture.new()
	fade_tex.curve = fade
	process.scale_curve = fade_tex
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	ramp.colors = PackedColorArray([
		Color(1.0, 0.98, 0.82, 1.0),
		Color(1.0, 0.78, 0.28, 1.0),
		Color(1.0, 0.42, 0.08, 0.0),
	])
	var ramp_tex := GradientTexture1D.new()
	ramp_tex.gradient = ramp
	process.color_ramp = ramp_tex
	return process


static func _spark_mesh(size: float, color: Color) -> SphereMesh:
	var mesh := SphereMesh.new()
	mesh.radius = size * 0.5
	mesh.height = size
	mesh.radial_segments = 8
	mesh.rings = 4
	mesh.material = _glow(color, 4.0)
	return mesh


static func _spark_streak(color: Color) -> QuadMesh:
	var mesh := QuadMesh.new()
	mesh.size = Vector2(0.055, 0.40)
	mesh.material = _glow(color, 7.4)
	return mesh


static func _glow(color: Color, energy: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = energy
	mat.vertex_color_use_as_albedo = true
	mat.disable_receive_shadows = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
	return mat
