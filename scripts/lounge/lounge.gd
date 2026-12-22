class_name Lounge
extends Room
## Safe hub between runs. Loaded by Main on its own, never as a floor-layout room.
## Walk through a door to leave. Each door names a destination so a later door
## can start a different biome without putting the lounge on a floor grid.

## `destination` is a short id such as "floor_1". Main decides which floor to load.
signal run_requested(destination: String)

const MenuStyleScript = preload("res://scripts/ui/menu_style.gd")
const EXIT_DOOR: Vector2i = Vector2i.UP
const EXIT_DESTINATION: String = "floor_1"

var _leaving: bool = false
var _prompt: Label


func _ready() -> void:
	super._ready()
	add_to_group("lounge")
	_apply_lounge_look()
	_build_furniture()
	_prompt = Label.new()
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.position = Vector2(276, 118)
	_prompt.size = Vector2(600, 28)
	MenuStyleScript.apply_label(_prompt, 18, Color(1.0, 0.82, 0.7, 1.0))
	_prompt.text = "LOUNGE  ·  WALK THROUGH THE DOOR TO START"
	add_child(_prompt)
	if not door_entered.is_connected(_on_lounge_door):
		door_entered.connect(_on_lounge_door)


## Opens the run door. Call after configure() so the doorway stays usable.
func prepare_exit() -> void:
	_leaving = false
	configure([EXIT_DOOR])
	activate()


func _on_lounge_door(direction: Vector2i) -> void:
	if _leaving or direction != EXIT_DOOR:
		return
	_leaving = true
	# Starting the floor adds physics bodies, which cannot happen inside a door trigger.
	run_requested.emit.call_deferred(EXIT_DESTINATION)


func _apply_lounge_look() -> void:
	_set_poly_color("Backdrop", Color(0.07, 0.03, 0.05, 1.0))
	_set_poly_color("WallBand", Color(0.2, 0.08, 0.1, 1.0))
	_set_poly_color("Floor", Color(0.16, 0.08, 0.09, 1.0))
	_set_line_color("WallBand/OuterEdge", Color(0.08, 0.03, 0.04, 1.0))
	_set_line_color("WallDetails/Seam", Color(0.42, 0.22, 0.18, 0.85))
	_set_line_color("Neon/GlowWide", Color(1.0, 0.42, 0.18, 0.1))
	_set_line_color("Neon/Glow", Color(1.0, 0.48, 0.2, 0.28))
	_set_line_color("Neon/Edge", Color(1.0, 0.55, 0.22, 1.0))
	for plate: String in ["PlateTL", "PlateTR", "PlateBR", "PlateBL"]:
		_set_poly_color("WallDetails/" + plate, Color(0.22, 0.1, 0.12, 1.0))
		_set_line_color("WallDetails/" + plate + "/PlateGlow" + plate.substr(5), Color(1.0, 0.35, 0.55, 0.9))
	var floor_node: Polygon2D = get_node_or_null("Floor") as Polygon2D
	if floor_node != null:
		floor_node.modulate = Color(1.25, 0.72, 0.55, 1.0)
		if floor_node.material is ShaderMaterial:
			var mat: ShaderMaterial = (floor_node.material as ShaderMaterial).duplicate() as ShaderMaterial
			mat.set_shader_parameter("line_color", Color(1.0, 0.55, 0.28, 1.0))
			mat.set_shader_parameter("line_strength", 0.22)
			floor_node.material = mat
	var band: Polygon2D = get_node_or_null("WallBand") as Polygon2D
	if band != null:
		band.modulate = Color(1.15, 0.7, 0.55, 1.0)


func _build_furniture() -> void:
	var decor: Node2D = Node2D.new()
	decor.name = "LoungeDecor"
	add_child(decor)
	_add_rug(decor, Vector2(576, 360), Vector2(340, 180), Color(0.55, 0.16, 0.28, 0.7))
	_add_sofa(decor, Vector2(400, 400))
	_add_sofa(decor, Vector2(752, 400))
	_add_table(decor, Vector2(576, 360))
	_add_lamp(decor, Vector2(300, 280))
	_add_lamp(decor, Vector2(852, 280))
	_add_screen(decor, Vector2(576, 200))
	var door_label: Label = Label.new()
	door_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	door_label.position = Vector2(456, 78)
	door_label.size = Vector2(240, 24)
	MenuStyleScript.apply_label(door_label, 16, Color(1.0, 0.7, 0.4, 1.0), true)
	door_label.text = "FLOOR 1"
	decor.add_child(door_label)


