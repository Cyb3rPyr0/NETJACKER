extends Node3D
## Plant PARTS shop capture: godot --path . --headless res://scenes/render/env_render_shops.tscn

const EnvRoom := preload("res://scripts/render/env/env_room.gd")
const EnvShapes := preload("res://scripts/render/env/env_shapes.gd")

@export var out_path := "/opt/cursor/artifacts/plant-shop-fixed.png"

func _ready() -> void:
	await _capture_plant_shop()
	await _capture_clinic_fight()
	get_tree().quit()

func _capture_plant_shop() -> void:
	var vp := _viewport()
	var world: Node3D = vp.get_child(0)
	var outline := EnvShapes.outline("shop", "plant")
	EnvRoom.build(world, outline, _doors(outline), 42, "shop", "plant")
	await _frames(20)
	if await _write(vp, out_path):
		print("saved ", out_path)
	vp.queue_free()

func _capture_clinic_fight() -> void:
	var vp := _viewport()
	var world: Node3D = vp.get_child(0)
	var outline := EnvShapes.outline("fight", "clinic")
	EnvRoom.build(world, outline, _doors(outline), 91, "clinic", "clinic")
	await _frames(20)
	var path := "/opt/cursor/artifacts/clinic-fight-guides.png"
	if await _write(vp, path):
		print("saved ", path)
	vp.queue_free()

func _viewport() -> SubViewport:
	var vp := SubViewport.new()
	vp.size = Vector2i(1280, 720)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.world_3d = World3D.new()
	add_child(vp)
	var world := Node3D.new()
	vp.add_child(world)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 26, 0)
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