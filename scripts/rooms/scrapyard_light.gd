class_name ScrapyardLight
extends RefCounted
## Shared Floor 1 light and shadow rules. Light comes from the upper left, so every
## shadow falls down and to the right by the same offset, colour, and strength.
## Room lights light the floor, walls, and props. Enemy glow is its own light.

const SHADOW_OFFSET: Vector2 = Vector2(12, 14)
const SHADOW_COLOR: Color = Color(0.0, 0.0, 0.0, 0.46)
const AMBIENT: Color = Color(0.84, 0.78, 0.70, 1)
const LAMP_COLOR: Color = Color(1.0, 0.58, 0.22, 1)
const SUN_COLOR: Color = Color(1.0, 0.84, 0.62, 1)
const STRIP_COLOR: Color = Color(1.0, 0.48, 0.16, 1)
const LIT_FACE: Color = Color(1.08, 1.02, 0.94, 1)
const SHADE_FACE: Color = Color(0.70, 0.66, 0.62, 1)
const MID_FACE: Color = Color(0.88, 0.84, 0.78, 1)


static func apply_room_lights(room: Room, light_texture: Texture2D) -> void:
	var lights: Node2D = room.get_node("Lights")
	var ambient: CanvasModulate = CanvasModulate.new()
	ambient.color = AMBIENT
	lights.add_child(ambient)

	var sun: DirectionalLight2D = DirectionalLight2D.new()
	sun.name = "Sun"
	sun.color = SUN_COLOR
	sun.energy = 1.18
	sun.height = 0.58
	# Godot 2D directional lights shine along +Y at rotation 0. This aims them
	# from the upper left toward the lower right.
	sun.rotation = deg_to_rad(135.0)
	sun.shadow_enabled = true
	sun.shadow_color = Color(0.0, 0.0, 0.0, 0.50)
	lights.add_child(sun)

	var spots: Array[Vector2] = [
		Vector2(180, 140), Vector2(972, 140), Vector2(180, 564), Vector2(972, 564), Vector2(576, 352)
	]
	for spot: Vector2 in spots:
		var lamp: PointLight2D = PointLight2D.new()
		lamp.texture = light_texture
		lamp.position = spot
		lamp.color = LAMP_COLOR
		lamp.energy = 1.62
		lamp.texture_scale = 3.5
		lamp.shadow_enabled = true
		lamp.shadow_color = Color(0.0, 0.0, 0.0, 0.38)
		lights.add_child(lamp)

	# Orange wall strips, matching the approved scrapyard concept.
	var strips: Array[Vector2] = [
		Vector2(160, 78), Vector2(352, 78), Vector2(800, 78), Vector2(992, 78),
		Vector2(160, 626), Vector2(352, 626), Vector2(800, 626), Vector2(992, 626),
		Vector2(78, 180), Vector2(78, 524), Vector2(1074, 180), Vector2(1074, 524),
	]
	for spot: Vector2 in strips:
		var strip: PointLight2D = PointLight2D.new()
		strip.texture = light_texture
		strip.position = spot
		strip.color = STRIP_COLOR
		strip.energy = 1.35
		strip.texture_scale = 1.7
		strip.shadow_enabled = false
		lights.add_child(strip)


static func make_shadow(width: float, height: float) -> Polygon2D:
	var shadow: Polygon2D = Polygon2D.new()
	shadow.name = "Shadow"
	shadow.color = SHADOW_COLOR
	shadow.polygon = blob_polygon(width, height)
	shadow.position = SHADOW_OFFSET
	shadow.z_index = -1
	return shadow


static func blob_polygon(width: float, height: float) -> PackedVector2Array:
	var hw: float = width * 0.5
	var hh: float = height * 0.5
	return PackedVector2Array([
		Vector2(-hw, -hh * 0.15), Vector2(hw, -hh * 0.15),
		Vector2(hw * 0.88, hh), Vector2(-hw * 0.88, hh),
	])


static func apply_shadow(shadow: Polygon2D, width: float, height: float) -> void:
	if shadow == null:
		return
	shadow.color = SHADOW_COLOR
	shadow.polygon = blob_polygon(width, height)
	shadow.position = SHADOW_OFFSET
	shadow.z_index = -1


static func make_occluder(size: Vector2) -> LightOccluder2D:
	var occluder: LightOccluder2D = LightOccluder2D.new()
	occluder.name = "Occluder"
	var poly: OccluderPolygon2D = OccluderPolygon2D.new()
	var half: Vector2 = size * 0.5
	poly.polygon = PackedVector2Array([
		Vector2(-half.x, -half.y), Vector2(half.x, -half.y),
		Vector2(half.x, half.y), Vector2(-half.x, half.y),
	])
	occluder.occluder = poly
	return occluder


static func wall_modulate(facing: String) -> Color:
	match facing:
		"north", "west", "northwest":
			return LIT_FACE
		"south", "east", "southeast":
			return SHADE_FACE
		_:
			return MID_FACE


static func align_door_shadow(door: Node2D) -> void:
	var shadow: Polygon2D = door.get_node_or_null("Shadow") as Polygon2D
	if shadow == null:
		return
	shadow.rotation = -door.rotation
	shadow.position = SHADOW_OFFSET.rotated(-door.rotation)
	shadow.color = SHADOW_COLOR
	shadow.z_index = -1
