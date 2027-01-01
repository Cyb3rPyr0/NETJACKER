class_name EnvFade
extends Node
## Fades the outer wall edge into the black void with a short digital dissolve.
## Nothing is drawn outside the walls.

const SHADER := preload("res://scripts/render/env/env_fade.gdshader")
const MAX_WALLS := 32
const MAX_DOORS := 8
const WALL_TOP := EnvPanels.WALL_HEIGHT

var outline := PackedVector2Array()
var doors: Array = []
var _mat: ShaderMaterial


static func build(parent: Node3D, walls: PackedVector2Array, ways: Array) -> void:
	var fade := EnvFade.new()
	fade.name = "EnvFade"
	fade.outline = walls
	fade.doors = ways
	parent.add_child(fade)


func _ready() -> void:
	var layer := CanvasLayer.new()
	layer.name = "FadeLayer"
	layer.layer = 0
	add_child(layer)
	var rect := ColorRect.new()
	rect.name = "FadeRect"
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.color = Color.WHITE
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	rect.material = _mat
	layer.add_child(rect)


func _process(_delta: float) -> void:
	_push()


func _push() -> void:
	if _mat == null or outline.size() < 2:
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var view: Vector2 = get_viewport().get_visible_rect().size
	var bases := PackedVector2Array()
	var tops := PackedVector2Array()
	var walls: int = mini(outline.size(), MAX_WALLS)
	for i in walls:
		var a: Vector2 = outline[i]
		var b: Vector2 = outline[(i + 1) % outline.size()]
		bases.append(_screen(cam, Vector3(a.x, 0.0, a.y), view))
		bases.append(_screen(cam, Vector3(b.x, 0.0, b.y), view))
		tops.append(_screen(cam, Vector3(a.x, WALL_TOP, a.y), view))
		tops.append(_screen(cam, Vector3(b.x, WALL_TOP, b.y), view))
	while bases.size() < MAX_WALLS * 2:
		bases.append(Vector2(-9999.0, -9999.0))
		tops.append(Vector2(-9999.0, -9999.0))
	var marks := PackedVector3Array()
	var door_n: int = mini(doors.size(), MAX_DOORS)
	for i in door_n:
		var door: Dictionary = doors[i]
		var at: Vector2 = door.position
		var mid: Vector2 = _screen(cam, Vector3(at.x, 1.0, at.y), view)
		var side: Vector2 = _screen(cam, Vector3(at.x + 0.7, 1.0, at.y), view)
		marks.append(Vector3(mid.x, mid.y, maxf(mid.distance_to(side) * 1.6, 18.0)))
	while marks.size() < MAX_DOORS:
		marks.append(Vector3(-9999.0, -9999.0, 1.0))
	_mat.set_shader_parameter("view_size", view)
	_mat.set_shader_parameter("wall_count", walls)
	_mat.set_shader_parameter("wall_base", bases)
	_mat.set_shader_parameter("wall_top", tops)
	_mat.set_shader_parameter("door_count", door_n)
	_mat.set_shader_parameter("doors", marks)
	_mat.set_shader_parameter("fade_px", 16.0)


func _screen(cam: Camera3D, at: Vector3, view: Vector2) -> Vector2:
	if cam.is_position_behind(at):
		return Vector2(-9999.0, -9999.0)
	return cam.unproject_position(at)
