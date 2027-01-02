extends Node3D
## Room captures for door-line verification. Run:
## xvfb-run -a godot --path . --display-driver x11 --rendering-method gl_compatibility res://scenes/render/env_render_shops.tscn

const EnvRoom := preload("res://scripts/render/env/env_room.gd")
const EnvShapes := preload("res://scripts/render/env/env_shapes.gd")
const DoorGlow := preload("res://scripts/render/env/env_door_glow.gd")
const Factory := preload("res://scripts/render/cutscene/factory.gd")
const PortalScript := preload("res://scripts/render/test_portal.gd")

const MEDIA := "/cursor/stores/bc-7d6790d9-6d59-428c-b898-9b59c55e08ef/media"
const CAM_OFFSET := Vector3(0.0, 14.0, 12.0)
const CAM_FOV := 40.0
const DOOR_LIFT := 2.12

## One fight and one shop per run floor.
const FLOOR_FIGHTS: Array = [
	["forge", 71],
	["undercity", 72],
	["clinic", 91],
	["vault", 74],
	["casino", 75],
	["transit", 76],
	["station", 78],
	["dojo", 79],
	["market", 80],
	["plant", 82],
]

## Shop on each floor (Forge reference layout).
const FLOOR_SHOPS: Array = [
	["forge", 77],
	["undercity", 81],
	["clinic", 83],
	["vault", 85],
	["casino", 87],
	["transit", 89],
	["station", 91],
	["dojo", 93],
	["market", 95],
	["plant", 97],
]

func _ready() -> void:
	if "--open-door-glow" in OS.get_cmdline_user_args():
		await _capture_open_door_framed("%s/forge-open-standard-door-glow.png" % MEDIA, "forge", "fight", 71)
		await _capture_open_door_framed("%s/vault-open-standard-door-glow.png" % MEDIA, "vault", "vault", 74)
		get_tree().quit()
		return
	for row in FLOOR_FIGHTS:
		var biome: String = row[0]
		var seed_value: int = row[1]
		await _capture_env("%s/%s-fight.png" % [MEDIA, biome], biome, _fight_theme(biome), seed_value)
	for row in FLOOR_SHOPS:
		var biome: String = row[0]
		var seed_value: int = row[1]
		var name := "forge-shop" if biome == "forge" else "%s-shop" % biome
		await _capture_env("%s/%s.png" % [MEDIA, name], biome, "shop", seed_value)
	await _capture_env("%s/clinic-fight-guides.png" % MEDIA, "clinic", "fight", 91)
	await _capture_factory_wrecks("%s/factory-wrecks.png" % MEDIA)
	await _capture_factory_portal("%s/factory-tutorial-portal.png" % MEDIA)
	await _capture_env("%s/market-shop-no-room-sign.png" % MEDIA, "market", "shop", 95)
	get_tree().quit()

## Matches gameplay: Forge and plant keep theme fight; every other floor uses its biome id.
func _fight_theme(biome: String) -> String:
	return "fight" if biome == "forge" or biome == "plant" else biome

