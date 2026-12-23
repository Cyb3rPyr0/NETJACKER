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
	if room != null and room.has_meta("painted_room") and not enabled:
		closed_alpha = 0.0
		open_alpha = 0.0
		locked_alpha = 0.0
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


func _on_trigger_body_entered(_body: Node2D) -> void:
	if is_open():
		entered.emit(direction)
