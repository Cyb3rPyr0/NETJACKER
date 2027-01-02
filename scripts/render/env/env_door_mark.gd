extends RefCounted
## Arrows on the floor in front of every plain doorway, styled to match the floor.
## Built facing the room from the foot of the wall: x along the wall, y up, z into the room.

const SHADER: Shader = preload("res://scripts/render/env/env_door_mark.gdshader")
## Per floor: the shader's style, then glow, second colour, casing and ink.
const STYLES: Dictionary = {
	"forge": [0, "ff5a10", "ffb030", "5a5654", "120e0c"],
	"undercity": [1, "ffd070", "fff4d0", "e0a040", "1c1006"],
	"clinic": [2, "20c8ff", "f0fcff", "1a78e0", "0c2a50"],
	"vault": [3, "40d8ff", "60ffb0", "1c5cc8", "060c1c"],
	"casino": [4, "ffc840", "fff4c0", "3a1030", "14060e"],
	"transit": [5, "ff8a20", "ffd070", "f0f0e8", "14161a"],
	"station": [6, "50b8ff", "ffae40", "5c6066", "121316"],
	"dojo": [7, "fff0d8", "ffb830", "e8b8a0", "1a0c0a"],
	"market": [8, "ff3aa8", "30d8ff", "2c2e3a", "120c1a"],
	"plant": [2, "35d6ff", "e8fbff", "1a4a62", "061018"],
}
const FALLBACK: Array = [6, "eef6ff", "eef6ff", "50545c", "101014"]
## Floor height of the arrows, clear of tiles and inlays.
const LIFT := 0.05
## The wall nearest the camera hides the floor just behind it.
const NEAR_REACH := 2.5
const SCALE := 0.9
const AREA := Rect2(-1.1, -0.4, 2.2, 2.7)

static var _paints: Dictionary = {}
static var _meshes: Dictionary = {}

## The hideout and its side rooms have arrows of their own painted on the floor.
## Special rooms (shop, item, boss, and so on) skip these so thin lit spokes do not run in from the doors.
static func wanted(biome: String, theme: String = "fight") -> bool:
	if theme in EnvShapes.SPECIAL:
		return false
	return not EnvPanels.Later.HOMES.has(biome)

static func build(biome: String, near: bool, place: Transform3D) -> MeshInstance3D:
	if not _paints.has(biome):
		var look: Array = STYLES.get(biome, FALLBACK)
		var paint := ShaderMaterial.new()
		paint.shader = SHADER
		paint.set_shader_parameter("style", look[0])
		var names := ["glow", "second", "casing", "ink"]
		for i in names.size():
			paint.set_shader_parameter(names[i], Color(look[i + 1]))
		_paints[biome] = paint
	if not _meshes.has(near):
		_meshes[near] = _mesh(EnvEdge.DEPTH + 0.2 + (NEAR_REACH if near else 0.0))
	var drawn := MeshInstance3D.new()
	drawn.mesh = _meshes[near]
	drawn.material_override = _paints[biome]
	drawn.transform = place
	drawn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return drawn

static func _mesh(start: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var a := AREA.position
	var b := AREA.end
	for p: Vector2 in [a, Vector2(b.x, a.y), b, a, b, Vector2(a.x, b.y)]:
		st.set_uv(p)
		st.add_vertex(Vector3(p.x * SCALE, LIFT, start + p.y * SCALE))
	return st.commit()