## Gameplay camera, stepped back from the north doorway so the open leaf and rim read clearly.
func _capture_open_door_framed(path: String, biome: String, theme: String, seed_value: int) -> void:
	var shape := theme if theme in EnvShapes.SPECIAL else "fight"
	var outline := EnvShapes.outline(shape, biome)
	var door_specs: Array = _doors(outline, theme)
	var vp := SubViewport.new()
	vp.size = Vector2i(1280, 720)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.world_3d = World3D.new()
	add_child(vp)
	var world := Node3D.new()
	vp.add_child(world)
	_add_light(world)
	var built: Dictionary = EnvRoom.build(world, outline, door_specs, seed_value, theme, biome)
	var leaf: Dictionary = built.doors[0]
	leaf.door.position = leaf.closed + Vector3.UP * DOOR_LIFT
	if leaf.has("mark"):
		leaf.mark.visible = false
	if leaf.has("rim"):
		DoorGlow.set_rim_visible(leaf.rim, true)
	else:
		push_error("no rim on north door for %s" % biome)
	var leaf_paint := leaf.door.material_override as ShaderMaterial
	if leaf_paint != null:
		EnvPanels.set_door_ceiling(leaf_paint, true)
	var out: Vector3 = leaf.outward
	var into: Vector3 = -out.normalized()
	var focus: Vector3 = leaf.closed + into * 1.0 + Vector3(0.0, 1.55, 0.0)
	var cam_pos: Vector3 = leaf.closed + into * 6.0 + Vector3(0.0, 11.0, 0.0)
	_place_cam(world, cam_pos, focus, CAM_FOV)
	await _frames(24)
	if await _write(vp, path):
		print("saved ", path)
	vp.queue_free()

## Tight framing on the north doorway for threshold and frame checks.
func _capture_door_close(path: String, biome: String, theme: String, seed_value: int, offset: Vector3 = Vector3(0.0, 5.5, 6.8)) -> void:
	var shape := theme if theme in EnvShapes.SPECIAL else "fight"
	var outline := EnvShapes.outline(shape, biome)
	var door: Dictionary = _doors(outline, theme)[0]
	var focus := Vector3(door.position.x, 1.2, door.position.y)
	var vp := SubViewport.new()
	vp.size = Vector2i(1280, 720)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.world_3d = World3D.new()
	add_child(vp)
	var world := Node3D.new()
	vp.add_child(world)
	_place_gameplay_cam(world, focus, offset)
	_add_light(world)
	EnvRoom.build(world, outline, _doors(outline, theme), seed_value, theme, biome)
	await _frames(24)
	if await _write(vp, path):
		print("saved ", path)
	vp.queue_free()

func _capture_env(path: String, biome: String, theme: String, seed_value: int) -> void:
	var shape := theme if theme in EnvShapes.SPECIAL else "fight"
	var outline := EnvShapes.outline(shape, biome)
	var focus := Vector3(EnvShapes.middle(outline).x, 0.0, EnvShapes.middle(outline).y)
	var vp := _viewport(focus)
	var world: Node3D = vp.get_child(0)
	EnvRoom.build(world, outline, _doors(outline, theme), seed_value, theme, biome)
	await _frames(24)
	if await _write(vp, path):
		print("saved ", path)
	vp.queue_free()

func _capture_factory_wrecks(path: String) -> void:
	var focus := Factory.LINE + Vector3(Factory.REST.x, 0.0, Factory.REST.z)
	var vp := _viewport(focus)
	var world: Node3D = vp.get_child(0)
	Factory.build(world, false)
	await _frames(24)
	if await _write(vp, path):
		print("saved ", path)
	vp.queue_free()

func _capture_factory_portal(path: String) -> void:
	Factory._built.clear()
	var built: Dictionary
	var vp := SubViewport.new()
	vp.size = Vector2i(1280, 720)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.world_3d = World3D.new()
	add_child(vp)
	var world := Node3D.new()
	vp.add_child(world)
	built = Factory.build(world, true)
	var mid := Vector3(built.middle.x, 0.0, built.middle.y)
	var portal_at := _lesson_portal_at(built.blocked, mid)
	var cam_focus := portal_at + Vector3.BACK * 1.6 + Vector3(0.0, 1.6, 0.0)
	_place_gameplay_cam(world, cam_focus, Vector3(0.0, 12.4, 13.4))
	var portal: Node3D = PortalScript.new()
	portal.setup(true)
	world.add_child(portal)
	portal.position = portal_at
	portal.call("label", "WORKSHOP", "FINISH TUTORIAL", PortalScript.WORKSHOP[0], PortalScript.WORKSHOP[1])
	_add_light(world)
	await _frames(24)
	if await _write(vp, path):
		print("saved ", path)
	vp.queue_free()

