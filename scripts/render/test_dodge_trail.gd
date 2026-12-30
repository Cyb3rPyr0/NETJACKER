extends Node3D
## Light trail of a dodge, after the 2D game: cyan copies of the player left behind every few
## hundredths of a second, plus thin speed lines streaming off the coat. Drawn behind the player.

const GHOST: Shader = preload("res://scripts/render/test_dodge_ghost.gdshader")
const GHOST_DEPTH: Shader = preload("res://scripts/render/test_dodge_ghost_depth.gdshader")
const LINE: Shader = preload("res://scripts/render/test_dodge_line.gdshader")
const DRAW_LAYER: int = 2

## Same timing and colour as the 2D dodge.
const GAP: float = 0.04
const FADE: float = 0.16
const COLOR: Color = Color(0.35, 0.95, 1.0, 0.4)
const COPIES: int = 6

const LINE_COLOR: Color = Color(0.12, 0.72, 0.95, 0.9)
## Height, sideways offset, gap behind the body and length of each speed line, in metres.
const LINES: Array[Vector4] = [
	Vector4(1.50, 0.06, 0.16, 0.65),
	Vector4(1.28, -0.20, 0.20, 1.05),
	Vector4(1.08, 0.22, 0.24, 0.80),
	Vector4(0.88, -0.08, 0.34, 1.25),
	Vector4(0.68, 0.26, 0.30, 0.95),
	Vector4(0.50, -0.24, 0.36, 1.10),
	Vector4(0.28, 0.10, 0.26, 0.70),
]
const LINE_WIDTH: float = 0.055

var _source: Skeleton3D
var _bodies: Array[MeshInstance3D] = []
var _copies: Array[Dictionary] = []
var _next: int = 0
var _gap_left: float = 0.0
var _lines: Array[MeshInstance3D] = []
var _line_material: ShaderMaterial
var _line_left: float = 0.0
var _line_grow: float = 0.0
var _direction: Vector3 = Vector3.FORWARD

func setup(skeleton: Skeleton3D, bodies: Array[MeshInstance3D]) -> void:
	top_level = true
	_source = skeleton
	_bodies = bodies
	for i in COPIES:
		_copies.append(_make_copy())
	_line_material = ShaderMaterial.new()
	_line_material.shader = LINE
	_line_material.render_priority = -8
	var quad := QuadMesh.new()
	for spot in LINES:
		var line := MeshInstance3D.new()
		line.mesh = quad
		line.material_override = _line_material
		line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		line.visible = false
		add_child(line)
		_lines.append(line)

## Takes the body's new meshes after a part is swapped.
func rebind(bodies: Array[MeshInstance3D]) -> void:
	_bodies = bodies
	for copy in _copies:
		(copy.root as Node).queue_free()
	_copies.clear()
	for i in COPIES:
		_copies.append(_make_copy())

func start(direction: Vector3) -> void:
	_direction = direction
	_gap_left = 0.0
	_line_grow = 0.0

## Call after the pose is final. `weapon` is the held model, drawn in the copies too.
func advance(delta: float, dashing: bool, weapon: Node3D) -> void:
	for copy in _copies:
		if copy.left > 0.0:
			copy.left = maxf(copy.left - delta, 0.0)
			(copy.ghost as ShaderMaterial).set_shader_parameter("tint", Color(COLOR, COLOR.a * copy.left / FADE))
			(copy.root as Node3D).visible = copy.left > 0.0
	if dashing:
		_gap_left -= delta
		if _gap_left <= 0.0:
			_gap_left += GAP
			_drop(weapon)
		_line_left = FADE
		_line_grow = minf(_line_grow + delta / 0.07, 1.0)
	elif _line_left > 0.0:
		_line_left = maxf(_line_left - delta, 0.0)
	_draw_lines()

func clear() -> void:
	for copy in _copies:
		copy.left = 0.0
		(copy.root as Node3D).visible = false
	_line_left = 0.0
	_draw_lines()

func _make_copy() -> Dictionary:
	var root := Skeleton3D.new()
	for bone in _source.get_bone_count():
		root.add_bone(_source.get_bone_name(bone))
		root.set_bone_parent(bone, _source.get_bone_parent(bone))
		root.set_bone_rest(bone, _source.get_bone_rest(bone))
	root.visible = false
	add_child(root)
	var ghost := ShaderMaterial.new()
	ghost.shader = GHOST
	ghost.render_priority = -9
	var depth := ShaderMaterial.new()
	depth.shader = GHOST_DEPTH
	depth.render_priority = -10
	depth.next_pass = ghost
	for body in _bodies:
		var part: MeshInstance3D = _part(root, depth)
		part.mesh = body.mesh
		part.transform = _source.global_transform.affine_inverse() * body.global_transform
		part.skin = body.skin
		if body.skin != null:
			part.skeleton = NodePath("..")
	return {"root": root, "ghost": ghost, "depth": depth, "left": 0.0, "held": [] as Array[MeshInstance3D]}

func _part(parent: Node3D, material: Material) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.material_override = material
	part.layers = DRAW_LAYER
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(part)
	return part

func _drop(weapon: Node3D) -> void:
	var copy: Dictionary = _copies[_next]
	_next = (_next + 1) % COPIES
	var root := copy.root as Skeleton3D
	root.global_transform = _source.global_transform
	for bone in _source.get_bone_count():
		root.set_bone_pose(bone, _source.get_bone_pose(bone))
	var held: Array[MeshInstance3D] = copy.held
	var pieces: Array[MeshInstance3D] = _meshes(weapon)
	while held.size() < pieces.size():
		held.append(_part(root, copy.depth))
	for i in held.size():
		held[i].visible = i < pieces.size()
		if held[i].visible:
			held[i].mesh = pieces[i].mesh
			held[i].global_transform = pieces[i].global_transform
	copy.left = FADE
	(copy.ghost as ShaderMaterial).set_shader_parameter("tint", COLOR)
	root.visible = true

func _meshes(under: Node3D) -> Array[MeshInstance3D]:
	var found: Array[MeshInstance3D] = []
	if under != null:
		for node in under.find_children("*", "MeshInstance3D", true, false):
			if (node as MeshInstance3D).is_visible_in_tree():
				found.append(node as MeshInstance3D)
	return found

func _draw_lines() -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	var on: bool = _line_left > 0.0 and camera != null
	for i in _lines.size():
		_lines[i].visible = on
		if not on:
			continue
		var spot: Vector4 = LINES[i]
		var share: float = _line_left / FADE
		var side := Vector3(-_direction.z, 0.0, _direction.x)
		var head: Vector3 = _source.global_position + Vector3(0.0, spot.x, 0.0) + side * spot.y - _direction * spot.z
		var length: float = spot.w * _line_grow * share
		var middle: Vector3 = head - _direction * length * 0.5
		var up: Vector3 = _direction.cross(camera.global_position - middle).normalized()
		_lines[i].global_transform = Transform3D(Basis(_direction * maxf(length, 0.001), up * LINE_WIDTH, _direction.cross(up)), middle)
	_line_material.set_shader_parameter("tint", Color(LINE_COLOR, LINE_COLOR.a * _line_left / FADE))
