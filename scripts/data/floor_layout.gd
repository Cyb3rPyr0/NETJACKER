class_name FloorLayout
extends Resource
## Data for one floor: which room sits in which grid cell.
## `cells` and `room_kinds` are parallel arrays. x grows right, y grows down. A door exists
## between two rooms exactly when their cells are adjacent.

@export var cells: Array[Vector2i] = []
@export var start_cell: Vector2i = Vector2i.ZERO
## Generated-floor data, parallel to `cells`.
@export var room_kinds: Array[String] = []
@export var room_seeds: Array[int] = []
@export var room_shapes: Array[String] = []
