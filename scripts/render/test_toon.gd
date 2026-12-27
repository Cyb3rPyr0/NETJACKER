extends Object
## Flat four-step colours and ink outline shared by the player and held weapons.

const TOON: Shader = preload("res://scripts/render/test_player_toon.gdshader")
const OUTLINE: Shader = preload("res://scripts/render/test_player_outline.gdshader")
const DRAW_LAYER: int = 2

## Dark, mid, light and highlight per material name, from the approved player sheet.
const TONES: Dictionary = {
	"coat": ["11101d", "1a1728", "231e31", "2b273c"],
	"lining": ["160d1e", "211226", "2b182f", "321d36"],
	"trim": ["241429", "321c34", "3c233d", "462a46"],
	"inner": ["030308", "06060c", "0a0a12", "0d0d17"],
	"shirt": ["0e0d18", "161422", "1e1a2b", "262135"],
	"trouser": ["0f0e19", "171524", "1f1b2d", "282337"],
	"leather": ["100f1b", "191727", "231f33", "2e2940"],
	"sole": ["090911", "0e0e19", "151422", "1e1b2d"],
	"glove": ["100f1b", "181625", "211d30", "2b263c"],
	"metal": ["161522", "232031", "302c41", "423d55"],
	"mask": ["756b88", "a69eb6", "d0cbde", "e0dceb"],
	"maskline": ["554d66", "554d66", "554d66", "554d66"],
	"pin": ["756b88", "968ca5", "beb6cc", "d7d2e2"],
	"ink": ["030308", "030308", "030308", "030308"],
	"black": ["030308", "05050b", "08080f", "0b0b13"],
	"cyan": ["1fb8da", "1fb8da", "1fb8da", "1fb8da"],
	"gun": ["111118", "1e1e28", "2c2c38", "3e3e4c"],
	"gunlight": ["1c1c25", "2d2d39", "3f3f4d", "565665"],
	"polymer": ["100f1b", "191727", "231f33", "2e2940"],
	"dark": ["090911", "0e0e19", "151422", "1e1b2d"],
}

static var _marked: Shader = null

## Paints every mesh under `root`. Returns the materials that may be tinted.
static func paint(root: Node3D, brighten: float = 1.0, outline_width: float = 0.009) -> Array[ShaderMaterial]:
	var outline := ShaderMaterial.new()
	outline.shader = OUTLINE
	outline.set_shader_parameter("width", outline_width)
	var tinted: Array[ShaderMaterial] = []
	var made: Dictionary = {}
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		mesh.layers = DRAW_LAYER
		for i in mesh.mesh.get_surface_count():
			var key: String = mesh.mesh.surface_get_material(i).resource_name
			if not made.has(key):
				var material: ShaderMaterial = _material(key, brighten)
				made[key] = material
				if key != "cyan":
					material.next_pass = outline
					tinted.append(material)
			mesh.set_surface_override_material(i, made[key])
	return tinted

## Lets the glow and the dodge trail find the player on screen: they never draw over a marked mesh.
static func mark(root: Node3D) -> void:
	if _marked == null:
		_marked = Shader.new()
		_marked.code = TOON.code.replace("shader_type spatial;", "shader_type spatial;\nstencil_mode write, compare_always, 255;")
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		for i in mesh.get_surface_override_material_count():
			var material := mesh.get_surface_override_material(i) as ShaderMaterial
			if material != null and material.shader == TOON:
				material.shader = _marked

static func _material(key: String, brighten: float) -> ShaderMaterial:
	var tones: Array = TONES.get(key, TONES["coat"])
	var names: Array[String] = ["step_dark", "step_mid", "step_light", "step_high"]
	var material := ShaderMaterial.new()
	material.shader = TOON
	for i in names.size():
		var tone := Color(str(tones[i]))
		if key != "cyan":
			tone = Color(tone.r * brighten, tone.g * brighten, tone.b * brighten)
		material.set_shader_parameter(names[i], tone)
	if key == "cyan":
		material.set_shader_parameter("self_light", 1.6)
	return material
