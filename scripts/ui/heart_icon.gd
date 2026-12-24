extends Control
## One heart, using the same metal heart art as the world pickups.
## `state` is 0 = empty, 1 = half, 2 = full.

enum State { EMPTY, HALF, FULL }

const HEART_SIZE: Vector2 = Vector2(32, 30)
const FULL: Texture2D = preload("res://assets/sprites/props/heart.png")
const HALF: Texture2D = preload("res://assets/sprites/props/half_heart.png")
const EMPTY: Texture2D = preload("res://assets/sprites/props/empty_heart.png")

var state: State = State.EMPTY:
	set(value):
		state = value
		queue_redraw()


func _init() -> void:
	custom_minimum_size = HEART_SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_NEAREST


func _draw() -> void:
	var tex: Texture2D = EMPTY
	if state == State.FULL:
		tex = FULL
	elif state == State.HALF:
		tex = HALF
	draw_texture_rect(tex, Rect2(Vector2.ZERO, HEART_SIZE), false)
