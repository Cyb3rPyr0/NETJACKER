class_name EnvLights
extends RefCounted
## One real light in front of every long lamp in the walls and the floor. The room between them stays dark.

const Graphics := preload("res://scripts/autoload/graphics.gd")
const WALL := {"energy": 2.0, "reach": 5.6}
const DOOR := {"energy": 1.5, "reach": 4.2}
const FLOOR := {"energy": 1.1, "reach": 3.4}
## Lamp paint and the light it throws, for each kind of room.
const COLOURS: Dictionary = {
	"fight": [Color("fba21c"), Color(1.0, 0.68, 0.36)],
	"lounge": [Color("fba21c"), Color(1.0, 0.62, 0.32)],
	"shop": [Color("ffd45a"), Color(1.0, 0.84, 0.5)],
	"item": [Color("35d6ff"), Color(0.4, 0.82, 1.0)],
	"boss": [Color("ff3a2a"), Color(1.0, 0.36, 0.26)],
	"cache": [Color("4dff88"), Color(0.72, 1.0, 0.8)],
	"undercity": [Color("c4a15a"), Color(0.86, 0.7, 0.4)],
	"clinic": [Color("35d6ff"), Color(0.45, 0.85, 1.0)],
	"vault": [Color("35d6ff"), Color(0.35, 0.7, 1.0)],
}

## `lamps` holds {at, kind} for every lit piece, and `theme` when it does not match the room.
static func build(parent: Node3D, lamps: Array[Dictionary], theme: String) -> void:
	var root := Node3D.new()
	root.name = "EnvLights"
	parent.add_child(root)
	for lamp in lamps:
		var kind: Dictionary = lamp.kind
		var light := OmniLight3D.new()
		light.position = lamp.at
		light.light_color = COLOURS[lamp.theme if lamp.get("theme", "") != "" else theme][1]
		light.light_energy = kind.energy
		light.omni_range = kind.reach
		light.shadow_enabled = false
		root.add_child(light)
		if lamp.has("colour"):
			light.light_color = lamp.colour
		elif theme == "undercity" and lamp.at.y > 1.4:
			light.light_color = Color(1.0, 0.58, 0.24)
			light.light_energy = 4.2
			light.omni_range = 8.5
			_sconce(root, lamp.at)
	Graphics.follow(root, Graphics.LIGHTS_GROUP)
	var world := root.get_viewport().get_world_3d()
	if world != null and world.environment != null:
		if theme == "undercity":
			world.environment.ambient_light_energy = 0.42
			world.environment.ambient_light_color = Color(0.18, 0.12, 0.07)
		else:
			world.environment.ambient_light_energy = 0.7
			world.environment.ambient_light_color = Color(0.28, 0.26, 0.3)
	var key := parent.get_node_or_null("KeyLight") as DirectionalLight3D
	if key != null:
		key.light_energy = 0.08 if theme == "undercity" else 0.54
	var fill := parent.get_node_or_null("FillLight") as OmniLight3D
	if fill != null:
		fill.light_energy = 0.15 if theme == "undercity" else 2.1
		if theme != "undercity":
			fill.light_color = Color(1.0, 0.72, 0.42)

const FLAME: Shader = preload("res://scripts/render/env/env_flame.gdshader")
static var _flame_mesh: ArrayMesh

## Two crossed cards, wide at the bottom and pointed at the top.
static func _flame_cards() -> ArrayMesh:
	if _flame_mesh != null:
		return _flame_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for turn in [0.0, PI * 0.5]:
		var basis := Basis(Vector3.UP, turn)
		var rows: Array = [[-0.05, 0.16], [0.18, 0.20], [0.42, 0.12], [0.62, 0.02]]
		for i in rows.size() - 1:
			var y0: float = rows[i][0]
			var y1: float = rows[i + 1][0]
			var w0: float = rows[i][1]
			var w1: float = rows[i + 1][1]
			var v0 := (y0 + 0.05) / 0.67
			var v1 := (y1 + 0.05) / 0.67
			var a: Vector3 = basis * Vector3(-w0, y0, 0.0)
			var b: Vector3 = basis * Vector3(w0, y0, 0.0)
			var c: Vector3 = basis * Vector3(w1, y1, 0.0)
			var d: Vector3 = basis * Vector3(-w1, y1, 0.0)
			for point in [[a, Vector2(0, v0)], [b, Vector2(1, v0)], [c, Vector2(1, v1)], [a, Vector2(0, v0)], [c, Vector2(1, v1)], [d, Vector2(0, v1)]]:
				st.set_uv(point[1])
				st.set_normal(Vector3.UP)
				st.add_vertex(point[0])
	_flame_mesh = st.commit()
	return _flame_mesh

static func _sconce(root: Node3D, at: Vector3) -> void:
	var packed: PackedScene = load("res://assets/models/props/torch-sconce.glb")
	var model: Node3D = packed.instantiate() as Node3D
	# The cone in the model is only a marker. The real flame is the animated cards.
	var marker := model.find_child("flame", true, false) as MeshInstance3D
	if marker != null:
		marker.visible = false
	EnvBiome._panel_paint(model)
	model.position = at
	# The bracket was built pointing toward local -Z after the Y-up export.
	var flat := Vector3(at.x, 0.0, at.z)
	if flat.length() > 0.1:
		model.rotation.y = atan2(flat.x, flat.z)
	model.scale = Vector3.ONE * 1.45
	flame(model, Vector3.ZERO, 1.0, at)
	root.add_child(model)

## Animated fire, as in a sconce or a brazier.
static func flame(parent: Node3D, at: Vector3, size: float = 1.0, seed_at: Vector3 = Vector3.INF) -> void:
	if seed_at == Vector3.INF:
		seed_at = at
	var fire := MeshInstance3D.new()
	fire.name = "flame"
	fire.mesh = _flame_cards()
	fire.position = at
	fire.scale = Vector3.ONE * size
	var paint := ShaderMaterial.new()
	paint.shader = FLAME
	paint.set_shader_parameter("seed", seed_at.x * 0.7 + seed_at.z * 1.3)
	fire.material_override = paint
	fire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(fire)
