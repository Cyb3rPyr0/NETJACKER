extends RefCounted
## A lit outline around every plain doorway, so it stands out from the wall on any floor.
## Built facing the room from the foot of the wall: x along the wall, y up, z into the room.

const SHADER: Shader = preload("res://scripts/render/env/env_door_mark.gdshader")
## Colour per floor, chosen to stand apart from its walls. New floors fall back to FALLBACK.
const COLOURS: Dictionary = {
	"forge": "e8f4ff", "undercity": "ffe2a0", "clinic": "1f7bff", "vault": "e8f4ff",
	"casino": "fff0d0", "transit": "ff8a3c", "station": "4fa8ff", "dojo": "ffe9c4", "market": "7dff9a", "hub": "ffd45a", "archive": "e8f0ff", "armoury": "e8f4ff",
}
const FALLBACK := "eef6ff"
const HALF := EnvPanels.DOOR_OPENING * 0.5
const TOP := EnvPanels.DOOR_HEIGHT
const LINE := 0.09
const RIM := 0.05
## Floor height of the marks, clear of tiles and inlays.
const LIFT := 0.05

static var _meshes: Dictionary = {}

## One paint for the open doors of a room and one for the shut ones.
static func paints(biome: String) -> Array[ShaderMaterial]:
	var out: Array[ShaderMaterial] = []
	for open in [1.0, 0.0]:
		var paint := ShaderMaterial.new()
		paint.shader = SHADER
		paint.set_shader_parameter("glow", Color(COLOURS.get(biome, FALLBACK)))
		paint.set_shader_parameter("open", open)
		out.append(paint)
	return out

## `near` is for the wall nearest the camera, which hides the floor just behind it.
static func build(biome: String, style: String, near: bool, place: Transform3D, paint: ShaderMaterial) -> MeshInstance3D:
	var key := "%s %s %s" % [biome, style, near]
	if not _meshes.has(key):
		_meshes[key] = _mesh(style, 1.9 if near else 0.0)
	var drawn := MeshInstance3D.new()
	drawn.mesh = _meshes[key]
	drawn.material_override = paint
	drawn.transform = place
	drawn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return drawn

static func _mesh(style: String, reach: float) -> ArrayMesh:
	var wall := EnvPanels.door_wall_mesh(style, style == "a")
	var box := wall.get_aabb()
	var back := -EnvPanels.WALL_THICK
	# Stands just proud of whatever trim this floor's doorway has.
	var front := clampf(box.end.z - EnvPanels.WALL_THICK * 0.5, 0.04, 0.24) + 0.03
	var cap := maxf(box.end.y, EnvPanels.WALL_HEIGHT) + 0.01
	var sill := maxf(EnvPanels.edge_mesh("door").get_aabb().end.y - EnvPanels.FLOOR_DROP, 0.0) + 0.02
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var x := HALF + LINE * 0.5 + 0.03
	var wide := (x + LINE * 0.5) * 2.0
	var y := TOP + LINE * 0.5 + 0.03
	var depth := front + 0.02
	# Dark backing, so the line reads on pale walls too.
	for side in [-1.0, 1.0]:
		_box(st, Vector3(side * x, (y + RIM) * 0.5, depth * 0.5 - 0.03), Vector3(LINE + RIM * 2.0, y + RIM, depth), 0.0)
		_box(st, Vector3(side * x, y * 0.5, depth * 0.5 - 0.01), Vector3(LINE, y, depth), 1.0)
	_box(st, Vector3(0, y, depth * 0.5 - 0.03), Vector3(wide + RIM * 2.0, LINE + RIM * 2.0, depth), 0.0)
	_box(st, Vector3(0, y, depth * 0.5 - 0.005), Vector3(wide, LINE, depth), 1.0)
	# Over the top, for doors in the wall nearest the camera.
	var span := front - back
	_box(st, Vector3(0, cap, (front + back) * 0.5), Vector3(wide + RIM * 2.0, 0.06, span + 0.06), 0.0)
	_box(st, Vector3(0, cap + 0.03, (front + back) * 0.5), Vector3(wide, 0.04, 0.14), 1.0)
	# Rails through the border and out onto the floor.
	var edge := EnvEdge.DEPTH
	for side in [-1.0, 1.0]:
		_box(st, Vector3(side * x, sill * 0.5, edge * 0.5), Vector3(LINE + RIM * 2.0, sill, edge), 0.0)
		_box(st, Vector3(side * x, sill, edge * 0.5), Vector3(LINE, 0.02, edge), 1.0)
		_flat(st, Vector2(side * x, edge), Vector2(side * x, edge + reach + 0.9), LINE + RIM * 2.0, LIFT, 0.0)
		_flat(st, Vector2(side * x, edge), Vector2(side * x, edge + reach + 0.85), LINE, LIFT + 0.008, 1.0)
	# Two arrows pointing out.
	for i in 2:
		var z := edge + reach + 0.2 + i * 0.38
		for side in [-1.0, 1.0]:
			var tip := Vector2(0, z)
			var end := Vector2(side * 0.34, z + 0.26)
			_flat(st, tip - (end - tip).normalized() * 0.05, end + (end - tip).normalized() * 0.04, 0.2, LIFT, 0.0)
			_flat(st, tip - (end - tip).normalized() * 0.03, end, 0.11, LIFT + 0.008, 1.0, true, i)
	return st.commit()

static func _box(st: SurfaceTool, at: Vector3, size: Vector3, lit: float) -> void:
	var box := BoxMesh.new()
	box.size = size
	st.set_color(Color(lit, 0, 0))
	st.set_uv(Vector2.ZERO)
	for p in box.get_faces():
		st.add_vertex(at + p)

static func _flat(st: SurfaceTool, a: Vector2, b: Vector2, width: float, y: float, lit: float, arrow: bool = false, order: int = 0) -> void:
	var n := (b - a).normalized().orthogonal() * width * 0.5
	st.set_color(Color(lit, 1.0 if arrow else 0.0, 0))
	st.set_uv(Vector2(1.0 - order, 0))
	for p: Vector2 in [a - n, b - n, b + n, a - n, b + n, a + n]:
		st.add_vertex(Vector3(p.x, y, p.y))
