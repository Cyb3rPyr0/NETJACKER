class_name Door
extends Node2D
## A doorway in a room wall, centred on the wall thickness and facing `direction`.
## States: disabled (plain wall), enabled + unlocked (open doorway with a trigger),
## enabled + locked (closed with red bars). The scene is authored facing UP and is
## rotated to match `direction` in _ready.

## Emitted when the player walks into an open doorway.
signal entered(direction: Vector2i)

const FADE_TIME: float = 0.22

@export var direction: Vector2i = Vector2i.UP

## True when a neighbouring room exists. When false the door is a plain wall.
var enabled: bool = false
## True while the room is sealed. Only meaningful when `enabled`.
var locked: bool = false

var _tween: Tween

@onready var _closed: Node2D = $Closed
@onready var _open: Node2D = $Open
@onready var _locked_visual: Node2D = $LockedVisual
@onready var _bars: Node2D = $LockedVisual/Bars
@onready var _trigger: Area2D = $Trigger
@onready var _block_shape: CollisionShape2D = $Block/Shape


func _ready() -> void:
	rotation = Vector2.UP.angle_to(Vector2(direction))
	ScrapyardLight.align_door_shadow(self)
	_trigger.body_entered.connect(_on_trigger_body_entered)
	_apply_kit_look()
	_apply_painted_look()
	_apply_state(false)


## Enables the door (a neighbouring room exists) or turns it back into a plain wall.
func set_enabled(value: bool) -> void:
	enabled = value
	if is_node_ready():
		_apply_state(true)


## Locks (closes) or unlocks (opens) the door.
func set_locked(value: bool) -> void:
	locked = value
	if is_node_ready():
		_apply_state(true)


func is_open() -> bool:
	return enabled and not locked


func _apply_state(animate: bool) -> void:
	var open: bool = is_open()
	var sealed: bool = enabled and locked
	# Physics state is deferred: this may be called from physics callbacks (signals).
	_block_shape.set_deferred("disabled", open)
	_trigger.set_deferred("monitoring", open)

	if _tween != null:
		_tween.kill()
	var closed_alpha: float = 0.0 if open else 1.0
	var open_alpha: float = 1.0 if open else 0.0
	var locked_alpha: float = 1.0 if sealed else 0.0
	var room: Node = get_parent().get_parent() if get_parent() != null else null
	if room != null and room.has_meta("painted_room"):
		open_alpha = 0.0
		if not enabled:
			closed_alpha = 0.0
			locked_alpha = 0.0
		var seal: CanvasItem = get_node_or_null("Closed/PaintedSeal") as CanvasItem
		if seal != null:
			seal.visible = closed_alpha > 0.0 or locked_alpha > 0.0
		var bars: CanvasItem = get_node_or_null("LockedVisual/PaintedBars") as CanvasItem
		if bars != null:
			bars.visible = locked_alpha > 0.0
		locked_alpha = 0.0 if not enabled else locked_alpha
	if room != null and room.has_meta("kit_room"):
		open_alpha = 0.0
		if has_meta("kit_hide"):
			closed_alpha = 0.0
			locked_alpha = 0.0
		if has_meta("kit_seal"):
			closed_alpha = 1.0
		var kit_door: CanvasItem = get_node_or_null("Closed/KitDoor") as CanvasItem
		if kit_door != null:
			kit_door.visible = closed_alpha > 0.0
			kit_door.modulate = Color(1.0, 0.55, 0.48) if sealed else Color.WHITE
		locked_alpha = 0.0
		var passage: CanvasItem = get_node_or_null("KitPassage") as CanvasItem
		if passage != null:
			passage.visible = open
	var bars_scale: float = 1.0 if sealed else 0.15
	if not animate:
		_closed.modulate.a = closed_alpha
		_open.modulate.a = open_alpha
		_locked_visual.modulate.a = locked_alpha
		_bars.scale = Vector2(bars_scale, 1.0)
		return
	_tween = create_tween().set_parallel(true)
	_tween.tween_property(_closed, "modulate:a", closed_alpha, FADE_TIME)
	_tween.tween_property(_open, "modulate:a", open_alpha, FADE_TIME)
	_tween.tween_property(_locked_visual, "modulate:a", locked_alpha, FADE_TIME)
	_tween.tween_property(_bars, "scale", Vector2(bars_scale, 1.0), FADE_TIME).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Kit rooms use the metal door sprite. The old polygon door stays hidden.
