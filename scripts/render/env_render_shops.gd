extends Node3D
## Headless shop snapshots: godot --path . --headless res://scenes/render/env_render_shops.tscn

const EnvRoom := preload("res://scripts/render/env/env_room.gd")
const EnvShapes := preload("res://scripts/render/env/env_shapes.gd")
const EnvTheme := preload("res://scripts/render/env/env_theme.gd")

const EARLY: Array[String] = ["forge", "undercity", "clinic", "vault"]
const LATER: Array[String] = ["market", "transit", "casino", "station", "dojo", "plant"]

@export var only := ""

func _ready() -> void:
	await _capture_all()

func _capture_all() -> void:
	var list := EARLY + LATER
	if only != "":
		list = [only]
	for biome in list:
		await _capture_shop(biome)
	await _capture_clinic_fight()
	get_tree().quit()

func _make_view() -> SubViewport:
	var vp := SubViewport.new()
	vp.size = Vector2i(1280, 720)
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(vp)
	var world := Node3D.new()
	vp.add_child(world)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 24, 0)
	cam.rotation.x = -PI / 2
	cam.current = true
	world.add_child(cam)
	var sun := DirectionalLight3D.new()
	sun.rotation.x = -0.75
	sun.light_energy = 1.15
	world.add_child(sun)
	world.set_meta("root", world)
	return vp

func _capture_shop(biome: String) -> void:
	var outline := EnvShapes.outline("shop", biome)
	if outline.is_empty():
		print("skip ", biome)
		return
	var vp := _make_view()
	var world: Node3D = vp.get_child(0)
	EnvRoom.build(world, outline, _doors(outline), 91, "shop", biome)
	await get_tree().process_frame
	await get_tree().process_frame
	var path := "/opt/cursor/artifacts/shop-%s.png" % biome
	vp.get_texture().get_image().save_png(path)
	print("saved ", path)
	vp.queue_free()

func _capture_clinic_fight() -> void:
	var vp := _make_view()
	var world: Node3D = vp.get_child(0)
	var outline := EnvShapes.outline("fight", "clinic")
	EnvRoom.build(world, outline, _doors(outline), 42, "clinic", "clinic")
	await get_tree().process_frame
	await get_tree().process_frame
	vp.get_texture().get_image().save_png("/opt/cursor/artifacts/clinic-fight-guides.png")
	print("saved clinic-fight-guides")
	vp.queue_free()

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
