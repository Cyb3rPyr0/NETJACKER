extends Node3D
## Room captures for door-line verification. Run:
## xvfb-run -a godot --path . --display-driver x11 --rendering-method gl_compatibility res://scenes/render/env_render_shops.tscn

const EnvRoom := preload("res://scripts/render/env/env_room.gd")
const EnvShapes := preload("res://scripts/render/env/env_shapes.gd")
const Factory := preload("res://scripts/render/cutscene/factory.gd")
const PortalScript := preload("res://scripts/render/test_portal.gd")

const MEDIA := "/cursor/stores/bc-7d6790d9-6d59-428c-b898-9b59c55e08ef/media"

## One special room per run floor (shop matches the Forge reference shot).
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
	for row in FLOOR_SHOPS:
		var biome: String = row[0]
		var seed_value: int = row[1]
		var name := "forge-shop" if biome == "forge" else "%s-shop" % biome
		await _capture_env("%s/%s.png" % [MEDIA, name], biome, "shop", seed_value)
	await _capture_env("%s/clinic-fight-guides.png" % MEDIA, "clinic", "fight", 91)
	await _capture_factory("%s/factory-wrecks.png" % MEDIA, false)
	await _capture_factory("%s/factory-tutorial-portal.png" % MEDIA, true)
	get_tree().quit()

func _capture_env(path: String, biome: String, theme: String, seed_value: int) -> void:
	var vp := _viewport()
	var world: Node3D = vp.get_child(0)
	var shape := theme if theme in EnvShapes.SPECIAL else "fight"
	var outline := EnvShapes.outline(shape, biome)
	EnvRoom.build(world, outline, _doors(outline), seed_value, theme, biome)
	await _frames(24)
	if await _write(vp, path):
		print("saved ", path)
	vp.queue_free()

func _capture_factory(path: String, exit: bool) -> void:
	var vp := _viewport(Vector3(Factory.LINE.x - 1.5, 28, Factory.LINE.z + 9.0))
	var world: Node3D = vp.get_child(0)
	Factory.build(world, exit)
	if exit:
		var portal := PortalScript.new()
		portal.name = "ExitPortal"
		portal.setup(true)
		world.add_child(portal)
		portal.position = Factory.LINE + Vector3(0, 0, -3.0)
		portal.call("label", "WORKSHOP", "FINISH TUTORIAL", PortalScript.WORKSHOP[0], PortalScript.WORKSHOP[1])
	await _frames(24)
	if await _write(vp, path):
		print("saved ", path)
	vp.queue_free()

func _viewport(look_at := Vector3.ZERO) -> SubViewport:
	var vp := SubViewport.new()
	vp.size = Vector2i(1280, 720)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.world_3d = World3D.new()
	add_child(vp)
	var world := Node3D.new()
	vp.add_child(world)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 22.0
	cam.position = Vector3(look_at.x, 26, look_at.z) if look_at != Vector3.ZERO else Vector3(0, 26, 0)
	cam.rotation.x = -PI / 2
	cam.current = true
	world.add_child(cam)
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
	return vp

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

func _doors(outline: PackedVector2Array) -> Array:
	var b := Rect2(outline[0], Vector2.ZERO)
	for p in outline:
		b = b.expand(p)
	var cx := (b.position.x + b.end.x) * 0.5
	var cz := (b.position.y + b.end.y) * 0.5
	var hw := b.size.x * 0.5 - 0.8
	var hh := b.size.y * 0.5 - 0.8
	return [
		{"position": Vector2(cx, cz - hh), "dir": Vector2i(0, -1)},
		{"position": Vector2(cx - hw, cz), "dir": Vector2i(-1, 0)},
		{"position": Vector2(cx + hw, cz), "dir": Vector2i(1, 0)},
		{"position": Vector2(cx, cz + hh), "dir": Vector2i(0, 1)},
	]