func _viewport(focus: Vector3) -> SubViewport:
	var vp := SubViewport.new()
	vp.size = Vector2i(1280, 720)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.world_3d = World3D.new()
	add_child(vp)
	var world := Node3D.new()
	vp.add_child(world)
	_place_gameplay_cam(world, focus)
	_add_light(world)
	return vp

func _place_gameplay_cam(world: Node3D, focus: Vector3, offset: Vector3 = CAM_OFFSET) -> void:
	_place_cam(world, focus + offset, focus + Vector3(0.0, 1.15, 0.0))


func _place_cam(world: Node3D, from: Vector3, at: Vector3, fov: float = CAM_FOV) -> void:
	for node in world.get_children():
		if node is Camera3D:
			node.queue_free()
	var cam := Camera3D.new()
	cam.fov = fov
	cam.position = from
	cam.look_at_from_position(from, at, Vector3.UP)
	cam.current = true
	world.add_child(cam)

func _add_light(world: Node3D) -> void:
	var env := WorldEnvironment.new()
	var bg := Environment.new()
	bg.background_mode = Environment.BG_COLOR
	bg.background_color = Color(0.08, 0.09, 0.11)
	env.environment = bg
	world.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation.x = -0.7
	sun.light_energy = 1.2
	world.add_child(sun)

func _lesson_portal_at(blocked: Array, middle: Vector3) -> Vector3:
	for away in [Vector3(0.0, 0.0, -3.0), Vector3(0.0, 0.0, 3.5)]:
		var at := _lesson_floor(middle + away)
		if _drop_fits(blocked, at, 1.4):
			return at
	return _lesson_floor(middle + Vector3(0.0, 0.0, -3.0))

func _lesson_floor(at: Vector3) -> Vector3:
	at.x = clampf(at.x, -10.5, 10.5)
	at.z = clampf(at.z, -6.5, 7.0)
	if at.x < -7.0 and at.z < -2.2:
		at.z = -2.2
	elif at.x < -6.8 and at.z > 3.2:
		at.z = 3.2
	elif at.x > 6.8 and at.z < -2.8:
		at.z = -2.8
	return at

func _drop_fits(blocked: Array, at: Vector3, gap: float) -> bool:
	for hole in blocked:
		var dx: float = at.x - hole.at.x
		var dz: float = at.z - hole.at.z
		if dx * dx + dz * dz < pow(float(hole.radius) + gap, 2):
			return false
	return true

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _write(vp: SubViewport, path: String) -> bool:
	await RenderingServer.frame_post_draw
	var tex := vp.get_texture()
	if tex == null:
		push_error("no viewport texture for %s" % path)
		return false
	var img := tex.get_image()
	if img == null or img.is_empty():
		push_error("empty image for %s" % path)
		return false
	var err := img.save_png(path)
	if err != OK:
		push_error("save_png failed %s err=%s" % [path, err])
		return false
	return true

func _doors(outline: PackedVector2Array, theme: String = "fight") -> Array:
	var kind := theme if theme in EnvShapes.SPECIAL else ""
	var b := Rect2(outline[0], Vector2.ZERO)
	for p in outline:
		b = b.expand(p)
	var cx := (b.position.x + b.end.x) * 0.5
	var cz := (b.position.y + b.end.y) * 0.5
	var hw := b.size.x * 0.5 - 0.8
	var hh := b.size.y * 0.5 - 0.8
	return [
		{"position": Vector2(cx, cz - hh), "dir": Vector2i(0, -1), "kind": kind},
		{"position": Vector2(cx - hw, cz), "dir": Vector2i(-1, 0), "kind": kind},
		{"position": Vector2(cx + hw, cz), "dir": Vector2i(1, 0), "kind": kind},
		{"position": Vector2(cx, cz + hh), "dir": Vector2i(0, 1), "kind": kind},
	]