func _apply_kit_look() -> void:
	var room: Node = get_parent().get_parent() if get_parent() != null else null
	if room == null or not room.has_meta("kit_room"):
		return
	for child: Node in _closed.get_children():
		if child is CanvasItem:
			(child as CanvasItem).visible = false
	for child: Node in _open.get_children():
		if child is CanvasItem:
			(child as CanvasItem).visible = false
	var shadow: CanvasItem = get_node_or_null("Shadow") as CanvasItem
	if shadow != null:
		shadow.visible = false
	var sprite := Sprite2D.new()
	sprite.name = "KitDoor"
	var canvas := CanvasTexture.new()
	canvas.diffuse_texture = load("res://assets/sprites/kit/door-albedo.png")
	canvas.normal_texture = load("res://assets/sprites/kit/door-n.png")
	sprite.texture = canvas
	sprite.centered = true
	sprite.rotation = -rotation
	if direction == Vector2i.LEFT or direction == Vector2i.RIGHT:
		sprite.scale = Vector2(0.15, 0.12)
	elif direction == Vector2i.DOWN:
		sprite.scale = Vector2(0.176, 0.118)
	else:
		sprite.scale = Vector2(0.176, 0.100)
	sprite.z_index = 4
	_closed.add_child(sprite)
	var passage := ColorRect.new()
	passage.name = "KitPassage"
	passage.color = Color(0.01, 0.01, 0.014)
	passage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	passage.z_index = 2
	if direction == Vector2i.LEFT or direction == Vector2i.RIGHT:
		passage.size = Vector2(36, 92)
		passage.position = Vector2(-18, -46)
	else:
		passage.size = Vector2(78, 70)
		passage.position = Vector2(-39, -28)
	passage.rotation = -rotation
	add_child(passage)
	_locked_visual.visible = false


## Painted rooms keep the wall art. A sealed doorway gets a metal shutter and bars.
func _apply_painted_look() -> void:
	var room: Node = get_parent().get_parent() if get_parent() != null else null
	if room == null or not room.has_meta("painted_room"):
		return
	scale = Vector2(1.2, 1.2)
	for child: Node in _closed.get_children():
		if child is CanvasItem:
			(child as CanvasItem).visible = false
	for child: Node in _open.get_children():
		if child is CanvasItem:
			(child as CanvasItem).visible = false
	for child: Node in _locked_visual.get_children():
		if child is CanvasItem:
			(child as CanvasItem).visible = false
	var shadow: CanvasItem = get_node_or_null("Shadow") as CanvasItem
	if shadow != null:
		shadow.visible = false

	var seal := Polygon2D.new()
	seal.name = "PaintedSeal"
	seal.color = Color(0.10, 0.09, 0.08, 1)
	seal.polygon = PackedVector2Array([Vector2(-58, -18), Vector2(58, -18), Vector2(58, 36), Vector2(-58, 36)])
	seal.z_index = 3
	_closed.add_child(seal)
	var seam := Line2D.new()
	seam.points = PackedVector2Array([Vector2(-50, 8), Vector2(50, 8)])
	seam.width = 2.0
	seam.default_color = Color(0.28, 0.22, 0.16, 1)
	seal.add_child(seam)
	var lip := Line2D.new()
	lip.points = PackedVector2Array([Vector2(-58, -18), Vector2(58, -18), Vector2(58, 36), Vector2(-58, 36)])
	lip.closed = true
	lip.width = 3.0
	lip.default_color = Color(0.32, 0.26, 0.20, 1)
	seal.add_child(lip)

	var bars := Node2D.new()
	bars.name = "PaintedBars"
	bars.z_index = 4
	_locked_visual.add_child(bars)
	var lock := Line2D.new()
	lock.points = PackedVector2Array([Vector2(-36, 10), Vector2(36, 10)])
	lock.width = 4.0
	lock.default_color = Color(1.0, 0.48, 0.12, 1)
	bars.add_child(lock)


func _on_trigger_body_entered(_body: Node2D) -> void:
	if is_open():
		entered.emit(direction)
