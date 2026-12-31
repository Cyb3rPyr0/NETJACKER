extends TextureRect
## A weapon or cybernetic model drawn on the UI. `turn` spins it.

const Graphics := preload("res://scripts/autoload/graphics.gd")
const Models := preload("res://scripts/render/test_weapon_models.gd")
const Pickups := preload("res://scripts/render/test_pickup_models.gd")
const PartLook := preload("res://scripts/render/robot/part_look.gd")
const Toon := preload("res://scripts/render/test_toon.gd")

var turn := Node3D.new()
var _view := SubViewport.new()
var _camera := Camera3D.new()
var _still := false
## Above 1 fills more of the frame.
var zoom := 1.0

## `pixels` is the size it is drawn at. A still view is drawn once.
func _init(pixels: Vector2i = Vector2i(640, 400), still: bool = false) -> void:
	_still = still
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.size = pixels
	_view.own_world_3d = true
	_view.transparent_bg = true
	Graphics.follow(_view, Graphics.VIEW_GROUP)
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_view)
	_view.add_child(turn)
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.position = Vector3(0, 0, 10)
	_camera.near = 0.1
	_camera.far = 30.0
	_view.add_child(_camera)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.7, -0.5, 0)
	sun.light_energy = 0.7
	_view.add_child(sun)
	texture = _view.get_texture()

func show_item(data: Resource) -> void:
	clear()
	if data == null:
		return
	var id := data.resource_path.get_file().get_basename()
	var holder := Node3D.new()
	turn.add_child(holder)
	var room := 0.86
	if data is WeaponData:
		var hold: Dictionary = Models.hold_of(id)
		var model: Node3D = Models.build(str(hold.get("each", id)), 0.004)
		model.rotation.y = -PI * 0.5 + deg_to_rad(float(hold.get("turn", 0.0)))
		holder.add_child(model)
		if hold.has("each"):
			var other: Node3D = Models.build(str(hold["each"]), 0.004)
			other.rotation.y = -PI * 0.5
			var first := _bounds(holder)
			other.position = Vector3(first.size.x * 0.5, first.size.y * 0.4, -first.size.z * 1.6)
			holder.add_child(other)
		room = 0.8
	elif PartLook.has(id):
		holder.add_child(PartLook.build(id))
		room = 0.95
	elif Pickups.CHIPS.has(id) or data is ChipData or data is CyberneticData:
		var chip: Node3D = Pickups.chip(id if Pickups.CHIPS.has(id) else "surge_coil")
		chip.rotation.x = PI * 0.5 - Pickups.CHIP_TILT - 0.25
		holder.add_child(chip)
	else:
		return
	_frame(holder, room, 1.15 if PartLook.has(id) else 1.5)

## Shows the bare frame part of a slot.
func show_frame(slot: String) -> void:
	clear()
	var holder := Node3D.new()
	turn.add_child(holder)
	holder.add_child(PartLook.build_in(slot, "frame"))
	_frame(holder, 0.95, 1.15)

## Shows a plain pickup, such as data.
func show_pickup(kind: String) -> void:
	clear()
	var holder := Node3D.new()
	turn.add_child(holder)
	var model := Pickups.build(kind)
	model.rotation.x = -Pickups.SOLID_TILT * 0.3
	holder.add_child(model)
	_frame(holder, 0.62, 1.2)

func _frame(holder: Node3D, room: float, tint: float) -> void:
	var box := _bounds(holder)
	holder.position = -box.get_center()
	var aspect := float(_view.size.x) / float(_view.size.y)
	_camera.size = maxf(box.size.y, box.size.x / aspect) / (room * zoom)
	for node in holder.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in mesh.get_surface_override_material_count():
			var paint := mesh.get_surface_override_material(i) as ShaderMaterial
			if paint != null:
				paint.set_shader_parameter("room_lit", false)
			if paint != null and paint.next_pass != null:
				paint.set_shader_parameter("tint", Vector3.ONE * tint)
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE if _still else SubViewport.UPDATE_ALWAYS

## Takes up new weapon colours without rebuilding the model.
func repaint() -> void:
	Models.repaint(turn)
	if _still and turn.get_child_count() > 0:
		_view.render_target_update_mode = SubViewport.UPDATE_ONCE

func clear() -> void:
	for child in turn.get_children():
		turn.remove_child(child)
		child.queue_free()
	turn.transform = Transform3D()
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED

static func _bounds(root: Node3D) -> AABB:
	var box := AABB()
	var found := false
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		var at := Transform3D()
		var up: Node = mesh
		while up != root:
			at = (up as Node3D).transform * at
			up = up.get_parent()
		var part := at * mesh.get_aabb()
		box = box.merge(part) if found else part
		found = true
	return box
