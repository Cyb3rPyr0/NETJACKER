extends Node3D
## Plinth with a shop offer or an item-room choice floating over it.

const Look := preload("res://scripts/render/test_item_look.gd")
const Pickups := preload("res://scripts/render/test_pickup_models.gd")
const Glow := preload("res://scripts/render/pickup_glow.gd")
const Outline := preload("res://scripts/render/interact_outline.gd")
const Parts := preload("res://scripts/render/robot/robot_parts.gd")
## Height of the floating item, in metres. The plinth is 1.4 tall.
const ITEM_HEIGHT: float = 2.05

const Art := preload("res://scripts/render/hud/hud_art.gd")
const SHORT := Color(1.0, 0.38, 0.36)

var label_text: String = ""
var sold: bool = false
## Set before setup. Picks the trim colour.
var biome: String = "forge"

var _item: Node3D
var _glow: MeshInstance3D
var _glow_lift: float = 0.0
var _bob: float = 0.0
var _lift := Node3D.new()
var _price := -1
var _tag: Label3D

## Shows what the offer costs in front of the plinth. `hearts` prices it in health.
func set_price(cost: int, hearts: bool = false) -> void:
	var tag := Node3D.new()
	tag.position = Vector3(0, 0.75, 0.9)
	# Face the fixed game camera.
	tag.rotation.x = -atan2(12.85, 12.0)
	_lift.add_child(tag)
	var back := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(1.25, 0.56)
	back.mesh = quad
	var ink := StandardMaterial3D.new()
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ink.no_depth_test = true
	ink.albedo_color = Color(Art.INK, 0.8)
	back.material_override = ink
	back.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tag.add_child(back)
	var icon := Sprite3D.new()
	icon.texture = Art.HEARTS[2] if hearts else Art.SCRAP
	icon.pixel_size = 0.42 / maxf(icon.texture.get_width(), icon.texture.get_height())
	icon.no_depth_test = true
	icon.render_priority = 1
	icon.position = Vector3(-0.32, 0, 0.01)
	tag.add_child(icon)
	_tag = Label3D.new()
	_tag.text = str(cost)
	_tag.font = Art.FONT_BOLD
	_tag.font_size = 64
	_tag.outline_size = 12
	_tag.outline_modulate = Art.INK
	_tag.pixel_size = 0.0068
	_tag.no_depth_test = true
	_tag.render_priority = 2
	_tag.outline_render_priority = 1
	_tag.position = Vector3(0.2, 0, 0.01)
	tag.add_child(_tag)
	if hearts:
		_tag.modulate = Art.PINK
	else:
		_price = cost
		_afford(9999 if Run.test_mode else Run.scrap)

func _afford(scrap: int) -> void:
	_tag.modulate = Art.GOLD if scrap >= _price else SHORT

func setup(kind: String, text: String, weapon_id: String = "") -> void:
	label_text = text
	add_child(_lift)
	_lift.add_child(Pickups.plinth(biome))
	_item = Look.build(kind, weapon_id)
	# The stand bobs its item already.
	for part in _item.get_children():
		if part.get("bobs") != null:
			part.set("bobs", false)
	_item.position = Vector3(0, ITEM_HEIGHT, 0)
	_lift.add_child(_item)
	var glow_kind: String = kind
	if Parts.slot_of(weapon_id) != "":
		glow_kind = "part"
	elif ResourceLoader.exists("res://data/cybernetics/%s.tres" % weapon_id):
		glow_kind = "cyber"
	elif kind in ["chip", "cyber"]:
		glow_kind = "chip"
	_glow = Glow.new(glow_kind, _item, weapon_id)
	_lift.add_child(_glow)
	_glow_lift = _glow.position.y - ITEM_HEIGHT
	_bob = randf() * TAU

func _process(delta: float) -> void:
	if _item == null:
		return
	_bob += delta * 2.4
	if _price >= 0:
		_afford(9999 if Run.test_mode else Run.scrap)
	_item.position.y = ITEM_HEIGHT + sin(_bob) * 0.05
	if _glow != null:
		_glow.position.y = _item.position.y + _glow_lift
		_glow.scale.y = maxf(_glow.position.y - Glow.ABOVE_FLOOR, 0.01)

## Sends the pedestal down its hatch. The item that was taken vanishes; the other goes down too.
func lower(hatch: Node3D, taken: bool, delay: float) -> void:
	sold = true
	set_process(false)
	if _tag != null:
		(_tag.get_parent() as Node3D).visible = false
	var kept: Node3D = _item
	if taken:
		_item.visible = false
		if _glow != null:
			_glow.visible = false
		kept = null
	hatch.lower(_lift, kept, delay, taken)

func mark_sold() -> void:
	sold = true
	visible = false


## Glowing rim while the player is close enough to use this stand.
func set_ready(on: bool) -> void:
	if _item != null:
		Outline.set_on(_item, on)
