extends RefCounted
## Derived PBR maps for models that have no authored textures.
## Colour stays near white so the model's own paint still shows. Normal comes from a soft height field.
## ORM packs occlusion, roughness and metal. New models that already have maps keep those maps.

const SIZE := 64

static var _colour: ImageTexture
static var _normal: ImageTexture
static var _height: ImageTexture
static var _orm_metal: ImageTexture
static var _orm_dielectric: ImageTexture
static var _orm_glow: ImageTexture

static func colour() -> ImageTexture:
	_build()
	return _colour

static func normal() -> ImageTexture:
	_build()
	return _normal

static func height() -> ImageTexture:
	_build()
	return _height

static func orm(metal: bool, glow: bool = false) -> ImageTexture:
	_build()
	if glow:
		return _orm_glow
	return _orm_metal if metal else _orm_dielectric

static func bind(material: ShaderMaterial, metal: bool, glow: bool = false) -> void:
	if material == null:
		return
	material.set_shader_parameter("pbr_maps", true)
	material.set_shader_parameter("pbr_colour", colour())
	material.set_shader_parameter("pbr_normal", normal())
	material.set_shader_parameter("pbr_orm", orm(metal, glow))
	material.set_shader_parameter("pbr_height", height())

static func bind_solid(material: StandardMaterial3D, metal: bool) -> void:
	if material.albedo_texture == null:
		material.albedo_texture = colour()
	if material.normal_texture == null:
		material.normal_enabled = true
		material.normal_texture = normal()
	if material.roughness_texture == null:
		material.roughness_texture = orm(metal)
		material.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	if material.metallic_texture == null:
		material.metallic_texture = orm(metal)
		material.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
	if material.heightmap_texture == null:
		# Stored so the surface carries height data. Displacement stays off.
		material.set_meta("pbr_height", height())

static func _build() -> void:
	if _colour != null:
		return
	var colour_img := Image.create(SIZE, SIZE, false, Image.FORMAT_RGB8)
	var height_img := Image.create(SIZE, SIZE, false, Image.FORMAT_RGB8)
	var heights := PackedFloat32Array()
	heights.resize(SIZE * SIZE)
	for y in SIZE:
		for x in SIZE:
			var h := _height_at(x, y)
			heights[y * SIZE + x] = h
			var c := 0.92 + 0.08 * h
			colour_img.set_pixel(x, y, Color(c, c, c))
			height_img.set_pixel(x, y, Color(h, h, h))
	var normal_img := Image.create(SIZE, SIZE, false, Image.FORMAT_RGB8)
	for y in SIZE:
		for x in SIZE:
			var xl := heights[y * SIZE + posmod(x - 1, SIZE)]
			var xr := heights[y * SIZE + posmod(x + 1, SIZE)]
			var yu := heights[posmod(y - 1, SIZE) * SIZE + x]
			var yd := heights[posmod(y + 1, SIZE) * SIZE + x]
			var n := Vector3(xl - xr, yu - yd, 0.35).normalized()
			normal_img.set_pixel(x, y, Color(n.x * 0.5 + 0.5, n.y * 0.5 + 0.5, n.z * 0.5 + 0.5))
	_colour = ImageTexture.create_from_image(colour_img)
	_normal = ImageTexture.create_from_image(normal_img)
	_height = ImageTexture.create_from_image(height_img)
	_orm_metal = _orm_image(0.48, 0.72)
	_orm_dielectric = _orm_image(0.58, 0.08)
	_orm_glow = _orm_image(0.24, 0.06)

static func _orm_image(rough: float, metal: float) -> ImageTexture:
	var img := Image.create(SIZE, SIZE, false, Image.FORMAT_RGB8)
	for y in SIZE:
		for x in SIZE:
			var h := _height_at(x, y)
			var r := clampf(rough + (h - 0.5) * 0.08, 0.05, 1.0)
			img.set_pixel(x, y, Color(1.0, r, metal))
	return ImageTexture.create_from_image(img)

static func _height_at(x: int, y: int) -> float:
	var n := sin(float(x) * 0.37 + float(y) * 0.19) * 0.5 + 0.5
	n = n * 0.65 + (sin(float(x) * 0.91 - float(y) * 0.53) * 0.5 + 0.5) * 0.35
	return clampf(n, 0.0, 1.0)
