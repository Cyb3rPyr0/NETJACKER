extends CanvasLayer
## Loading screen shown before each floor. Behind it, one of everything the floor uses is built
## and drawn once, so models are in memory and shaders are compiled before the first fight.

const Art := preload("res://scripts/render/hud/hud_art.gd")
const HudBar := preload("res://scripts/render/hud/hud_bar.gd")
const Sfx := preload("res://scripts/render/test_sfx.gd")
const Foe := preload("res://scripts/render/foes/foe.gd")
const FoeData := preload("res://scripts/render/foes/foe_data.gd")
const FoeFx := preload("res://scripts/render/foes/foe_fx.gd")
const Zone := preload("res://scripts/render/foes/foe_zone.gd")
const FoeShot := preload("res://scripts/render/foes/foe_shot.gd")
const BreakFx := preload("res://scripts/render/test_break_fx.gd")
const DeathFx := preload("res://scripts/render/test_death_fx.gd")
const ShotFx := preload("res://scripts/render/test_shot_fx.gd")
const Props := preload("res://scripts/render/test_prop_models.gd")
const Batch := preload("res://scripts/render/env/env_batch.gd")
const Pickups := preload("res://scripts/render/test_pickup_models.gd")
const Weapons := preload("res://scripts/render/test_weapon_models.gd")
const Look := preload("res://scripts/render/test_item_look.gd")
const Merchant := preload("res://scripts/render/test_merchant.gd")
const Hatch := preload("res://scripts/render/test_hatch.gd")
const Stand := preload("res://scripts/render/test_stand.gd")
const Portal := preload("res://scripts/render/test_portal.gd")
const Slash := preload("res://scripts/render/test_slash.gd")
const Pulse := preload("res://scripts/render/test_pulse.gd")
const Slick := preload("res://scripts/render/test_slick.gd")
const BOLT: PackedScene = preload("res://scenes/render/test_projectile.tscn")
const OLD_SHOT: PackedScene = preload("res://scenes/render/test_enemy_shot.tscn")
const OLD: Dictionary = {
	"spider": preload("res://scenes/render/test_spider.tscn"),
	"drone": preload("res://scenes/render/test_drone.tscn"),
	"laser": preload("res://scenes/render/test_laser.tscn"),
}
## Milliseconds of work between redraws of the bar.
const SLICE := 60

## Floors already warmed this session. Shared effects are warmed once.
static var _warmed: Dictionary = {}
## One of each built-in material, kept so its compiled shader is not thrown away.
static var _kept: Dictionary = {}

var busy := false
var _cover: ColorRect
var _title: Label
var _step: Label
var _bar: HudBar
var _stage: Stage
var _slice := 0

## Stands in for the room, so nothing warmed here touches the run.
class Stage extends Node3D:
	var debris: Node3D
	func debris_holder() -> Node3D:
		return debris
	func debris_fits(_at: Vector3) -> bool:
		return true
	func debris_inside(_at: Vector3) -> bool:
		return true

func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_cover = ColorRect.new()
	_cover.color = Art.SHADE
	_cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cover.draw.connect(func() -> void:
		var s := _cover.size
		Art.slab(_cover, Rect2(s.x * 0.5 - 420, 0, 520, s.y), Color(Art.PINK, 0.07), 0.0, 260)
		Art.slab(_cover, Rect2(s.x * 0.5 - 120, 0, 300, s.y), Color(Art.CYAN, 0.05), 0.0, 260)
		Art.brackets(_cover, Rect2(Vector2.ZERO, s).grow(-22), 34, Color(Art.CYAN, 0.6), 3.0)
		Art.slashes(_cover, Vector2(s.x - 150, s.y - 56), 16, 6, Art.PINK))
	add_child(_cover)
	var logo := Art.icon(Art.LOGO, 0)
	logo.position = Vector2(40, 36)
	logo.size = Vector2(240, 98)
	_cover.add_child(logo)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BOTH
	box.custom_minimum_size = Vector2(560, 0)
	box.add_theme_constant_override("separation", 16)
	_cover.add_child(box)
	_title = _label(box, Art.FONT_SLANT, 64, Art.PALE)
	Art.shadow(_title, 5.0)
	_bar = HudBar.new(560.0, 20.0)
	_bar.cells = 20
	_bar.fill = "pink"
	box.add_child(_bar)
	_step = _label(box, Art.FONT_BOLD, 18, Art.CYAN)
	visible = false

