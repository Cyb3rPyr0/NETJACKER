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
## Set before setup. A malware pedestal uses a different shell and a heart cost.
var malware: bool = false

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
	_tag.text = "-1" if cost < 0 else str(cost)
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
	if malware:
		_mark_malware()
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


## Cracked dark shell, magenta ribs and a warning ring so malware reads apart from a normal stand.
func _mark_malware() -> void:
	var shell := _lift.get_child(0) as Node3D
	if shell != null:
		shell.scale = Vector3(1.08, 0.92, 1.08)
	var ink := StandardMaterial3D.new()
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.albedo_color = Color(0.08, 0.02, 0.08)
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(1.0, 0.18, 0.55)
	glow.emission_enabled = true
	glow.emission = Color(1.0, 0.16, 0.5)
	glow.emission_energy_multiplier = 2.4
	for i in 4:
		var rib := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.08, 1.05, 0.12)
		rib.mesh = box
		rib.material_override = glow
		rib.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var yaw := float(i) * TAU * 0.25 + 0.4
		rib.position = Vector3(cos(yaw) * 0.28, 0.72, sin(yaw) * 0.28)
		rib.rotation.y = -yaw
		_lift.add_child(rib)
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.42
	torus.outer_radius = 0.52
	ring.mesh = torus
	ring.material_override = glow
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.position = Vector3(0, 0.06, 0)
	_lift.add_child(ring)
	var cap := MeshInstance3D.new()
	var plate := BoxMesh.new()
	plate.size = Vector3(0.7, 0.06, 0.7)
	cap.mesh = plate
	cap.material_override = ink
	cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cap.position = Vector3(0, 1.38, 0)
	_lift.add_child(cap)
	var spike := MeshInstance3D.new()
	var prism := PrismMesh.new()
	prism.size = Vector3(0.22, 0.34, 0.22)
	spike.mesh = prism
	spike.material_override = glow
	spike.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	spike.position = Vector3(0, 1.56, 0)
	_lift.add_child(spike)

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
