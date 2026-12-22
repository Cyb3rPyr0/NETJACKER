@tool
class_name RoomObstacle
extends StaticBody2D
## Solid cover for rooms (round pillar, chamfered octagon or console). Builds its own
## outline, soft shadow and matching collision from `kind` and `size`, so rooms can place
## differently sized cover without duplicating scenes.

enum Kind { PILLAR, OCTAGON, CONSOLE }

const BODY_COLOR: Color = Color(0.1, 0.12, 0.17, 1.0)
const TOP_COLOR: Color = Color(0.155, 0.185, 0.25, 1.0)
const PILLAR_SEGMENTS: int = 20

@export var kind: Kind = Kind.PILLAR:
	set(value):
		kind = value
		_rebuild()
@export var size: Vector2 = Vector2(80, 80):
	set(value):
		size = value
		_rebuild()
@export var accent: Color = Color(0.1, 0.9, 1.0, 1.0):
	set(value):
		accent = value
		_rebuild()

var _generated: Array[Node] = []
var _built_once: bool = false


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	_built_once = true
	_rebuild()


func _rebuild() -> void:
	if not _built_once:
		return
	for node: Node in _generated:
		if is_instance_valid(node):
			remove_child(node)
			node.queue_free()
	_generated.clear()

	var outline: PackedVector2Array = _outline()

	var shape: CollisionPolygon2D = CollisionPolygon2D.new()
	shape.name = "Shape"
	shape.polygon = outline
	_add(shape)

	var visual: Node2D = Node2D.new()
	visual.name = "Visual"
	_add(visual)

	_add_polygon(visual, _transformed(outline, Vector2(1.14, 1.14), Vector2(5, 9)), Color(0, 0, 0, 0.16))
	_add_polygon(visual, _transformed(outline, Vector2(1.06, 1.06), Vector2(3, 5)), Color(0, 0, 0, 0.24))
	if kind == Kind.PILLAR:
		var pillar: Sprite2D = Sprite2D.new()
		pillar.texture = preload("res://assets/sprites/pillar.png")
		pillar.position = Vector2(0, -size.y * 0.28)
		var fit: float = maxf(size.x, size.y) / 80.0
		pillar.scale = Vector2(fit, fit)
		visual.add_child(pillar)
		return
	_add_polygon(visual, outline, BODY_COLOR)
	var inset: Vector2 = Vector2(maxf(size.x - 16.0, 4.0) / size.x, maxf(size.y - 16.0, 4.0) / size.y)
	_add_polygon(visual, _transformed(outline, inset, Vector2.ZERO), TOP_COLOR)
	_add_line(visual, outline, Color(accent.r, accent.g, accent.b, 0.16), 8.0, true)
	_add_line(visual, outline, accent, 2.5, true)
	_add_details(visual)


func _outline() -> PackedVector2Array:
	var half: Vector2 = size * 0.5
	var points: PackedVector2Array = PackedVector2Array()
	match kind:
		Kind.PILLAR:
			for i: int in PILLAR_SEGMENTS:
				var angle: float = TAU * float(i) / float(PILLAR_SEGMENTS)
				points.append(Vector2(cos(angle) * half.x, sin(angle) * half.y))
		Kind.OCTAGON:
			var cut: float = minf(half.x, half.y) * 0.45
			points = PackedVector2Array([
				Vector2(-half.x + cut, -half.y), Vector2(half.x - cut, -half.y),
				Vector2(half.x, -half.y + cut), Vector2(half.x, half.y - cut),
				Vector2(half.x - cut, half.y), Vector2(-half.x + cut, half.y),
				Vector2(-half.x, half.y - cut), Vector2(-half.x, -half.y + cut),
			])
		Kind.CONSOLE:
			var cut: float = minf(10.0, minf(half.x, half.y) * 0.5)
			points = PackedVector2Array([
				Vector2(-half.x + cut, -half.y), Vector2(half.x - cut, -half.y),
				Vector2(half.x, -half.y + cut), Vector2(half.x, half.y - cut),
				Vector2(half.x - cut, half.y), Vector2(-half.x + cut, half.y),
				Vector2(-half.x, half.y - cut), Vector2(-half.x, -half.y + cut),
			])
	return points


func _add_details(visual: Node2D) -> void:
	var half: Vector2 = size * 0.5
	var faint: Color = Color(accent.r, accent.g, accent.b, 0.5)
	match kind:
		Kind.PILLAR:
			var ring: PackedVector2Array = PackedVector2Array()
			for i: int in PILLAR_SEGMENTS:
				var angle: float = TAU * float(i) / float(PILLAR_SEGMENTS)
				ring.append(Vector2(cos(angle), sin(angle)) * minf(half.x, half.y) * 0.45)
			_add_line(visual, ring, faint, 2.0, true)
		Kind.OCTAGON:
			var r: float = minf(half.x, half.y) * 0.4
			_add_line(visual, PackedVector2Array([Vector2(-r, 0), Vector2(r, 0)]), faint, 2.0, false)
			_add_line(visual, PackedVector2Array([Vector2(0, -r), Vector2(0, r)]), faint, 2.0, false)
		Kind.CONSOLE:
			var top: float = -half.y + 11.0
			var screen: PackedVector2Array = PackedVector2Array([
				Vector2(-half.x + 14, top), Vector2(half.x - 14, top),
				Vector2(half.x - 14, top + 10), Vector2(-half.x + 14, top + 10),
			])
			_add_polygon(visual, screen, Color(accent.r, accent.g, accent.b, 0.3))
			_add_line(visual, screen, faint, 1.5, true)
			var knob_y: float = half.y - 13.0
			for i: int in 3:
				_add_line(visual, PackedVector2Array([Vector2(-half.x + 18 + i * 12, knob_y), Vector2(-half.x + 22 + i * 12, knob_y)]), Color(1.0, 0.25, 0.7, 0.9), 4.0, false)


func _add(node: Node) -> void:
	add_child(node)
	_generated.append(node)


func _add_polygon(parent: Node2D, points: PackedVector2Array, color: Color) -> void:
	var poly: Polygon2D = Polygon2D.new()
	poly.polygon = points
	poly.color = color
	parent.add_child(poly)


func _add_line(parent: Node2D, points: PackedVector2Array, color: Color, width: float, closed: bool) -> void:
	var line: Line2D = Line2D.new()
	line.points = points
	line.closed = closed
	line.width = width
	line.default_color = color
	line.joint_mode = Line2D.LINE_JOINT_ROUND
	parent.add_child(line)


func _transformed(points: PackedVector2Array, scale_factor: Vector2, offset: Vector2) -> PackedVector2Array:
	var result: PackedVector2Array = PackedVector2Array()
	for point: Vector2 in points:
		result.append(point * scale_factor + offset)
	return result