func _label(box: Control, font: Font, size: int, colour: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", colour)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(l)
	return l

func _input(event: InputEvent) -> void:
	# Fingers still reach the touch controls, so they never lose track of one.
	if busy and not (event is InputEventScreenTouch or event is InputEventScreenDrag):
		get_viewport().set_input_as_handled()

## `rooms` are callables that each build one sample room and return {at, props}.
## `enter` builds the real first room.
func run(room: Node3D, biome: String, title: String, rooms: Array[Callable], enter: Callable) -> void:
	busy = true
	_title.text = title.to_upper()
	_cover.modulate.a = 1.0
	visible = true
	Sfx.muted = true
	await _show(0.05, "LOADING")
	var first := not _warmed.has("")
	if not _warmed.has(biome):
		var kinds: Dictionary = {}
		var at := Vector3.ZERO
		for i in rooms.size():
			await _show(0.1 + 0.4 * i / rooms.size(), "BUILDING ROOMS")
			var built: Dictionary = rooms[i].call()
			at = built.at
			for k in built.props:
				kinds[k] = true
			await _drawn()
		await _show(0.5, "LOADING PROPS")
		_open(room, at)
		var n := 0
		for k: String in kinds:
			if not Props.has(k):
				continue
			var model := Props.build(k)
			_put(model, _spot(n))
			Batch.cheap_shadow(model)
			n += 1
			await _rest()
		for k: String in kinds.keys().slice(0, 1):
			BreakFx.spawn(_stage, k, _spot(0), 0.0, Vector3.BACK)
		await _drawn()
		_close()
		await _show(0.6, "LOADING ENEMIES")
		_open(room, at)
		var foes := _roster(biome)
		var blown := false
		for i in foes.size():
			var id: String = foes[i]
			var foe: Node3D = (OLD[id] as PackedScene).instantiate() if OLD.has(id) else Foe.make(id)
			_put(foe, _spot(i))
			_still(foe)
			_reveal(foe)
			var rig = foe.get("_rig")
			if rig != null and rig.get("_parts") != null and rig._parts.has("hull"):
				DeathFx._tear((rig._parts["hull"] as MeshInstance3D).mesh)
			if not blown and not OLD.has(id):
				blown = true
				foe.label("READY")
				await _drawn()
				DeathFx.blow(_stage, foe)
				var fx: Node = _stage.get_child(_stage.get_child_count() - 1)
				fx._process(0.12)
			await _show(0.6 + 0.2 * (i + 1) / foes.size(), "LOADING ENEMIES")
		if OLD.keys().any(func(k: String) -> bool: return foes.has(k)):
			_still(_put(OLD_SHOT.instantiate(), Vector3(0, 1, 0)))
		_attacks()
		await _drawn()
		_close()
		await _show(0.8, "LOADING EFFECTS")
		_open(room, at)
		_offers(biome)
		if first:
			await _shared(room)
		await _drawn()
		_close()
		_warmed[biome] = true
		_warmed[""] = true
	await _show(0.95, "ENTERING")
	enter.call()
	await _show(1.0, "ENTERING")
	await _drawn()
	Sfx.muted = false
	busy = false
	var fade := create_tween()
	fade.tween_property(_cover, "modulate:a", 0.0, 0.25)
	fade.tween_callback(func() -> void: visible = busy)

func _show(share: float, text: String) -> void:
	_bar.share = share
	_step.text = text
	await get_tree().process_frame
	_slice = Time.get_ticks_msec()

func _rest() -> void:
	if Time.get_ticks_msec() - _slice > SLICE:
		await get_tree().process_frame
		_slice = Time.get_ticks_msec()

func _drawn() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	_slice = Time.get_ticks_msec()

func _open(room: Node3D, at: Vector3) -> void:
	_stage = Stage.new()
	_stage.name = "Warmup"
	room.add_child(_stage)
	_stage.global_position = at
	_stage.debris = Node3D.new()
	_stage.add_child(_stage.debris)

func _close() -> void:
	for node in _stage.find_children("*", "GeometryInstance3D", true, false):
		var g := node as GeometryInstance3D
		_keep(g.material_override)
		if g is MeshInstance3D and (g as MeshInstance3D).mesh != null:
			for i in (g as MeshInstance3D).mesh.get_surface_count():
				_keep((g as MeshInstance3D).get_active_material(i))
		elif g is GPUParticles3D:
			var p := g as GPUParticles3D
			_keep(p.process_material)
			if p.draw_pass_1 != null:
				_keep(p.draw_pass_1.surface_get_material(0))
	_stage.get_parent().remove_child(_stage)
	_stage.free()
	_stage = null

func _keep(m: Material) -> void:
	if m is BaseMaterial3D:
		var b := m as BaseMaterial3D
		var key := [b.shading_mode, b.transparency, b.cull_mode, b.emission_enabled, b.no_depth_test, b.albedo_texture != null,
			b.vertex_color_use_as_albedo, b.blend_mode, b.billboard_mode, b.disable_receive_shadows, b.normal_enabled]
		if not _kept.has(key):
			_kept[key] = b
	elif m is ParticleProcessMaterial:
		var p := m as ParticleProcessMaterial
		var key := ["p", p.emission_shape, p.scale_curve != null, p.color_ramp != null]
		if not _kept.has(key):
			_kept[key] = p

func _spot(i: int) -> Vector3:
	return Vector3((i % 6 - 2.5) * 1.6, 0.0, ((i / 6) % 4 - 1.5) * 1.4)

func _put(node: Node3D, at: Vector3) -> Node3D:
	_stage.add_child(node)
	node.position = at
	return node

## Drawn, but takes no part in the game.
func _still(node: Node) -> void:
	node.process_mode = Node.PROCESS_MODE_DISABLED
	var all: Array[Node] = [node]
	all.append_array(node.find_children("*", "CollisionObject3D", true, false))
	for c in all:
		if c is CollisionObject3D:
			(c as CollisionObject3D).collision_layer = 0
			(c as CollisionObject3D).collision_mask = 0
		c.remove_from_group("enemy")

## Shows hidden attack effects of the older enemies.
func _reveal(foe: Node) -> void:
	for node in foe.find_children("*", "GeometryInstance3D", true, false):
		if node is Sprite3D:
			continue
		(node as GeometryInstance3D).visible = true
		if node is GPUParticles3D:
			(node as GPUParticles3D).emitting = true

func _roster(biome: String) -> Array[String]:
	var out: Array[String] = []
	var crews: Array = [FoeData.FLOORS.get(biome, FoeData.FLOORS.forge)]
	for crew: Dictionary in crews:
		for id: String in crew.foes + [crew.chief, crew.boss]:
			if not out.has(id):
				out.append(id)
	for id: String in FoeData.FOES:
		var d: Dictionary = FoeData.FOES[id]
		if d.get("cost", 1.0) == 0 and id.get_slice("-", 0) == biome and not out.has(id):
			out.append(id)
	return out

func _attacks() -> void:
	var at := _stage.global_position
	Zone.make(_stage, at, Vector3.BACK, {"warn": 0.0, "live": 5.0, "harmless": true, "drop": "pillar"})
	Zone.make(_stage, at, Vector3.BACK, {"shape": 1, "warn": 0.0, "live": 5.0, "harmless": true, "beam": 1.0})
	Zone.make(_stage, at, Vector3.BACK, {"warn": 5.0, "harmless": true, "drop": "crate", "lob_from": at + Vector3.UP})
	FoeFx.drawn(_stage, "tube", FoeFx.paint(FoeFx.WAVE, FoeFx.WALL, Color.WHITE), Vector3.ONE)
	FoeFx.drawn(_stage, "orb", FoeFx.paint(FoeFx.WAVE, FoeFx.SHIELD, Color.WHITE), Vector3.ONE)
	FoeFx.drawn(_stage, "sheet", FoeFx.paint(FoeFx.WAVE, FoeFx.CURTAIN, Color.WHITE), Vector3.ONE)
	FoeFx.shock(_stage, at, Color.WHITE, 2.0, 2.0)
	FoeFx.spray(_stage, at + Vector3.UP, Color.WHITE)
	FoeFx.puff(_stage, at + Vector3.UP, Vector3.UP, Color.WHITE, 1.0, 2.0)
	for look in ["orb", "missile", "can", "goo", "neon"]:
		_still(FoeShot.fire(_stage, at, Vector3.BACK, {"look": look}))
	_still(FoeShot.fire(_stage, at, Vector3.BACK, {"look": "missile", "grand": true}))
	var clinic := preload("res://scripts/render/foes/clinic_fx.gd")
	clinic.glow(_stage, clinic.CHARGE, clinic.RED, 1.0)
	clinic.disc(_stage, clinic.WHIRL, clinic.RED, 1.0)

func _offers(biome: String) -> void:
	var hatch := Hatch.new()
	_stage.add_child(hatch)
	hatch.setup(0, biome, _stage.global_position)
	hatch.position = Vector3.ZERO
	var stand := Stand.new()
	stand.set("biome", biome)
	stand.setup("weapon", "", "pistol")
	stand.set_price(5)
	_put(stand, Vector3.ZERO)
	stand.lower(hatch, false, 0.0)
	hatch._process(1.2)
	var portal := Portal.new()
	_put(portal, Vector3(0, 0, -2))
	portal.setup(true)

## Effects every floor shares.
func _shared(room: Node3D) -> void:
	var at := _stage.global_position
	_put(Merchant.build(), Vector3(2, 0, 0))
	Sfx.warm()
	var n := 0
	for k: String in Pickups.MODELS:
		_put(Pickups.build(k), _spot(n) + Vector3.UP)
		n += 1
	_put(Pickups.chip("surge_coil"), Vector3.UP)
	await _rest()
	for k: String in Weapons.MODELS:
		_put(Weapons.build(k), Vector3.UP)
		_put(Look.build("weapon", k), Vector3.UP)
		await _rest()
	# The rest of the arsenal shares these shaders and loads when found.
	_put(Weapons.build("railgun"), Vector3.UP)
	preload("res://scripts/render/weapons/arsenal_shot.gd").warm(_stage)
	var slick := Slick.new()
	_put(slick, Vector3.ZERO)
	slick.place(at)
	_still(slick)
	_still(_put(BOLT.instantiate(), Vector3(0, 1, 0)))
	Slash.spawn(_stage, Vector2.RIGHT, 1.0, 2.0)
	var pulse := Pulse.new()
	_put(pulse, Vector3.ZERO)
	pulse.execute({"radius": 0.0, "damage": 0.0})
	pulse.radius = 20.0
	BreakFx.spawn(_stage, "explosive-barrel", at, 0.0, Vector3.BACK, 3.0)
	BreakFx.spawn(_stage, "vault-extinguisher", at, 0.0, Vector3.BACK, 3.0)
	BreakFx.spawn(_stage, "boxes-a", at, 0.0, Vector3.BACK)
	BreakFx.spawn(_stage, "oil-barrel", at, 0.0, Vector3.BACK)
	for fx in _stage.get_children():
		if fx is BreakFx:
			fx._process(0.03)
	var body: Node = room.get_node_or_null("Player/Body")
	var trail = body.get("_trail") if body != null else null
	if trail != null:
		trail.start(Vector3.BACK)
		trail.advance(0.05, true, body._hold.model())
	await _drawn()
	ShotFx.muzzle(_stage, at + Vector3.UP, Vector3.RIGHT)
	ShotFx.sparks(_stage, at + Vector3.UP, Vector3.RIGHT)
	await _drawn()
	if trail != null:
		trail.clear()
