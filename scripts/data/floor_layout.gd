class_name FloorLayout
extends Resource
## Data for one floor: which hand-built room sits in which grid cell.
## `cells` and `rooms` are parallel arrays. x grows right, y grows down. A door exists
## between two rooms exactly when their cells are adjacent.

@export var cells: Array[Vector2i] = []
@export var rooms: Array[PackedScene] = []
@export var start_cell: Vector2i = Vector2i.ZERO
## Optional generated-floor data. Empty on the old hand-built layout.
@export var room_kinds: Array[String] = []
@export var room_seeds: Array[int] = []
@export var room_shapes: Array[String] = []