func _add_rug(parent: Node2D, at: Vector2, size: Vector2, color: Color) -> void:
	var rug: Polygon2D = Polygon2D.new()
	rug.position = at
	rug.color = color
	var half: Vector2 = size * 0.5
	rug.polygon = PackedVector2Array([
		Vector2(-half.x, -half.y), Vector2(half.x, -half.y),
		Vector2(half.x, half.y), Vector2(-half.x, half.y),
	])
	parent.add_child(rug)


func _add_sofa(parent: Node2D, at: Vector2) -> void:
	var sofa: Polygon2D = Polygon2D.new()
	sofa.position = at
	sofa.color = Color(0.28, 0.1, 0.16, 1.0)
	sofa.polygon = PackedVector2Array([
		Vector2(-70, -22), Vector2(70, -22), Vector2(70, 22), Vector2(-70, 22),
	])
	parent.add_child(sofa)
	var cushion: Polygon2D = Polygon2D.new()
	cushion.position = at + Vector2(0, -4)
	cushion.color = Color(0.46, 0.16, 0.24, 1.0)
	cushion.polygon = PackedVector2Array([
		Vector2(-58, -12), Vector2(58, -12), Vector2(58, 12), Vector2(-58, 12),
	])
	parent.add_child(cushion)


func _add_table(parent: Node2D, at: Vector2) -> void:
	var table: Polygon2D = Polygon2D.new()
	table.position = at
	table.color = Color(0.18, 0.1, 0.08, 1.0)
	table.polygon = PackedVector2Array([
		Vector2(-48, -22), Vector2(48, -22), Vector2(48, 22), Vector2(-48, 22),
	])
	parent.add_child(table)
	var top: Polygon2D = Polygon2D.new()
	top.position = at
	top.color = Color(0.32, 0.18, 0.12, 1.0)
	top.polygon = PackedVector2Array([
		Vector2(-40, -16), Vector2(40, -16), Vector2(40, 16), Vector2(-40, 16),
	])
	parent.add_child(top)


func _add_lamp(parent: Node2D, at: Vector2) -> void:
	var glow: Polygon2D = Polygon2D.new()
	glow.position = at
	glow.color = Color(1.0, 0.55, 0.22, 0.18)
	glow.polygon = PackedVector2Array([
		Vector2(-28, -28), Vector2(28, -28), Vector2(28, 28), Vector2(-28, 28),
	])
	parent.add_child(glow)
	var bulb: Polygon2D = Polygon2D.new()
	bulb.position = at
	bulb.color = Color(1.0, 0.72, 0.35, 0.95)
	bulb.polygon = PackedVector2Array([
		Vector2(-8, -8), Vector2(8, -8), Vector2(8, 8), Vector2(-8, 8),
	])
	parent.add_child(bulb)


func _add_screen(parent: Node2D, at: Vector2) -> void:
	var frame: Polygon2D = Polygon2D.new()
	frame.position = at
	frame.color = Color(0.08, 0.05, 0.07, 1.0)
	frame.polygon = PackedVector2Array([
		Vector2(-90, -28), Vector2(90, -28), Vector2(90, 28), Vector2(-90, 28),
	])
	parent.add_child(frame)
	var screen: Polygon2D = Polygon2D.new()
	screen.position = at
	screen.color = Color(0.55, 0.18, 0.32, 0.85)
	screen.polygon = PackedVector2Array([
		Vector2(-80, -20), Vector2(80, -20), Vector2(80, 20), Vector2(-80, 20),
	])
	parent.add_child(screen)


func _set_poly_color(path: String, color: Color) -> void:
	var node: Polygon2D = get_node_or_null(path) as Polygon2D
	if node != null:
		node.color = color


func _set_line_color(path: String, color: Color) -> void:
	var node: Line2D = get_node_or_null(path) as Line2D
	if node != null:
		node.default_color = color
