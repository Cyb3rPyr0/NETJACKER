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

## Dark grey palette of the room panels and props. Lamps and marks are enemy orange.
const GREYS: Dictionary = {
	"polymer": ["0e0e0e", "181818", "242424", "323232"],
	"gun": ["121212", "202020", "303030", "444444"],
	"gunlight": ["1e1e1e", "303030", "444444", "5c5c5c"],
	"metal": ["161616", "242424", "343434", "484848"],
	"dark": ["080808", "0e0e0e", "161616", "202020"],
	"ink": ["030303", "030303", "030303", "030303"],
	"black": ["030303", "060606", "090909", "0c0c0c"],
	"orange": ["fba21c", "fba21c", "fba21c", "fba21c"],
	"water": ["07140e", "0c2218", "123024", "1a4030"],
	"wood": ["3a2414", "5a3a20", "7a5230", "9a6c40"],
	"wooddark": ["24160c", "3a2414", "52341c", "6a4628"],
	"woodlight": ["6a4a2c", "8a6440", "a88054", "c09868"],
	"toxic": ["143010", "1e4a16", "2c6a1e", "3c8a28"],
	"toxiclight": ["3c8a28", "58b034", "74d048", "96e868"],
}
## Materials that shine by themselves: no ink line and no tint.
const LIT: Array[String] = ["cyan", "orange", "amber", "violet", "ice", "olive", "red", "green", "lime", "magenta", "teal", "yellow", "pink", "blue"]

## Lit chip colours that would wash out at full strength.
const SOFT: Array[String] = ["amber", "violet", "ice", "olive", "red", "green", "lime", "magenta", "teal", "yellow", "pink", "blue"]

static var _singles: Dictionary = {}
static var _marked: Shader = null

## Paints every mesh under `root`. Returns the materials that may be tinted.
static func paint(root: Node3D, brighten: float = 1.0, outline_width: float = 0.009, tones: Dictionary = TONES) -> Array[ShaderMaterial]:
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
				var material: ShaderMaterial = _material(key, brighten, tones)
				made[key] = material
				if not key in LIT:
					material.next_pass = outline
					tinted.append(material)
			mesh.set_surface_override_material(i, made[key])
	return tinted

## Lets the dodge trail find the player on screen: it never draws over a marked mesh.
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

static func _material(key: String, brighten: float, palette: Dictionary) -> ShaderMaterial:
	var tones: Array = palette.get(key, palette.values()[0])
	var names: Array[String] = ["step_dark", "step_mid", "step_light", "step_high"]
	var material := ShaderMaterial.new()
	material.shader = TOON
	for i in names.size():
		var tone := Color(str(tones[i]))
		if not key in LIT:
			tone = Color(tone.r * brighten, tone.g * brighten, tone.b * brighten)
		material.set_shader_parameter(names[i], tone)
	if key in LIT:
		material.set_shader_parameter("self_light", 1.0 if key in SOFT else 1.6)
	return material

## One paint with its ink line, shared between everything that asks for the same one.
static func single(key: String, brighten: float, outline_width: float, palette: Dictionary) -> ShaderMaterial:
	var id: String = "%s %.2f %.3f" % [key, brighten, outline_width]
	if not _singles.has(id):
		var material: ShaderMaterial = _material(key, brighten, palette)
		if not key in LIT:
			var outline := ShaderMaterial.new()
			outline.shader = OUTLINE
			outline.set_shader_parameter("width", outline_width)
			material.next_pass = outline
		_singles[id] = material
	return _singles[id]
